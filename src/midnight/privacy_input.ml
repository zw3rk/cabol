type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type bytes_policy = Exact | Padded
type value_type =
  | Boolean
  | Uint of { bits : int; max : int }
  | Bytes of { width : int; policy : bytes_policy }
  | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument | Local | Witness
type initializer = Bool of bool | Uint_lit of int | Bytes_lit of string | Absent
type declaration = { id : declaration_id; name : string; value_type : value_type;
  storage : storage; initial_value : initializer; span : span }
type expression =
  | Bool_lit of bool * span | Uint_lit of int * span | Bytes_lit of string * span
  | Reference of declaration_id * span
  | Equal of expression * expression * span | Not of expression * span
  | And of expression * expression * span | Or of expression * expression * span
  | Hash of { args : expression list; span : span }
type statement =
  | Require of { condition : expression; code : string; message : string; span : span }
  | Reject_if of { condition : expression; code : string; message : string; span : span }
  | Reject of { code : string; message : string; span : span }
  | If of { condition : expression; then_body : statement list; else_body : statement list; span : span }
  | Fetch_witness of { callback : string; target : declaration_id; span : span }
  | Assign_local of { target : declaration_id; value : expression; span : span }
  | Write_public of { target : declaration_id; value : expression; span : span }
  | Return_unit of span
type entry = { id : declaration_id; name : string; arguments : declaration_id list;
  effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; target : target;
  declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked = Checked of contract

let enrolled_callbacks = [ "GET-LOCAL-WITNESS" ]

let contract (Checked contract) = contract
let compact_name = Midnight_ir.compact_name_of_identifier

(* Enrollment compares resolved callback IDs: case and hyphen/underscore
   spelling are resolved, so circuits cannot smuggle a new ID past the set
   with an alternate spelling. *)
let resolve_callback callback =
  String.map (function '_' -> '-' | ch -> Char.uppercase_ascii ch) callback

let callback_enrolled callback =
  List.exists (fun enrolled -> resolve_callback enrolled = resolve_callback callback)
    enrolled_callbacks

let check (c : contract) =
  let errors = ref [] in
  let fail span code message = errors := {code; message; span} :: !errors in
  let valid_span span =
    span.filename <> "" && span.line_start >= 1 && span.line_end >= span.line_start
    && span.col_start >= 0 && span.col_end >= 0
    && (span.line_end > span.line_start || span.col_end >= span.col_start) in
  let check_span span = if not (valid_span span) then
    fail span "MIDNIGHT-SPAN" "Source span must identify an original file and ordered line/column range" in
  let safe_name name =
    let is_letter = function 'A'..'Z' | 'a'..'z' | '_' -> true | _ -> false in
    let is_rest = function 'A'..'Z' | 'a'..'z' | '0'..'9' | '_' | '-' -> true | _ -> false in
    String.length name > 0 && is_letter name.[0] && String.for_all is_rest name in
  let check_name span name = if not (safe_name name) then
    fail span "MIDNIGHT-NAME" "Native source names must use letters, digits, underscore or hyphen" in
  let check_id span (id:declaration_id) = if id.frontend <> c.frontend || id.ordinal < 0 then
    fail span "MIDNIGHT-DECLARATION-ID" "Declaration ID must belong to this frontend and have a non-negative ordinal" in
  let unique span code values =
    if List.length (List.sort_uniq compare values) <> List.length values then
      fail span code "Duplicate declaration, entry, argument or canonical native name" in
  check_span c.span; check_name c.span c.name;
  if c.frontend = "" then fail c.span "MIDNIGHT-FRONTEND" "Frontend identity is required";
  (match c.target with Midnight_zkir_v1 -> () | Unsupported_target _ ->
    fail c.span "MIDNIGHT-TARGET" "This boundary requires MIDNIGHT-ZKIR-V1");
  unique c.span "MIDNIGHT-DECLARATION-ID" (List.map (fun (d:declaration) -> d.id) c.declarations @ List.map (fun (e:entry) -> e.id) c.entries);
  unique c.span "MIDNIGHT-NAME-COLLISION" (List.map (fun (d:declaration) -> compact_name d.name) c.declarations);
  unique c.span "MIDNIGHT-NAME-COLLISION" (List.map (fun (e:entry) -> compact_name e.name) c.entries);
  unique c.span "MIDNIGHT-ENTRY-NAME" (List.map (fun (e:entry) -> String.uppercase_ascii e.name) c.entries);
  let ledger = List.filter (fun (d:declaration) -> d.storage = Public_ledger) c.declarations in
  if ledger = [] then fail c.span "MIDNIGHT-LEDGER" "The privacy boundary requires at least one public ledger cell";
  if c.entries = [] then fail c.span "MIDNIGHT-ENTRY" "At least one entry is required";
  let check_bytes span width policy text =
    match policy with
    | Exact when String.length text <> width ->
        fail span "MIDNIGHT-BYTES-BOUNDARY"
          (Printf.sprintf "Exact-width value has %d bytes but the declaration requires exactly %d"
            (String.length text) width)
    | Padded when String.length text > width ->
        fail span "MIDNIGHT-BYTES-BOUNDARY"
          (Printf.sprintf "Message value has %d bytes but the declaration holds at most %d"
            (String.length text) width)
    | _ -> () in
  List.iter (fun (d:declaration) ->
    check_span d.span; check_name d.span d.name; check_id d.span d.id;
    (match d.value_type with
    | Unit -> fail d.span "MIDNIGHT-TYPE" "Only Boolean, bounded scalar and fixed-bytes declarations are admitted"
    | Uint {bits; max} when bits < 1 || bits > 64 || max < 0 || (bits < 63 && max >= (1 lsl bits)) ->
        fail d.span "MIDNIGHT-TYPE" "Bounded scalar declarations need 1-64 bits and a maximum below 2^bits"
    | Uint _ | Boolean -> ()
    | Bytes {width; _} when width < 1 ->
        fail d.span "MIDNIGHT-TYPE" "Fixed-bytes declarations need a positive width"
    | Bytes _ -> ());
    (match d.storage, d.initial_value with
    | Public_ledger, Absent ->
        fail d.span "MIDNIGHT-INITIALIZER" "Ledger cells need an explicit initializer"
    | Local, Absent -> ()
    | Public_argument, Absent | Witness, Absent -> ()
    | Public_argument, _ | Witness, _ ->
        fail d.span "MIDNIGHT-INITIALIZER" "Public arguments and witness declarations cannot carry an initializer"
    | _, _ -> ());
    (match d.value_type, d.initial_value with
    | _, Absent -> ()
    | Boolean, Bool _ -> ()
    | Uint {max; _}, Uint_lit n when 0 <= n && n <= max -> ()
    | Uint _, Uint_lit n ->
        fail d.span "MIDNIGHT-UINT-BOUND" (Printf.sprintf "Unsigned literal %d is outside the declared bound" n)
    | Bytes {width; policy}, Bytes_lit text -> check_bytes d.span width policy text
    | _, _ ->
        fail d.span "MIDNIGHT-TYPE" "Initializer does not match the declared value type");
    (match d.storage, d.value_type with
    | Witness, Bytes _ -> ()
    | Witness, _ ->
        fail d.span "MIDNIGHT-WITNESS-TYPE" "Witness declarations hold fixed bytes from callbacks or hashes"
    | _ -> ())) c.declarations;
  let find id = List.find_opt (fun (d:declaration) -> d.id = id) c.declarations in
  let signatures = Hashtbl.create 4 in
  List.iter (fun (entry:entry) ->
    check_span entry.span; check_name entry.span entry.name; check_id entry.span entry.id;
    if entry.result_type <> Unit then fail entry.span "MIDNIGHT-RESULT" "Entries must return unit";
    unique entry.span "MIDNIGHT-ARGUMENT" entry.arguments;
    List.iter (fun id -> match find id with
      | Some d when d.storage = Public_argument && d.value_type <> Unit -> ()
      | _ -> fail entry.span "MIDNIGHT-ARGUMENT" "Entry argument must resolve to a Boolean, scalar or bytes public argument") entry.arguments;
    (* Live paths carry their own assigned/tainted sets. Branches are checked
       independently and concatenated; a Fetch or Assign on one arm never
       leaks onto the sibling arm. Rejecting and returning paths die. *)
    type path = { assigned : declaration_id list; tainted : declaration_id list; wrote : bool } in
    let initial = { assigned = List.filter_map (fun (d:declaration) ->
      match d.initial_value with Absent -> None | _ -> Some d.id)
      c.declarations @ entry.arguments; tainted = []; wrote = false } in
    type kind = KBoolean | KUint of int | KBytes | KHash32 in
    let rec expression assigned tainted = function
      | Bool_lit (_, span) -> check_span span; (KBoolean, false)
      | Uint_lit (n, span) ->
          check_span span;
          if n < 0 then fail span "MIDNIGHT-UINT-BOUND" "Unsigned literals cannot be negative";
          (KUint n, false)
      | Bytes_lit (_, span) -> check_span span; (KBytes, false)
      | Reference (id, span) ->
          check_span span;
          (match find id with
          | None -> fail span "MIDNIGHT-REFERENCE" "Unresolved declaration reference"; (KBoolean, false)
          | Some d when d.value_type = Unit ->
              fail span "MIDNIGHT-TYPE" "Expression reference must not be unit"; (KBoolean, false)
          | Some d when (d.storage = Local || d.storage = Witness) && not (List.mem id assigned) ->
              fail span "MIDNIGHT-DEFINITE-ASSIGNMENT"
                "Private declaration is read before any ordered fetch or assignment dominates this use";
              (KBoolean, false)
          | Some d when d.storage = Public_argument && not (List.mem id entry.arguments) ->
              fail span "MIDNIGHT-ARGUMENT-SCOPE" "Argument belongs to another entry"; (KBoolean, false)
          | Some d ->
              let kind = match d.value_type with
                | Boolean -> KBoolean | Uint {max; _} -> KUint max | Bytes _ -> KBytes | Unit -> KBoolean in
              (kind, List.mem id tainted))
      | Equal (a,b,span) ->
          check_span span;
          let ka, ta = expression assigned tainted a in
          let kb, tb = expression assigned tainted b in
          (match ka, kb with
          | KBoolean, KBoolean | KUint _, KUint _ | KBytes, KBytes
          | KHash32, KBytes | KBytes, KHash32 | KHash32, KHash32 -> ()
          | _ -> fail span "MIDNIGHT-TYPE" "Equality needs two Boolean, two scalar or two fixed-bytes operands");
          (KBoolean, ta || tb)
      | Not (a,span) ->
          check_span span;
          let ka, ta = expression assigned tainted a in
          (match ka with KBoolean -> () | _ ->
            fail span "MIDNIGHT-TYPE" "Logical negation needs a Boolean operand");
          (KBoolean, ta)
      | And (a,b,span) | Or (a,b,span) ->
          check_span span;
          let ka, ta = expression assigned tainted a in
          let kb, tb = expression assigned tainted b in
          (match ka, kb with KBoolean, KBoolean -> () | _ ->
            fail span "MIDNIGHT-TYPE" "Logical combination needs Boolean operands");
          (KBoolean, ta || tb)
      | Hash {args; span} ->
          check_span span;
          if args = [] then fail span "MIDNIGHT-HASH-TYPE" "Persistent hashing requires at least one bytes argument";
          let tainted_arg = List.fold_left (fun tainted arg ->
            match expression assigned tainted arg with
            | (KBytes | KHash32), tainted_arg -> tainted || tainted_arg
            | _ -> fail span "MIDNIGHT-HASH-TYPE" "Persistent hashing takes fixed-bytes arguments"; tainted)
            false args in
          (* The result stays tainted when any input is tainted: hashing
             alone never declassifies a private value. *)
          (KHash32, tainted_arg)
    in
    (* Checks run against the meet of the live paths (assigned everywhere,
       tainted anywhere): a private read must be dominated on every path
       reaching it, and taint anywhere poisons the use. *)
    let meet paths =
      match paths with
      | [] -> ([], [])
      | first :: _ ->
          let assigned = List.filter (fun id ->
            List.for_all (fun p -> List.mem id p.assigned) paths) first.assigned in
          let tainted = List.sort_uniq compare
            (List.concat_map (fun p -> p.tainted) paths) in
          (assigned, tainted) in
    let check_value span (d:declaration) assigned tainted value =
      let kind, _ = expression assigned tainted value in
      (match d.value_type, kind, value with
      | Boolean, KBoolean, _ -> ()
      | Uint {max; _}, KUint n, _ when 0 <= n && n <= max -> ()
      | Uint _, KUint n, _ ->
          fail span "MIDNIGHT-UINT-BOUND" (Printf.sprintf "Unsigned value %d is outside the declared bound" n)
      | Bytes {width; policy}, KBytes, Bytes_lit (text, _) -> check_bytes span width policy text
      | Bytes _, KBytes, _ -> ()
      | Bytes {width; _}, KHash32, _ when width = 32 -> ()
      | Bytes _, KHash32, _ ->
          fail span "MIDNIGHT-HASH-TYPE" "Persistent hashing produces exactly Bytes<32>"
      | _ ->
          fail span "MIDNIGHT-TYPE" "Value does not match the declared value type") in
    let taint_of assigned tainted = function
      | Bool_lit _ | Uint_lit _ | Bytes_lit _ -> false
      | Hash {args; _} -> List.exists (fun arg ->
          snd (expression assigned tainted arg)) args
      | e -> snd (expression assigned tainted e) in
    (* A public boundary effect follows the central shape: ledger writes are
       public effects; unit returns and rejections are not. *)
    let rec has_public_effect = function
      | [] -> false
      | Write_public _ :: _ -> true
      | If {then_body; else_body; _} :: rest ->
          has_public_effect then_body || has_public_effect else_body || has_public_effect rest
      | _ :: rest -> has_public_effect rest in
    let span_of = function Require e -> e.span | Reject_if e -> e.span
      | Reject e -> e.span | If e -> e.span | Fetch_witness e -> e.span
      | Assign_local e -> e.span | Write_public e -> e.span
      | Return_unit span -> span in
    let rec flow paths = function
      | [] -> paths
      | statement :: rest ->
          let span = span_of statement in
          check_span span;
          if paths = [] then
            (fail span "MIDNIGHT-UNREACHABLE" "Statement follows an unconditional return or rejection"; [])
          else match statement with
          | Require e ->
              let assigned, tainted = meet paths in
              ignore (expression assigned tainted e.condition); flow paths rest
          | Reject_if e ->
              let assigned, tainted = meet paths in
              ignore (expression assigned tainted e.condition); flow paths rest
          | Reject _ -> flow [] rest
          | Return_unit _ -> flow [] rest
          | If e ->
              let assigned, tainted = meet paths in
              let _, condition_tainted = expression assigned tainted e.condition in
              if condition_tainted && (has_public_effect e.then_body || has_public_effect e.else_body) then
                fail e.span "MIDNIGHT-PRIVATE-CONTROL"
                  "Witness-tainted control flow controls a public write. Keep the public write outside private control flow or disclose an explicit public value.";
              flow (flow paths e.then_body @ flow paths e.else_body) rest
          | Fetch_witness e ->
              if not (callback_enrolled e.callback) then
                fail e.span "MIDNIGHT-WITNESS-CALLBACK"
                  "Witness callback is not enrolled. Requests cannot self-enroll arbitrary circuits.";
              (match find e.target with
              | Some d when d.storage = Witness && d.value_type <> Unit ->
                  let signature = match d.value_type with
                    | Bytes {width; _} -> Printf.sprintf "Bytes<%d>" width
                    | Boolean -> "Boolean" | Uint _ -> "Uint<64>" | Unit -> "[]" in
                  (match Hashtbl.find_opt signatures (resolve_callback e.callback) with
                  | None -> Hashtbl.add signatures (resolve_callback e.callback) ([], signature)
                  | Some (_, previous) when previous = signature -> ()
                  | Some _ ->
                      fail e.span "MIDNIGHT-WITNESS-SIGNATURE"
                        "Witness callback is called with an incompatible signature");
                  flow (List.map (fun p -> { p with
                    assigned = List.sort_uniq compare (e.target :: p.assigned);
                    tainted = List.sort_uniq compare (e.target :: p.tainted) }) paths) rest
              | _ ->
                  fail e.span "MIDNIGHT-WITNESS-CALLBACK"
                    "Witness callbacks return into a fixed-bytes witness declaration";
                  flow paths rest)
          | Assign_local e ->
              (match find e.target with
              | Some d when d.storage = Local || d.storage = Witness ->
                  let assigned, tainted = meet paths in
                  check_value e.span d assigned tainted e.value;
                  let value_tainted = taint_of assigned tainted e.value in
                  flow (List.map (fun p -> { p with
                    assigned = List.sort_uniq compare (e.target :: p.assigned);
                    tainted = if value_tainted then List.sort_uniq compare (e.target :: p.tainted)
                      else List.filter (fun id -> id <> e.target) p.tainted }) paths) rest
              | _ ->
                  fail e.span "MIDNIGHT-WRITE-TARGET" "Local assignment must target working or witness storage";
                  flow paths rest)
          | Write_public e ->
              (match find e.target with
              | Some d when d.storage = Public_ledger ->
                  let assigned, tainted = meet paths in
                  check_value e.span d assigned tainted e.value;
                  flow (List.map (fun p -> { p with wrote = true }) paths) rest
              | _ ->
                  fail e.span "MIDNIGHT-WRITE-TARGET" "Public writes must target a declared ledger cell";
                  flow paths rest)
    in
    (* Reads of public ledger cells after a public write on the same syntactic
       path keep the existing query-order law: guards precede writes. A write
       inside either arm conservatively poisons what follows the join. *)
    let rec forbid_post_write_read wrote = function
      | [] -> ()
      | statement :: rest ->
          let rec reads = function
            | Bool_lit _ | Uint_lit _ | Bytes_lit _ -> false
            | Reference (id, _) ->
                wrote && (match find id with Some d -> d.storage = Public_ledger | None -> false)
            | Equal (a,b,_) | And (a,b,_) | Or (a,b,_) -> reads a || reads b
            | Not (a,_) -> reads a
            | Hash {args; _} -> List.exists reads args in
          let refuse span =
            fail span "MIDNIGHT-READ-AFTER-WRITE"
              "Public reads after a public write on one path are refused. Order guards before writes." in
          let wrote = match statement with
            | Require e | Reject_if e ->
                if reads e.condition then refuse e.span; wrote
            | If e ->
                if reads e.condition then refuse e.span;
                forbid_post_write_read wrote e.then_body;
                forbid_post_write_read wrote e.else_body;
                wrote || has_public_effect e.then_body || has_public_effect e.else_body
            | Assign_local e ->
                if reads e.value then refuse e.span; wrote
            | Write_public e ->
                if reads e.value then refuse e.span; true
            | Fetch_witness _ | Reject _ | Return_unit _ -> wrote in
          forbid_post_write_read wrote rest in
    forbid_post_write_read false entry.effects;
    if flow [initial] entry.effects <> [] then
      fail entry.span "MIDNIGHT-FALLTHROUGH" "Entry can end without unit return or rejection") c.entries;
  match List.rev !errors with [] -> Ok (Checked c) | errors -> Error errors

let provenance checked =
  let c=contract checked in
  let id (id:declaration_id)=`Assoc["frontend",`String id.frontend;"ordinal",`Int id.ordinal] in
  let span s=`Assoc["file",`String s.filename;"lineStart",`Int s.line_start;
    "columnStart",`Int s.col_start;"lineEnd",`Int s.line_end;"columnEnd",`Int s.col_end] in
  let value_type = function
    | Boolean -> "Boolean"
    | Uint {bits; max} -> Printf.sprintf "Uint<%d>[0..%d]" bits max
    | Bytes {width; policy} ->
        Printf.sprintf "Bytes<%d>[%s]" width (match policy with Exact -> "exact" | Padded -> "padded")
    | Unit -> "[]" in
  let storage = function
    | Public_ledger -> "ledger" | Public_argument -> "linkage" | Local -> "working" | Witness -> "witness" in
  let rec expression = function
    | Bool_lit (_,s) -> `Assoc["kind",`String "boolean";"span",span s]
    | Uint_lit (n,s) -> `Assoc["kind",`String "unsigned";"value",`Int n;"span",span s]
    | Bytes_lit (_,s) -> `Assoc["kind",`String "bytes";"span",span s]
    | Reference (d,s) -> `Assoc["kind",`String "reference";"declaration",id d;"span",span s]
    | Equal (a,b,s) | And (a,b,s) | Or (a,b,s) ->
        `Assoc["kind",`String "binary";"span",span s;"children",`List[expression a;expression b]]
    | Not (a,s) -> `Assoc["kind",`String "not";"span",span s;"children",`List[expression a]]
    | Hash {args; span=s} -> `Assoc["kind",`String "persistent-hash";"span",span s;
        "children",`List(List.map expression args)] in
  let rec statement = function
    | Require e -> `Assoc["kind",`String "require";"span",span e.span;"condition",expression e.condition]
    | Reject_if e -> `Assoc["kind",`String "reject-if";"span",span e.span;"condition",expression e.condition]
    | Reject e -> `Assoc["kind",`String "reject";"span",span e.span]
    | If e -> `Assoc["kind",`String "if";"span",span e.span;"condition",expression e.condition;
        "then",`List(List.map statement e.then_body);"else",`List(List.map statement e.else_body)]
    | Fetch_witness e -> `Assoc["kind",`String "fetch-witness";"span",span e.span;
        "declaration",id e.target;"callback",`String e.callback]
    | Assign_local e -> `Assoc["kind",`String "local-assign";"span",span e.span;
        "declaration",id e.target;"value",expression e.value]
    | Write_public e -> `Assoc["kind",`String "public-write";"span",span e.span;"declaration",id e.target;"value",expression e.value]
    | Return_unit s -> `Assoc["kind",`String "unit-return";"span",span s] in
  `Assoc["version",`Int 1;"frontend",`String c.frontend;"span",span c.span;
    "callbacks",`List(List.map (fun callback -> `String callback) enrolled_callbacks);
    "declarations",`List(List.map(fun(d:declaration)->`Assoc["id",id d.id;"name",`String d.name;
      "compactName",`String(compact_name d.name);"valueType",`String(value_type d.value_type);
      "storage",`String(storage d.storage);"span",span d.span])c.declarations);
    "entries",`List(List.map(fun(e:entry)->`Assoc["id",id e.id;"name",`String e.name;
      "span",span e.span;"arguments",`List(List.map id e.arguments);"body",`List(List.map statement e.effects)])c.entries)]

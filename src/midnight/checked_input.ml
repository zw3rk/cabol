type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type value_type = Boolean | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument | Local
type declaration = { id : declaration_id; name : string; value_type : value_type;
  storage : storage; initial_value : bool option; span : span }
type expression =
  | Boolean_literal of bool * span | Reference of declaration_id * span
  | Equal of expression * expression * span | Not of expression * span
  | And of expression * expression * span | Or of expression * expression * span
type statement =
  | Require of { condition : expression; code : string; message : string; span : span }
  | Reject_if of { condition : expression; code : string; message : string; span : span }
  | Reject of { code : string; message : string; span : span }
  | If of { condition : expression; then_body : statement list; else_body : statement list; span : span }
  | Write_public of { target : declaration_id; value : expression; span : span }
  | Return_unit of span
type entry = { id : declaration_id; name : string; arguments : declaration_id list;
  effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; target : target;
  declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked = Checked of contract

let contract (Checked contract) = contract
let compact_name = Midnight_ir.compact_name_of_identifier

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
  if List.length ledger <> 1 then fail c.span "MIDNIGHT-LEDGER" "The first public-state boundary requires exactly one Boolean ledger cell";
  if c.entries = [] then fail c.span "MIDNIGHT-ENTRY" "At least one entry is required";
  List.iter (fun (d:declaration) ->
    check_span d.span; check_name d.span d.name; check_id d.span d.id;
    if d.value_type <> Boolean then fail d.span "MIDNIGHT-TYPE" "Only Boolean declarations are admitted";
    match d.storage, d.initial_value with
    | (Public_ledger | Local), None -> fail d.span "MIDNIGHT-INITIALIZER" "Ledger cells and locals need an explicit Boolean initializer"
    | Public_argument, Some _ -> fail d.span "MIDNIGHT-INITIALIZER" "Public arguments cannot have an initializer"
    | _ -> ()) c.declarations;
  let find id = List.find_opt (fun (d:declaration) -> d.id = id) c.declarations in
  List.iter (fun (entry:entry) ->
    check_span entry.span; check_name entry.span entry.name; check_id entry.span entry.id;
    if entry.result_type <> Unit then fail entry.span "MIDNIGHT-RESULT" "Entries must return unit";
    unique entry.span "MIDNIGHT-ARGUMENT" entry.arguments;
    List.iter (fun id -> match find id with
      | Some d when d.storage = Public_argument && d.value_type = Boolean -> ()
      | _ -> fail entry.span "MIDNIGHT-ARGUMENT" "Entry argument must resolve to a Boolean public argument") entry.arguments;
    let rec expression = function
      | Boolean_literal (_, span) -> check_span span
      | Reference (id, span) ->
          check_span span;
          (match find id with
          | None -> fail span "MIDNIGHT-REFERENCE" "Unresolved declaration reference"
          | Some d when d.value_type <> Boolean -> fail span "MIDNIGHT-TYPE" "Expression reference must be Boolean"
          | Some d when d.storage = Public_argument && not (List.mem id entry.arguments) ->
              fail span "MIDNIGHT-ARGUMENT-SCOPE" "Argument belongs to another entry"
          | Some d when d.storage = Local && d.initial_value = None ->
              fail span "MIDNIGHT-UNINITIALIZED" "Local reference is not initialized"
          | Some _ -> ())
      | Equal (a,b,span) | And (a,b,span) | Or (a,b,span) ->
          check_span span; expression a; expression b
      | Not (a,span) -> check_span span; expression a in
    (* A path count is live only until return/rejection. Branches are checked
       independently and joined; a write in each exclusive arm is one per path. *)
    let rec flow counts = function
      | [] -> counts
      | statement :: rest ->
          let span = match statement with Require e -> e.span | Reject_if e -> e.span
            | Reject e -> e.span | If e -> e.span | Write_public e -> e.span
            | Return_unit span -> span in
          check_span span;
          if counts = [] then fail span "MIDNIGHT-UNREACHABLE" "Statement follows an unconditional return or rejection";
          let next = match statement with
            | Require e -> expression e.condition; counts
            | Reject_if e -> expression e.condition; counts
            | Reject _ -> []
            | Return_unit _ ->
                if List.exists (fun n -> n > 1) counts then
                  fail span "MIDNIGHT-SECOND-WRITE" "A successful path may perform at most one public write";
                []
            | If e -> expression e.condition;
                List.sort_uniq compare (flow counts e.then_body @ flow counts e.else_body)
            | Write_public e ->
                expression e.value;
                (match find e.target with
                | Some d when d.storage = Public_ledger && d.value_type = Boolean -> ()
                | _ -> fail e.span "MIDNIGHT-WRITE-TARGET" "Public writes must target the declared Boolean ledger cell");
                List.map ((+) 1) counts in
          flow next rest in
    if flow [0] entry.effects <> [] then fail entry.span "MIDNIGHT-FALLTHROUGH" "Entry can end without unit return or rejection") c.entries;
  match List.rev !errors with [] -> Ok (Checked c) | errors -> Error errors

let provenance checked =
  let c=contract checked in
  let id (id:declaration_id)=`Assoc["frontend",`String id.frontend;"ordinal",`Int id.ordinal] in
  let span s=`Assoc["file",`String s.filename;"lineStart",`Int s.line_start;
    "columnStart",`Int s.col_start;"lineEnd",`Int s.line_end;"columnEnd",`Int s.col_end] in
  let rec expression = function
    | Boolean_literal (_,s) -> `Assoc["kind",`String "boolean";"span",span s]
    | Reference (d,s) -> `Assoc["kind",`String "reference";"declaration",id d;"span",span s]
    | Equal (a,b,s) | And (a,b,s) | Or (a,b,s) ->
        `Assoc["kind",`String "binary";"span",span s;"children",`List[expression a;expression b]]
    | Not (a,s) -> `Assoc["kind",`String "not";"span",span s;"children",`List[expression a]] in
  let rec statement = function
    | Require e -> `Assoc["kind",`String "require";"span",span e.span;"condition",expression e.condition]
    | Reject_if e -> `Assoc["kind",`String "reject-if";"span",span e.span;"condition",expression e.condition]
    | Reject e -> `Assoc["kind",`String "reject";"span",span e.span]
    | If e -> `Assoc["kind",`String "if";"span",span e.span;"condition",expression e.condition;
        "then",`List(List.map statement e.then_body);"else",`List(List.map statement e.else_body)]
    | Write_public e -> `Assoc["kind",`String "public-write";"span",span e.span;"declaration",id e.target;"value",expression e.value]
    | Return_unit s -> `Assoc["kind",`String "unit-return";"span",span s] in
  `Assoc["version",`Int 1;"frontend",`String c.frontend;"span",span c.span;
    "declarations",`List(List.map(fun(d:declaration)->`Assoc["id",id d.id;"name",`String d.name;
      "compactName",`String(compact_name d.name);"span",span d.span])c.declarations);
    "entries",`List(List.map(fun(e:entry)->`Assoc["id",id e.id;"name",`String e.name;
      "span",span e.span;"arguments",`List(List.map id e.arguments);"body",`List(List.map statement e.effects)])c.entries)]

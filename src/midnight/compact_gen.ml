open Cabol_common.Ast
open Midnight_ir

let language_version_requirement = "0.23.0"

let language_pragma_requirement = "0.23"

let language_pragma =
  Printf.sprintf "pragma language_version >= %s;\n\n"
    language_pragma_requirement

let indent n = String.make (n * 2) ' '

let line n s = indent n ^ s ^ "\n"

let find_decl_by_compact (ir : t) name : declaration option =
  List.find_opt
    (fun (d : declaration) -> String.equal d.compact_name name)
    ir.declarations

let is_ledger_target (ir : t) expr =
  match find_decl_by_compact ir expr.compact with
  | Some d -> d.storage = Ledger
  | None -> false

let bytes_width compact_type =
  if String.length compact_type >= 7 && String.sub compact_type 0 6 = "Bytes<" then
    try
      let close_idx = String.index compact_type '>' in
      Some (String.sub compact_type 6 (close_idx - 6))
    with _ -> None
  else
    None

let quoted_string_payload s =
  let len = String.length s in
  if len >= 2 && s.[0] = '"' && s.[len - 1] = '"' then
    Some (String.sub s 1 (len - 2))
  else
    None

let figurative_low_values_identifier id =
  match String.uppercase_ascii id with
  | "LOW-VALUE" | "LOW-VALUES" -> true
  | _ -> false

let zero_bytes_for_type compact_type =
  match bytes_width compact_type with
  | Some width -> Some (Printf.sprintf "pad(%s, \"\")" width)
  | None -> None

let rhs_for_target (ir : t) target source =
  match find_decl_by_compact ir target.compact with
  | Some d -> (
      match bytes_width d.value_type.compact_type with
      (* Non-bytes targets pass the checked rendering through (Uint
         arithmetic casts live here); Bytes branches below build
         pad(...) which contains no arithmetic. *)
      | None -> source.compact_checked
      | Some width -> (
          match (String.uppercase_ascii source.source, source.compact) with
          | source_name, _ when figurative_low_values_identifier source_name ->
              Printf.sprintf "pad(%s, \"\")" width
          | _, compact -> (
              match quoted_string_payload compact with
              | Some _ ->
                  (* The quoted literal is already escaped: every quoted
                     Compact literal in the IR is produced through
                     [Midnight_ir.literal_to_compact], which escapes via
                     [Midnight_ir.compact_string_escaped]. Re-escaping
                     would double-encode [\xHH]/[\\]/an escaped double quote, corrupting
                     general binary literals. Splice it as-is. *)
                  Printf.sprintf "pad(%s, %s)" width compact
              | None -> source.compact_checked)))
  | None -> source.compact_checked

let compact_value_for_decl (ir : t) (decl : declaration) =
  match decl.value with
  | None -> None
  | Some (OpLiteral lit) ->
      Some (literal_to_compact ~expected_type:decl.value_type.compact_type lit)
  | Some (OpInteger n) -> Some (string_of_int n)
  | Some (OpBool b) -> Some (if b then "true" else "false")
  | Some (OpIdentifier id) when figurative_low_values_identifier id ->
      zero_bytes_for_type decl.value_type.compact_type
  | Some op -> Some (compact_of_operand ir.declarations op)

let compact_default_value_for_decl (decl : declaration) =
  match kind_of_compact_type decl.value_type.compact_type with
  | KindUint -> Some "0"
  | KindBytes _ -> zero_bytes_for_type decl.value_type.compact_type
  | KindBool -> Some "false"
  | KindField -> Some "0"
  | KindUnknown -> None

let working_constants (ir : t) =
  ir.declarations
  |> List.filter (fun d -> d.storage = Working && d.value <> None)

let ledger_declarations (ir : t) =
  ir.declarations |> List.filter (fun d -> d.storage = Ledger)

let unique_by key xs =
  let seen = Hashtbl.create 16 in
  List.filter
    (fun x ->
      let k = key x in
      if Hashtbl.mem seen k then false
      else (
        Hashtbl.add seen k ();
        true))
    xs

let rec witness_calls_of_statement = function
  | HostCall { compact_target; args; arg_types; returning; _ } ->
      [ (compact_target, args, arg_types, returning) ]
  | If { then_body; else_body; _ } ->
      List.concat_map witness_calls_of_statement then_body
      @ List.concat_map witness_calls_of_statement else_body
  | Assign _ | MapInsert _ | Reject _ | Display _ | Return _ | ExitCircuit _ -> []

let type_of_expression ir expr =
  match find_decl_by_compact ir expr.compact with
  | Some d -> d.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when String.length compact > 0 && compact.[0] = '"' -> "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let witness_declarations ir =
  let resolve_return_type returning =
    match returning with
    | Some r -> (
        match find_decl_by_compact ir r.compact with
        | Some d -> d.value_type.compact_type
        | None -> "Field")
    | None -> "[]"
  in
  let calls =
    ir.circuits
    |> List.concat_map (fun c -> List.concat_map witness_calls_of_statement c.body)
    |> List.map (fun (compact_target, _args, arg_types, returning) ->
           (compact_target, arg_types, resolve_return_type returning))
  in
  (* DEF-E-27: uniqueness used to key on the compact target only, keeping
     the FIRST call site's signature even when another site passed
     different argument types or received a different return type — the
     rendered witness declaration then misdescribed those calls. Keep the
     first signature per target and refuse conflicting ones with a
     diagnostic instead of silently rendering a wrong one. *)
  let signatures = Hashtbl.create 16 in
  let order = ref [] in
  List.iter
    (fun ((compact_target, arg_types, return_type) as signature) ->
      match Hashtbl.find_opt signatures compact_target with
      | None ->
          Hashtbl.replace signatures compact_target signature;
          order := compact_target :: !order
      | Some (_target, prev_arg_types, prev_return_type) ->
          if
            prev_arg_types <> arg_types || prev_return_type <> return_type
          then
            failwith
              (Printf.sprintf
                 "MIDNIGHT-WITNESS-SIGNATURE-CONFLICT: witness %s is called with conflicting signatures: (%s) : %s vs (%s) : %s"
                 compact_target
                 (String.concat ", " prev_arg_types)
                 prev_return_type
                 (String.concat ", " arg_types)
                 return_type)
          else ())
    calls;
  List.rev !order
  |> List.map (fun compact_target -> Hashtbl.find signatures compact_target)

let render_ledger_declaration (decl : declaration) =
  line 0
    (Printf.sprintf "export ledger %s: %s;" decl.compact_name
       decl.value_type.compact_type)

let render_witness_declaration (name, arg_types, return_type) =
  let args =
    arg_types
    |> List.mapi (fun i typ -> Printf.sprintf "arg%d: %s" i typ)
    |> String.concat ", "
  in
  line 0 (Printf.sprintf "witness %s(%s): %s;" name args return_type)

let render_constructor (ir : t) =
  let assignments =
    ledger_declarations ir
    |> List.filter_map (fun d ->
         match compact_value_for_decl ir d with
         | None -> None
         | Some value -> Some (line 1 (Printf.sprintf "%s = %s;" d.compact_name value)))
  in
  match assignments with
  | [] -> ""
  | _ ->
      line 0 "constructor() {"
      ^ String.concat "" assignments
      ^ line 0 "}"

let render_local_constants (ir : t) =
  working_constants ir
  |> List.filter_map (fun d ->
       match compact_value_for_decl ir d with
       | None -> None
       | Some value ->
           Some
             (line 1
                (Printf.sprintf "const %s: %s = %s;" d.compact_name
                   d.value_type.compact_type value)))
  |> String.concat ""

let render_reject_message code reason =
  match reason with
  | None -> code
  | Some r -> code ^ ": " ^ r

type render_env = {
  assigned : (string, unit) Hashtbl.t;
  aliases : (string, string) Hashtbl.t;
  counters : (string, int) Hashtbl.t;
}

let create_render_env () =
  {
    assigned = Hashtbl.create 16;
    aliases = Hashtbl.create 16;
    counters = Hashtbl.create 16;
  }

let copy_render_env env =
  {
    assigned = Hashtbl.copy env.assigned;
    aliases = Hashtbl.copy env.aliases;
    counters = env.counters;
  }

let bind_existing env name =
  Hashtbl.replace env.assigned name ();
  Hashtbl.replace env.aliases name name

let fresh_binding env base =
  let next =
    match Hashtbl.find_opt env.counters base with
    | None -> 1
    | Some n -> n + 1
  in
  Hashtbl.replace env.counters base next;
  Printf.sprintf "%s__%d" base next

let rewrite_aliases env compact =
  let len = String.length compact in
  let is_ident_start = function
    | 'A' .. 'Z' | 'a' .. 'z' | '_' | '$' -> true
    | _ -> false
  in
  let is_ident_char = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '$' -> true
    | _ -> false
  in
  let buf = Buffer.create len in
  let rec copy_string i =
    if i >= len then i
    else
      let ch = compact.[i] in
      Buffer.add_char buf ch;
      if ch = '\\' && i + 1 < len then (
        Buffer.add_char buf compact.[i + 1];
        copy_string (i + 2))
      else if ch = '"' then i + 1
      else copy_string (i + 1)
  in
  let rec loop i =
    if i >= len then ()
    else
      let ch = compact.[i] in
      if ch = '"' then (
        (* DEF-E-10: copy the opening quote, then copy the string body
           verbatim (escape-aware) so identifiers inside string literals are
           never alias-rewritten. copy_string returns the index just after
           the closing quote. *)
        Buffer.add_char buf '"';
        loop (copy_string (i + 1)))
      else if is_ident_start ch then
        let j = ref (i + 1) in
        while !j < len && is_ident_char compact.[!j] do
          incr j
        done;
        let name = String.sub compact i (!j - i) in
        Buffer.add_string buf
          (Option.value (Hashtbl.find_opt env.aliases name) ~default:name);
        loop !j
      else (
        Buffer.add_char buf ch;
        loop (i + 1))
  in
  loop 0;
  Buffer.contents buf

(* R7-FOLLOWUP-2: rewrite aliases in BOTH renderings. The checked
   rendering carries "as Uint<64>" casts; rewriting is safe because no
   user compact name can collide ("as" is keyword-escaped to "as_",
   user names are lowercased so "Uint" is uncollidable). *)
let rewrite_expr_aliases env expr =
  {
    expr with
    compact = rewrite_aliases env expr.compact;
    compact_checked = rewrite_aliases env expr.compact_checked;
  }

let identifiers_in_compact compact =
  let len = String.length compact in
  let is_ident_start = function
    | 'A' .. 'Z' | 'a' .. 'z' | '_' | '$' -> true
    | _ -> false
  in
  let is_ident_char = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '$' -> true
    | _ -> false
  in
  let rec skip_string i =
    if i >= len then i
    else
      let ch = compact.[i] in
      if ch = '\\' && i + 1 < len then skip_string (i + 2)
      else if ch = '"' then i + 1
      else skip_string (i + 1)
  in
  let rec loop acc i =
    if i >= len then List.rev acc
    else
      let ch = compact.[i] in
      if ch = '"' then loop acc (skip_string (i + 1))
      else if is_ident_start ch then
        let j = ref (i + 1) in
        while !j < len && is_ident_char compact.[!j] do
          incr j
        done;
        loop (String.sub compact i (!j - i) :: acc) !j
      else loop acc (i + 1)
  in
  loop [] 0

let names_for_storage storage (ir : t) =
  let names = Hashtbl.create 16 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         if decl.storage = storage then Hashtbl.replace names decl.compact_name ());
  names

let expression_references_names names expr =
  identifiers_in_compact expr.compact
  |> List.exists (fun name -> Hashtbl.mem names name)

let expression_is_pure ledger_names witness_names expr =
  not
    (expression_references_names ledger_names expr
    || expression_references_names witness_names expr)

let rec statement_is_pure ledger_names witness_names = function
  | Assign { target; source; _ } ->
      expression_is_pure ledger_names witness_names target
      && expression_is_pure ledger_names witness_names source
  | MapInsert _ -> false
  | If { condition; then_body; else_body; _ } ->
      expression_is_pure ledger_names witness_names condition
      && List.for_all (statement_is_pure ledger_names witness_names) then_body
      && List.for_all (statement_is_pure ledger_names witness_names) else_body
  | HostCall _ -> false
  | Display { message; _ } ->
      expression_is_pure ledger_names witness_names message
  | Return { value; _ } ->
      expression_is_pure ledger_names witness_names value
  | Reject _ | ExitCircuit _ -> true

let circuit_is_pure ir circuit =
  let ledger_names = names_for_storage Ledger ir in
  let witness_names = names_for_storage Witness ir in
  List.for_all (statement_is_pure ledger_names witness_names) circuit.body

let type_annotation ir target =
  match find_decl_by_compact ir target with
  | Some d -> ": " ^ d.value_type.compact_type
  | None -> ""

let ensure_default_bindings ir env depth compact =
  let seen = Hashtbl.create 8 in
  identifiers_in_compact compact
  |> List.filter_map (fun name ->
       if Hashtbl.mem seen name then None
       else (
         Hashtbl.add seen name ();
         if Hashtbl.mem env.assigned name then None
         else
           match find_decl_by_compact ir name with
           | Some decl
             when decl.storage = Working && decl.value = None -> (
               match compact_default_value_for_decl decl with
               | Some value ->
                   bind_existing env name;
                   Some
                     (line depth
                        (Printf.sprintf "const %s%s = %s;" name
                           (type_annotation ir name) value))
               | None -> None)
           | _ -> None))
  |> String.concat ""

let render_local_binding ir env depth logical_name rhs =
  let binding_name =
    if Hashtbl.mem env.assigned logical_name then fresh_binding env logical_name
    else (
      Hashtbl.add env.assigned logical_name ();
      logical_name)
  in
  Hashtbl.replace env.aliases logical_name binding_name;
  line depth
    (Printf.sprintf "const %s%s = %s;" binding_name
       (type_annotation ir logical_name) rhs)

let rec render_statements ir env depth stmts =
  stmts |> List.map (render_statement ir env depth) |> String.concat ""

and render_statement ir env depth stmt =
  let render depth stmt =
    match stmt with
    | Assign { target; source; disclosure; _ } ->
        let defaults = ensure_default_bindings ir env depth source.compact in
        let source = rewrite_expr_aliases env source in
        let source_compact = rhs_for_target ir target source in
        let rhs =
          if disclosure || is_ledger_target ir target then
            if disclosure then Printf.sprintf "disclose(%s)" source_compact
            else source_compact
          else source_compact
        in
        defaults
        ^
        if is_ledger_target ir target then
          line depth (Printf.sprintf "%s = %s;" target.compact rhs)
        else render_local_binding ir env depth target.compact rhs
    | MapInsert { map_name; key; value; disclosure; _ } ->
        let defaults =
          ensure_default_bindings ir env depth key.compact
          ^ ensure_default_bindings ir env depth value.compact
        in
        let key_compact = rewrite_aliases env key.compact_checked in
        let value_compact = rewrite_aliases env value.compact_checked in
        let key_rhs = Printf.sprintf "disclose(%s)" key_compact in
        let value_rhs =
          if disclosure then Printf.sprintf "disclose(%s)" value_compact
          else value_compact
        in
        defaults
        ^
        line depth
          (Printf.sprintf "%s.insert(%s, %s);" map_name key_rhs value_rhs)
    | If { condition; then_body; else_body; _ } ->
        let defaults =
          ensure_default_bindings ir env depth condition.compact
        in
        let condition = rewrite_expr_aliases env condition in
        let then_text =
          render_statements ir (copy_render_env env) (depth + 1) then_body
        in
        let else_text =
          match else_body with
          | [] -> ""
          | body ->
              line depth "} else {"
              ^ render_statements ir (copy_render_env env) (depth + 1) body
        in
        defaults
        ^ line depth (Printf.sprintf "if (%s) {" condition.compact_checked)
        ^ then_text ^ else_text ^ line depth "}"
    | Reject { code; reason; _ } ->
        let msg =
          render_reject_message code reason |> compact_string_escaped
        in
        line depth (Printf.sprintf "assert(false, \"%s\");" msg)
    | HostCall { compact_target; args; returning; _ } ->
        let defaults =
          args
          |> List.map (fun a -> ensure_default_bindings ir env depth a.compact)
          |> String.concat ""
        in
        let args =
          args
          |> List.map (fun a -> rewrite_aliases env a.compact_checked)
          |> String.concat ", "
        in
        let call = Printf.sprintf "%s(%s)" compact_target args in
        defaults
        ^
        (match returning with
        | None -> line depth (call ^ ";")
        | Some r ->
            render_local_binding ir env depth r.compact call)
    | Display { message; _ } ->
        line depth (Printf.sprintf "// DISPLAY %s" message.source)
    | Return { value; _ } ->
        let defaults = ensure_default_bindings ir env depth value.compact in
        let value = rewrite_expr_aliases env value in
        defaults ^ line depth (Printf.sprintf "return %s;" value.compact_checked)
    | ExitCircuit _ -> line depth "return [];"
  in
  render depth stmt

let render_circuit (ir : t) (circuit : circuit) =
  let env = create_render_env () in
  List.iter
    (fun (d : declaration) -> bind_existing env d.compact_name)
    (working_constants ir);
  List.iter
    (fun (d : declaration) -> bind_existing env d.compact_name)
    circuit.public_args;
  let args =
    circuit.public_args
    |> List.map (fun (d : declaration) ->
         Printf.sprintf "%s: %s" d.compact_name d.value_type.compact_type)
    |> String.concat ", "
  in
  let body = render_statements ir env 1 circuit.body in
  (* DEF-E-29: exit detection used to scan only the top level of the body,
     so a Return/ExitCircuit nested inside an If went unseen and the
     circuit was treated as exit-less (for unit circuits that meant a
     redundant compensating return [] appended after an exit already
     existed inside a branch). Detect nested exits recursively. The
     compensating append stays for genuinely exit-less unit circuits, and
     non-unit circuits render exactly as before — the generated
     choose-style circuits rely on branch-only returns (refusing them
     breaks the replay-schema property pipeline). *)
  let rec has_exit_statement = function
    | ExitCircuit _ | Return _ -> true
    | If { then_body; else_body; _ } ->
        List.exists has_exit_statement then_body
        || List.exists has_exit_statement else_body
    | Assign _ | MapInsert _ | HostCall _ | Display _ | Reject _ -> false
  in
  let has_exit = List.exists has_exit_statement circuit.body in
  let circuit_keyword =
    if circuit_is_pure ir circuit then "export pure circuit"
    else "export circuit"
  in
  line 0
    (Printf.sprintf "%s %s(%s): %s {" circuit_keyword circuit.compact_name args
       circuit.return_type)
  ^ render_local_constants ir
  ^ body
  ^ (if has_exit || circuit.return_type <> "[]" then "" else line 1 "return [];")
  ^ line 0 "}"

(* FIX2 Track A: working-storage OCCURS tables have no Compact
   representation. The lowerer scalarizes fully static tables (their
   names then vanish from every statement), but any surviving
   reference would be emitted as a scalar use of the table — a silent
   miscompile (DEMO v4b: `slot[idx]` over scalar `slot`, with the
   SLOT(n) pre-assignments vanished). Refuse loudly when emission
   would materialize such a table, naming the item and its source
   location. Tables with no surviving reference keep compiling
   byte-identically. *)
let expression_identifiers expr =
  identifiers_in_compact expr.compact
  @ identifiers_in_compact expr.compact_checked

let rec statement_identifiers = function
  | Assign { target; source; _ } ->
      expression_identifiers target @ expression_identifiers source
  | MapInsert { key; value; _ } ->
      expression_identifiers key @ expression_identifiers value
  | If { condition; then_body; else_body; _ } ->
      expression_identifiers condition
      @ List.concat_map statement_identifiers then_body
      @ List.concat_map statement_identifiers else_body
  | HostCall { args; returning; _ } ->
      List.concat_map expression_identifiers args
      @
      (match returning with
      | None -> []
      | Some r -> expression_identifiers r)
  | Return { value; _ } -> expression_identifiers value
  (* Display renders as a `//` comment and Reject reasons render inside
     a string literal, so neither can materialize a scalar use. *)
  | Display _ | Reject _ | ExitCircuit _ -> []

let referenced_compact_names (ir : t) =
  let referenced = Hashtbl.create 64 in
  let add name = Hashtbl.replace referenced name () in
  List.iter
    (fun circuit ->
      List.iter
        (fun (d : declaration) -> add d.compact_name)
        circuit.public_args;
      List.iter
        (fun stmt -> List.iter add (statement_identifiers stmt))
        circuit.body)
    ir.circuits;
  referenced

let check_no_working_occurs_use (ir : t) =
  let referenced = referenced_compact_names ir in
  List.iter
    (fun (d : declaration) ->
      if
        d.storage = Working && d.occurs <> None
        && Hashtbl.mem referenced d.compact_name
      then
        let occurs_text =
          match d.occurs with
          | Some (count, _) -> Printf.sprintf "OCCURS %d TIMES" count
          | None -> "OCCURS"
        in
        failwith
          (Printf.sprintf
             "MIDNIGHT-WORKING-OCCURS-UNSUPPORTED: working-storage item %s at \
              %s:%d:%d is declared with %s, which Compact emission cannot \
              lower; refusing to emit a scalar use of an unlowered table"
             d.source_name d.loc.filename d.loc.line_start d.loc.col_start
             occurs_text))
    ir.declarations

let render (ir : t) =
  check_no_working_occurs_use ir;
  let buf = Buffer.create 4096 in
  Buffer.add_string buf language_pragma;
  Buffer.add_string buf "import CompactStandardLibrary;\n\n";
  ledger_declarations ir
  |> List.iter (fun d -> Buffer.add_string buf (render_ledger_declaration d));
  Buffer.add_char buf '\n';
  witness_declarations ir
  |> List.iter (fun d -> Buffer.add_string buf (render_witness_declaration d));
  Buffer.add_char buf '\n';
  let constructor = render_constructor ir in
  if constructor <> "" then (
    Buffer.add_string buf constructor;
    Buffer.add_char buf '\n');
  let circuits = List.map (render_circuit ir) ir.circuits in
  Buffer.add_string buf (String.concat "\n" circuits);
  Buffer.contents buf

open Cabol_common.Ast

type result =
  | Outside_subset
  | Invalid of Privacy_input.diagnostic list
  | Checked of Privacy_input.checked

type contract_result =
  | Contract_outside
  | Contract_invalid of Privacy_input.diagnostic list
  | Typed_contract of Privacy_input.contract

exception Outside
exception Invalid_source of Privacy_input.diagnostic list

let frontend = "cabol"

let span (loc : loc) : Privacy_input.span =
  {
    filename = loc.filename;
    line_start = loc.line_start;
    col_start = loc.col_start;
    line_end = loc.line_end;
    col_end = loc.col_end;
  }

let invalid loc code message =
  raise
    (Invalid_source
       [ { Privacy_input.code = code; message; span = span loc } ])

let resolve_callback callback =
  String.map (function '_' -> '-' | ch -> Char.uppercase_ascii ch) callback

let is_fetch_callback target =
  resolve_callback target = "GET-LOCAL-WITNESS"

let declaration_id ordinal : Privacy_input.declaration_id =
  { frontend; ordinal }

let id_table (decls : Midnight_ir.declaration list) =
  let table = Hashtbl.create (List.length decls) in
  List.iteri
    (fun ordinal (decl : Midnight_ir.declaration) ->
      if Hashtbl.mem table decl.compact_name then
        invalid decl.loc "MIDNIGHT-CABOL-PRIVACY-NAME-COLLISION"
          ("CABOL declarations share the native name " ^ decl.compact_name);
      Hashtbl.add table decl.compact_name (declaration_id ordinal))
    decls;
  table

let declaration_by_id (decls : Midnight_ir.declaration list) id =
  let rec find ordinal = function
    | [] -> None
    | decl :: rest ->
        if declaration_id ordinal = id then Some decl
        else find (ordinal + 1) rest
  in
  find 0 decls

let ordinal_by_compact decls compact =
  let rec find ordinal = function
    | [] -> None
    | (decl : Midnight_ir.declaration) :: rest ->
        if String.equal decl.compact_name compact then Some ordinal
        else find (ordinal + 1) rest
  in
  find 0 decls

let ids_for_entry decls (circuit : Midnight_ir.circuit) =
  List.map
    (fun (arg : Midnight_ir.declaration) ->
      match ordinal_by_compact decls arg.compact_name with
      | Some ordinal -> declaration_id ordinal
      | None -> invalid circuit.Midnight_ir.loc
          "MIDNIGHT-CABOL-PRIVACY-ARGUMENT"
          ("Entry argument " ^ arg.compact_name ^ " does not resolve to a declaration"))
    circuit.Midnight_ir.public_args

(* Split on a delimiter only at the top level: parentheses, brackets and
   quoted literals never split. *)
let split_top_level text delimiter =
  let parts = ref [] in
  let start = ref 0 in
  let depth_paren = ref 0 in
  let depth_bracket = ref 0 in
  let in_string = ref false in
  let escaped = ref false in
  let flush index =
    parts := String.sub text !start (index - !start) :: !parts;
    start := index + 1 in
  String.iteri (fun index ch ->
    if !in_string then (
      if !escaped then escaped := false
      else if ch = '\\' then escaped := true
      else if ch = '"' then in_string := false
    ) else match ch with
      | '"' -> in_string := true
      | '(' -> incr depth_paren
      | ')' -> decr depth_paren
      | '[' -> incr depth_bracket
      | ']' -> decr depth_bracket
      | _ when ch = delimiter && !depth_paren = 0 && !depth_bracket = 0 ->
          flush index
      | _ -> ()) text;
  parts := String.sub text !start (String.length text - !start) :: !parts;
  List.rev_map String.trim !parts

let unescape text =
  let buf = Buffer.create (String.length text) in
  let index = ref 0 in
  let length = String.length text in
  while !index < length do
    let ch = text.[!index] in
    if ch = '\\' && !index + 1 < length then
      let next = text.[!index + 1] in
      (match next with
      | '\\' -> Buffer.add_char buf '\\'; index := !index + 2
      | '"' -> Buffer.add_char buf '"'; index := !index + 2
      | 'x' when !index + 3 < length ->
          let hex = String.sub text (!index + 2) 2 in
          (match int_of_string_opt ("0x" ^ hex) with
          | Some code -> Buffer.add_char buf (Char.chr code); index := !index + 4
          | None -> Buffer.add_char buf ch; incr index)
      | _ -> Buffer.add_char buf ch; incr index)
    else (Buffer.add_char buf ch; incr index)
  done;
  Buffer.contents buf

(* Bytes literals render as [pad(width, "text")] or ["text"]. The width is
   advisory here: the typed boundary re-checks the exact/padded policy
   against the using declaration. An empty [pad(width, "")] is the native
   zero fill (LOW-VALUES and the default pad), so it carries [width] zero
   bytes rather than an empty value. *)
let parse_bytes_literal compact =
  let compact = String.trim compact in
  let length = String.length compact in
  if length >= 2 && compact.[0] = '"' && compact.[length - 1] = '"' then
    Some (unescape (String.sub compact 1 (length - 2)))
  else if String.length compact > 5 && String.sub compact 0 4 = "pad("
       && compact.[length - 1] = ')' then
    let inner = String.sub compact 4 (length - 5) in
    (match split_top_level inner ',' with
    | [ width_text; literal ] ->
        let literal = String.trim literal in
        let literal_length = String.length literal in
        if literal_length >= 2 && literal.[0] = '"'
           && literal.[literal_length - 1] = '"' then
          let text = unescape (String.sub literal 1 (literal_length - 2)) in
          if text = "" then
            match int_of_string_opt (String.trim width_text) with
            | Some width when width >= 1 && width <= Sys.max_string_length -> Some (String.make width '\000')
            | _ -> None
          else Some text
        else None
    | _ -> None)
  else None

let hash_prefix = "persistentHash<"

let is_prefix prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let parse_hash compact =
  let compact = String.trim compact in
  if String.length compact <= String.length hash_prefix
     || String.sub compact 0 (String.length hash_prefix) <> hash_prefix then None
  else
    let rest = String.sub compact (String.length hash_prefix)
      (String.length compact - String.length hash_prefix) in
    if rest = "" then None
    else if rest.[0] = '[' then
      (* Multi-argument form: persistentHash<[T1, T2]>([a1, a2]). *)
      let close = try String.index rest ']' with Not_found -> -1 in
      if close < 0 then None
      else
        let after_types = String.sub rest (close + 1) (String.length rest - close - 1) in
        let last = String.length after_types - 1 in
        if String.length after_types < 5 || after_types.[0] <> '>'
           || after_types.[1] <> '(' || after_types.[2] <> '['
           || after_types.[last] <> ')' || after_types.[last - 1] <> ']' then None
        else
          let args = String.trim (String.sub after_types 3 (String.length after_types - 5)) in
          if args = "" then None
          else Some (split_top_level args ',')
    else
      (* Single-argument form: persistentHash<T>(a). The type token is read
         first because Uint<64>/Bytes<N> contain '>' themselves. *)
      let token_length =
        if is_prefix "Boolean" rest then Some 7
        else if is_prefix "Uint<" rest || is_prefix "Bytes<" rest then
          match String.index_opt rest '>' with Some index -> Some (index + 1) | None -> None
        else None in
      match token_length with
      | None -> None
      | Some length ->
          let after_type = String.sub rest length (String.length rest - length) in
          let last = String.length after_type - 1 in
          if String.length after_type < 3 || after_type.[0] <> '>'
             || after_type.[1] <> '(' || after_type.[last] <> ')' then None
          else Some [ String.sub after_type 2 (String.length after_type - 3) ]

let picture_uint_max picture =
  (* Slice admits plain digit pictures such as "9": the bound is explicit.
     Anything else stays on the existing route rather than guessing. *)
  if String.length picture > 0 && String.length picture <= 18
     && String.for_all (fun ch -> ch = '9') picture then
    let max = ref 0 in
    String.iter (fun _ -> max := !max * 10 + 9) picture;
    Some !max
  else None

let compact_type (decl : Midnight_ir.declaration) : Privacy_input.value_type option =
  match decl.Midnight_ir.value_type with
  | { compact_type = "Boolean"; _ } -> Some Privacy_input.Boolean
  | { compact_type = "Uint<64>"; picture = Some picture; _ } -> (
      match picture_uint_max picture with
      | Some max -> Some (Privacy_input.Uint { bits = 64; max })
      | None -> None)
  | { compact_type; usage; _ } when String.length compact_type > 7
      && String.sub compact_type 0 6 = "Bytes<" -> (
      match int_of_string_opt (String.sub compact_type 6 (String.length compact_type - 7)) with
      | Some width when width >= 1 ->
          let policy : Privacy_input.bytes_policy =
            match usage with Some OctetVector -> Exact | _ -> Padded in
          Some (Privacy_input.Bytes { width; policy })
      | _ -> None)
  | _ -> None

let zero_bytes width =
  if width >= 0 && width <= Sys.max_string_length then String.make width '\000' else ""

let initial_value (decl : Midnight_ir.declaration) width_policy =
  let invalid_initializer () =
    invalid decl.loc "MIDNIGHT-CABOL-PRIVACY-INITIALIZER"
      ("Declaration " ^ decl.compact_name ^ " has an initializer outside the privacy slice")
  in
  match decl.storage, decl.value with
  | Midnight_ir.Linkage, None -> Privacy_input.Absent
  | Midnight_ir.Witness, None -> Privacy_input.Absent
  | Midnight_ir.Witness, Some _ -> raise Outside
  | Midnight_ir.Linkage, Some _ -> invalid_initializer ()
  | _, Some (OpBool value) -> Privacy_input.Bool value
  | _, Some (OpInteger n) -> Privacy_input.Uint_lit n
  | _, Some (OpLiteral text) -> Privacy_input.Bytes_lit text
  | _, Some (OpIdentifier ("LOW-VALUE" | "LOW-VALUES")) -> (
      match width_policy with
      | `Boolean -> Privacy_input.Bool false
      | `Uint -> Privacy_input.Uint_lit 0
      | `Bytes width -> Privacy_input.Bytes_lit (zero_bytes width)
      | `Missing -> invalid_initializer ())
  | _, None -> (
      (* Ledger and working declarations without VALUE keep the runtime
         defaults: false, zero, and zero-filled bytes. *)
      match width_policy with
      | `Boolean -> Privacy_input.Bool false
      | `Uint -> Privacy_input.Uint_lit 0
      | `Bytes width -> Privacy_input.Bytes_lit (zero_bytes width)
      | `Missing -> invalid_initializer ())
  | _, Some _ -> invalid_initializer ()

let source_declaration ordinal (decl : Midnight_ir.declaration) =
  let storage =
    match decl.storage with
    | Midnight_ir.Ledger -> Privacy_input.Public_ledger
    | Midnight_ir.Working -> Privacy_input.Local
    | Midnight_ir.Linkage -> Privacy_input.Public_argument
    | Midnight_ir.Witness -> Privacy_input.Witness
  in
  let value_type = match compact_type decl with
    | Some value_type -> value_type
    | None -> raise Outside in
  (* Unsigned linkage stays on the existing CABOL route: the typed boundary
     admits no Uint public arguments (no runtime narrower-bound check), and
     claiming such a source here as Invalid would newly reject what the
     legacy route still handles. *)
  (match storage, value_type with
  | Privacy_input.Public_argument, Privacy_input.Uint _ -> raise Outside
  | _ -> ());
  let width_policy = match value_type with
    | Privacy_input.Boolean -> `Boolean
    | Privacy_input.Uint _ -> `Uint
    | Privacy_input.Bytes { width; _ } -> `Bytes width
    | Privacy_input.Unit -> `Missing in
  { Privacy_input.id = declaration_id ordinal;
    name = decl.source_name;
    value_type;
    storage;
    initial_value = initial_value decl width_policy;
    span = span decl.loc }

let is_valid_compact_identifier text =
  let valid_first = function 'a' .. 'z' | 'A' .. 'Z' | '_' -> true | _ -> false in
  let valid_rest = function
    | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  String.length text > 0 && valid_first text.[0]
  && String.for_all valid_rest text

(* Trusted CABOL compatibility bridge only: this re-reads the legacy
   compact_checked strings produced by CABOL's own checked lowering (the
   same established seam as Cabol_boolean_adapter), never a family adapter.
   Sub-expressions carry the enclosing statement's span: that is the only
   original provenance available on this bridge, and family routes must
   directly construct typed input instead. *)
let parse_expression ~loc ids compact =
  let rec parse compact =
    let compact = Direct_zkir_plan.strip_balanced_outer_parens (String.trim compact) in
    match compact with
    | "true" -> Privacy_input.Bool_lit (true, span loc)
    | "false" -> Privacy_input.Bool_lit (false, span loc)
    | _ -> (
        match parse_bytes_literal compact with
        | Some text -> Privacy_input.Bytes_lit (text, span loc)
        | None -> (
            match int_of_string_opt compact with
            | Some n -> Privacy_input.Uint_lit (n, span loc)
            | None -> (
                match parse_hash compact with
                | Some args ->
                    Privacy_input.Hash { args = List.map parse args; span = span loc }
                | None -> (
                    match Direct_zkir_plan.parse_top_level_binary compact with
                    | Some (left, "==", right) ->
                        Privacy_input.Equal (parse left, parse right, span loc)
                    | Some (left, "!=", right) ->
                        Privacy_input.Not
                          (Privacy_input.Equal (parse left, parse right, span loc), span loc)
                    | Some (left, "&&", right) ->
                        Privacy_input.And (parse left, parse right, span loc)
                    | Some (left, "||", right) ->
                        Privacy_input.Or (parse left, parse right, span loc)
                    | Some _ -> raise Outside
                    | None ->
                        match Direct_zkir_plan.parse_unary_not compact with
                        | Some operand -> Privacy_input.Not (parse operand, span loc)
                        | None ->
                        if not (is_valid_compact_identifier compact) then
                          invalid loc "MIDNIGHT-CABOL-PRIVACY-EXPRESSION"
                            ("CABOL privacy expression is not a supported typed literal, hash or reference: " ^ compact);
                        (match Hashtbl.find_opt ids compact with
                        | Some id -> Privacy_input.Reference (id, span loc)
                        | None ->
                            invalid loc "MIDNIGHT-CABOL-PRIVACY-REFERENCE"
                              ("Unresolved CABOL privacy reference " ^ compact))))))
  in
  parse compact

let compact_target ~loc ids expression =
  let compact =
    Direct_zkir_plan.strip_balanced_outer_parens expression.Midnight_ir.compact_checked
  in
  match Hashtbl.find_opt ids compact with
  | Some id -> id
  | None ->
      if is_valid_compact_identifier compact then
        invalid loc "MIDNIGHT-CABOL-PRIVACY-REFERENCE"
          ("Unresolved CABOL privacy assignment target " ^ compact)
      else
        invalid loc "MIDNIGHT-CABOL-PRIVACY-TARGET"
          "CABOL assignment target is not a declaration reference"

let rec translate_statements ~decls ~ids statements =
  List.concat_map
    (fun (statement : Midnight_ir.statement) ->
      let loc =
        match statement with
        | Midnight_ir.Assign { loc; _ }
        | Midnight_ir.If { loc; _ }
        | Midnight_ir.Reject { loc; _ }
        | Midnight_ir.HostCall { loc; _ }
        | Midnight_ir.ExitCircuit loc -> loc
        | _ -> raise Outside
      in
      let source_span = span loc in
      match statement with
      | Midnight_ir.Assign { target; source; disclosure; loc; _ } ->
          let target_id = compact_target ~loc ids target in
          let target_decl =
            match declaration_by_id decls target_id with
            | Some decl -> decl
            | None -> invalid loc "MIDNIGHT-CABOL-PRIVACY-REFERENCE" "Unresolved assignment target"
          in
          (match target_decl.storage, disclosure with
          | Midnight_ir.Ledger, true ->
              [ Privacy_input.Write_public
                  { target = target_id; value = parse_expression ~loc ids source.compact_checked; span = source_span } ]
          | Midnight_ir.Ledger, false ->
              invalid loc "MIDNIGHT-CABOL-PRIVACY-WRITE" "Ledger assignment must explicitly disclose the public write"
          | (Midnight_ir.Working | Midnight_ir.Witness), false ->
              [ Privacy_input.Assign_local
                  { target = target_id; value = parse_expression ~loc ids source.compact_checked; span = source_span } ]
          | (Midnight_ir.Working | Midnight_ir.Witness | Midnight_ir.Linkage), true ->
              invalid loc "MIDNIGHT-CABOL-PRIVACY-WRITE" "Disclosure writes must target ledger storage"
          | Midnight_ir.Linkage, false ->
              invalid loc "MIDNIGHT-CABOL-PRIVACY-WRITE" "Assignment must target ledger, working or witness storage")
      | Midnight_ir.If { condition; then_body; else_body; loc } ->
          [ Privacy_input.If
              { condition = parse_expression ~loc ids condition.compact_checked;
                then_body = translate_statements ~decls ~ids then_body;
                else_body = translate_statements ~decls ~ids else_body;
                span = source_span } ]
      | Midnight_ir.Reject { code; reason; loc = _ } ->
          [ Privacy_input.Reject
              { code; message = Option.value reason ~default:"Transaction rejected"; span = source_span } ]
      | Midnight_ir.HostCall { target; args; arg_types; returning; loc; _ } ->
          if not (is_fetch_callback target) then raise Outside;
          if args <> [] || arg_types <> [] then
            invalid loc "MIDNIGHT-CABOL-PRIVACY-CALLBACK"
              ("Witness callback " ^ target ^ " takes no arguments under this boundary");
          (match returning with
          | None ->
              invalid loc "MIDNIGHT-CABOL-PRIVACY-CALLBACK"
                ("Witness callback " ^ target ^ " requires a RETURNING target")
          | Some target_expression ->
              let target_id = compact_target ~loc ids target_expression in
              (match declaration_by_id decls target_id with
              | Some decl when decl.storage = Midnight_ir.Witness ->
                  [ Privacy_input.Fetch_witness
                      { callback = target; target = target_id; span = source_span } ]
              | _ ->
                  invalid loc "MIDNIGHT-CABOL-PRIVACY-CALLBACK"
                    ("Witness callback " ^ target ^ " must return into witness storage")))
      | Midnight_ir.ExitCircuit loc -> [ Privacy_input.Return_unit (span loc) ]
      | _ -> raise Outside)
    statements

let supported_statements statements =
  let rec supported = function
    | [] -> true
    | Midnight_ir.Assign _ :: rest
    | Midnight_ir.Reject _ :: rest
    | Midnight_ir.HostCall _ :: rest
    | Midnight_ir.ExitCircuit _ :: rest -> supported rest
    | Midnight_ir.If { then_body; else_body; _ } :: rest ->
        supported then_body && supported else_body && supported rest
    | _ -> false
  in
  supported statements

let supported_host_calls statements =
  let rec check = function
    | [] -> true
    | Midnight_ir.HostCall { target; _ } :: rest ->
        (* Enrolled callbacks stay inside the subset so a malformed shape
           (arguments supplied, RETURNING missing or mistargeted) fails as
           Invalid during translation. Unenrolled callbacks stay on the
           existing CABOL route. *)
        if is_fetch_callback target then check rest else false
    | Midnight_ir.If { then_body; else_body; _ } :: rest ->
        check then_body && check else_body && check rest
    | _ :: rest -> check rest
  in
  check statements

let declaration_shape_supported decls =
  List.for_all
    (fun (decl : Midnight_ir.declaration) ->
      compact_type decl <> None
      && decl.map_of = None
      && decl.occurs = None)
    decls

let circuit_supported (circuit : Midnight_ir.circuit) =
  String.equal circuit.return_type "[]"
  && List.for_all
      (fun (arg : Midnight_ir.declaration) -> compact_type arg <> None)
      circuit.public_args
  && supported_statements circuit.body
  && supported_host_calls circuit.body

(* Existing IR Error diagnostics are preserved, never erased: a lowering
   that already failed keeps failing here as Invalid. *)
let ir_errors (ir : Midnight_ir.t) : Privacy_input.diagnostic list =
  List.filter_map (fun (d : Midnight_ir.diagnostic) ->
    match d.severity with
    | Midnight_ir.Error ->
        Some (({ code = d.code; message = d.message; span = span d.loc } : Privacy_input.diagnostic))
    | Midnight_ir.Info | Midnight_ir.Warning -> None) ir.diagnostics

let contract_of_ir (ir : Midnight_ir.t) =
  match ir_errors ir with
  | errors when errors <> [] -> Contract_invalid errors
  | _ -> (match ir.circuits with
  | [] -> Contract_outside
  | circuits
    when ir.Midnight_ir.synthetic_values = []
         && declaration_shape_supported ir.declarations
         && List.for_all circuit_supported circuits ->
      (try
         let ids = id_table ir.declarations in
         let declarations =
           List.mapi source_declaration ir.declarations
         in
         List.iter
           (fun (decl : Midnight_ir.declaration) ->
             if decl.storage = Midnight_ir.Linkage
                && not
                     (List.exists
                        (fun (circuit : Midnight_ir.circuit) ->
                          List.exists
                            (fun (arg : Midnight_ir.declaration) ->
                              String.equal arg.compact_name decl.compact_name
                              && arg.storage = Midnight_ir.Linkage)
                            circuit.public_args)
                        circuits)
             then
               invalid decl.loc "MIDNIGHT-CABOL-PRIVACY-ARGUMENT"
                 ("CABOL linkage declaration " ^ decl.compact_name
                ^ " is not a public argument of any entry"))
           ir.declarations;
         let entries = List.mapi (fun index (circuit : Midnight_ir.circuit) ->
           {
             Privacy_input.id = declaration_id (List.length ir.declarations + index);
             name = circuit.source_name;
             arguments = ids_for_entry ir.declarations circuit;
             effects = translate_statements ~decls:ir.declarations ~ids circuit.body;
             result_type = Privacy_input.Unit;
             span = span circuit.loc;
           }) circuits in
         let contract =
           {
             Privacy_input.frontend = frontend;
             name = ir.contract_name;
             target = Privacy_input.Midnight_zkir_v1;
             declarations;
             entries;
             span = span (List.hd circuits).loc;
           }
         in
         Typed_contract contract
       with
      | Outside -> Contract_outside
      | Invalid_source diagnostics -> Contract_invalid diagnostics)
  | _ -> Contract_outside)

let of_ir (ir : Midnight_ir.t) =
  match ir_errors ir with
  | errors when errors <> [] -> Invalid errors
  | _ when not (List.exists (fun (decl : Midnight_ir.declaration) ->
      decl.storage = Midnight_ir.Ledger) ir.declarations) -> Outside_subset
  | _ ->
    match contract_of_ir ir with
    | Typed_contract contract ->
        (match Privacy_input.check contract with
        | Ok checked -> Checked checked
        | Error diagnostics -> Invalid diagnostics)
    | Contract_outside -> Outside_subset
    | Contract_invalid diagnostics -> Invalid diagnostics

(** Lane R: backend exec-IR emitter (`contract.midnight-exec.json`).

    Execution-facing IR for Lane E's generic JS executor, derived from the
    same backend AST + wire program that feed the ZKIR emitter. Consumes
    [Midnight_ir.t] plus [Direct_zkir_wire_program.to_yojson] (the same
    stage-composition convention [Direct_zkir_emit] uses for the encoder
    input). Schema: [SCHEMA.md] in the Lane R dossier. Fail-closed: anything
    unmappable marks the circuit unavailable with a reason; nothing guessed. *)

open Midnight_ir

(* Midnight_ir.severity's [Error] shadows [Result.Error]; fail-closed
   problems use this alias instead. *)
let error problem : ('a, string * string) Result.t = Result.Error problem

(* ---------- JSON access helpers (mirror direct_zkir_emit conventions) --- *)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with
  | Some (`String value) -> Some value
  | _ -> None

let assoc_int name json =
  match assoc name json with
  | Some (`Int value) -> Some value
  | _ -> None

let assoc_bool name json =
  match assoc name json with
  | Some (`Bool value) -> Some value
  | _ -> None

let assoc_list name json =
  match assoc name json with
  | Some (`List values) -> values
  | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function
       | `String value -> Some value
       | _ -> None)

let field_or_null name json = Option.value (assoc name json) ~default:`Null

(* ---------- typed wire-table projection ---------- *)

type wire = {
  id : string;
  name : string option;
  typ : string option;
  role : string option;
  storage : string option;
  constant : string option;
  occurs_count : int option;
  vector_element_type : string option;
}

let wire_of_json json =
  {
    id = Option.value (assoc_string "wireId" json) ~default:"";
    name = assoc_string "valueName" json;
    typ = assoc_string "type" json;
    role = assoc_string "role" json;
    storage = assoc_string "storage" json;
    constant =
      (match assoc "constantValue" json with
      | Some (`String value) -> Some value
      | _ -> None);
    occurs_count = assoc_int "occursCount" json;
    vector_element_type = assoc_string "vectorElementType" json;
  }

(* ---------- typed expression/operation row projection ---------- *)

type expr_row = {
  instr_id : string;
  expr_id : string option;
  kind : string option;
  operator : string option;
  operator_kind : string option;
  literal : Yojson.Safe.t option;
  literal_width : int option;
  expr_type : string option;
  children : string list;
  cond_id : string option;
  then_id : string option;
  else_id : string option;
  slice_offset : int option;
  slice_width : int option;
  (* map-lookup payload (direct_zkir_draft.ml:600-606). *)
  map_wire : string option;
  key_wire : string option;
  input_wires : string list;
  output_wires : string list;
}

let expr_row_of_json json =
  let si = Option.value (assoc "sourceInstruction" json) ~default:`Null in
  {
    instr_id = Option.value (assoc_string "sourceInstructionId" json) ~default:"";
    expr_id = assoc_string "expressionId" si;
    kind = assoc_string "expressionKind" si;
    operator = assoc_string "operator" si;
    operator_kind = assoc_string "operatorKind" si;
    literal = assoc "literalValue" si;
    literal_width = assoc_int "literalWidth" si;
    expr_type = assoc_string "expressionType" si;
    children = assoc_string_list "childExpressionIds" si;
    cond_id = assoc_string "conditionExpressionId" si;
    then_id = assoc_string "thenExpressionId" si;
    else_id = assoc_string "elseExpressionId" si;
    slice_offset = assoc_int "sliceOffset" si;
    slice_width = assoc_int "sliceWidth" si;
    map_wire = assoc_string "mapInputWireId" si;
    key_wire = assoc_string "keyInputWireId" si;
    input_wires = assoc_string_list "inputWireIds" json;
    output_wires = assoc_string_list "outputWireIds" json;
  }

type op_row = {
  op_instr_id : string;
  op_kind : string option;
  op_input_wires : string list;
  op_output_wires : string list;
  expr_roots : string list;
  assign_expr : string option;
  assign_target : string option;
  assign_target_type : string option;
  assign_target_storage : string option;
  assign_target_wire : string option;
  assign_value_wire : string option;
  assign_disclosure : bool;
  reject_code : string option;
  reject_reason : string option;
  host_target : string option;
  host_compact_target : string option;
  host_arg_exprs : string list;
  host_return_wire : string option;
  host_return_type : string option;
  return_wire : string option;
  return_type : string option;
  (* map-insert payload (direct_zkir_draft.ml:759-777). *)
  map_name : string option;
  map_value_type : string option;
  map_key_expr : string option;
  map_key_wire : string option;
  map_value_expr : string option;
  map_value_wire : string option;
  map_write_operation : string option;
  map_write_source_operation : string option;
  map_write_semantics : string option;
  map_read_modify_write : bool option;
  map_read_modify_operator : string option;
  map_disclosure : bool;
}

let op_row_of_json json =
  let si = Option.value (assoc "sourceInstruction" json) ~default:`Null in
  let target_value = Option.value (assoc "targetValue" si) ~default:`Null in
  let returning = Option.value (assoc "returning" si) ~default:`Null in
  {
    op_instr_id =
      Option.value (assoc_string "sourceInstructionId" json) ~default:"";
    op_kind = assoc_string "operationKind" si;
    op_input_wires = assoc_string_list "inputWireIds" json;
    op_output_wires = assoc_string_list "outputWireIds" json;
    expr_roots = assoc_string_list "expressionReadIds" si;
    assign_expr = assoc_string "expressionId" si;
    assign_target = assoc_string "target" si;
    assign_target_type = assoc_string "targetType" si;
    assign_target_storage = assoc_string "storage" target_value;
    assign_target_wire = assoc_string "targetValueOutputWireId" si;
    assign_value_wire = assoc_string "sourceExpressionInputWireId" si;
    assign_disclosure = Option.value (assoc_bool "disclosure" si) ~default:false;
    reject_code = assoc_string "code" si;
    reject_reason = assoc_string "reason" si;
    host_target = assoc_string "target" si;
    host_compact_target = assoc_string "compactTarget" si;
    host_arg_exprs = assoc_string_list "argumentExpressionIds" si;
    host_return_wire = assoc_string "returningValueOutputWireId" si;
    host_return_type = assoc_string "type" returning;
    return_wire = assoc_string "returnExpressionInputWireId" si;
    return_type = assoc_string "returnType" si;
    map_name = assoc_string "mapName" si;
    map_value_type = assoc_string "mapValueType" si;
    map_key_expr = assoc_string "keyExpressionId" si;
    map_key_wire = assoc_string "keyExpressionInputWireId" si;
    map_value_expr = assoc_string "valueExpressionId" si;
    map_value_wire = assoc_string "valueExpressionInputWireId" si;
    map_write_operation = assoc_string "mapWriteOperation" si;
    map_write_source_operation = assoc_string "mapWriteSourceOperation" si;
    map_write_semantics = assoc_string "mapWriteSemantics" si;
    map_read_modify_write = assoc_bool "mapReadModifyWrite" si;
    map_read_modify_operator = assoc_string "mapReadModifyOperator" si;
    map_disclosure = Option.value (assoc_bool "disclosure" si) ~default:false;
  }

(* ---------- resolved values (no string-embedded code in output) ---------- *)

type value =
  | VUint of string
  | VBool of bool
  | VBytes of string (* lowercase hex *)
  | VMapInitial (* E1 item 3: empty-map constructor marker for map cells *)

let value_json = function
  | VUint decimal -> `Assoc [ ("kind", `String "uint"); ("value", `String decimal) ]
  | VBool boolean -> `Assoc [ ("kind", `String "boolean"); ("value", `Bool boolean) ]
  | VBytes hex -> `Assoc [ ("kind", `String "bytes"); ("hex", `String hex) ]
  | VMapInitial -> `Assoc [ ("kind", `String "map-initial") ]

let is_ascii_digit = function
  | '0' .. '9' -> true
  | _ -> false

let parse_decimal text =
  let text = String.trim text in
  if String.length text > 0 && String.for_all is_ascii_digit text then Some text
  else None

(* Decode one Compact string-literal body produced by
   [Midnight_ir.compact_string_escaped] (midnight_ir.ml:907): the only escapes
   the escaper emits are [\\], an escaped double quote, and [\xHH] for control / non-ASCII
   bytes. Anything else after a backslash, a trailing backslash, or [\x]
   not followed by two hex digits is malformed and fails closed with a
   located error — never silently kept or dropped. *)
let decode_compact_literal_body ~context body =
  let len = String.length body in
  let buf = Buffer.create len in
  let hex_value ch =
    match ch with
    | '0' .. '9' -> Some (Char.code ch - Char.code '0')
    | 'a' .. 'f' -> Some (Char.code ch - Char.code 'a' + 10)
    | 'A' .. 'F' -> Some (Char.code ch - Char.code 'A' + 10)
    | _ -> None
  in
  let located code detail index =
    Result.Error
      (code, Printf.sprintf "%s: %s at body byte %d" context detail index)
  in
  let rec loop index =
    if index >= len then Ok (Buffer.contents buf)
    else
      match body.[index] with
      | '\\' -> (
          if index + 1 >= len then
            located "constant-pad-escape-truncated" "trailing backslash"
              index
          else
            match body.[index + 1] with
            | '\\' ->
                Buffer.add_char buf '\\';
                loop (index + 2)
            | '"' ->
                Buffer.add_char buf '"';
                loop (index + 2)
            | 'x' -> (
                if index + 3 >= len then
                  located "constant-pad-escape-truncated"
                    "truncated \\x escape" index
                else
                  match
                    ( hex_value body.[index + 2],
                      hex_value body.[index + 3] )
                  with
                  | Some high, Some low ->
                      Buffer.add_char buf (Char.chr ((high lsl 4) lor low));
                      loop (index + 4)
                  | _ ->
                      located "constant-pad-escape-nonhex"
                        "non-hex \\x escape" index)
            | ch ->
                located "constant-pad-escape-malformed"
                  (Printf.sprintf "unknown escape \\%c" ch)
                  index)
      | ch ->
          Buffer.add_char buf ch;
          loop (index + 1)
  in
  loop 0

(** The emitted hex string needs two characters per byte. Refuse widths
    that cannot fit the OCaml string representation before allocating.
    This is a representation limit, not a Midnight type-width policy. *)
let max_wire_constant_bytes = Sys.max_string_length / 2

let is_negative_decimal text =
  let len = String.length text in
  len >= 2 && text.[0] = '-'
  && (let rest = String.sub text 1 (len - 1) in
      String.length rest > 0 && String.for_all is_ascii_digit rest)

(* Parse pad(N, quoted) constants, decoding the quoted body with
   [decode_compact_literal_body]. [None] is not pad-shaped (the caller
   reports [constant-unparseable]); [Some (Error ...)] is pad-shaped but
   malformed with a located width or escape error. Width uses checked
   conversion ([int_of_string_opt], never bare [int_of_string]) and is
   bounded by [max_wire_constant_bytes] BEFORE the quoted body is
   decoded or any width-sized allocation happens. *)
let parse_pad text =
  let text = String.trim text in
  let prefix = "pad(" in
  if
    String.length text < String.length prefix + 1
    || String.sub text 0 (String.length prefix) <> prefix
  then None
  else
    let rest =
      String.sub text (String.length prefix)
        (String.length text - String.length prefix)
    in
    match String.index_opt rest ',' with
    | None -> None
    | Some comma -> (
        let width_text = String.trim (String.sub rest 0 comma) in
        let after =
          String.trim
            (String.sub rest (comma + 1) (String.length rest - comma - 1))
        in
        match parse_decimal width_text with
        | None ->
            (* Negative widths are pad-shaped but malformed: checked
               structured refusal, not silent unparseable. Anything
               else non-numeric keeps the existing not-pad-shaped
               contract (caller reports constant-unparseable). *)
            if is_negative_decimal width_text then
              Some (Result.Error ("constant-pad-width-malformed", text))
            else None
        | Some width_digits -> (
            match int_of_string_opt width_digits with
            | None ->
                (* Oversized decimal: all digits but beyond int range.
                   Checked structured refusal, never Failure. *)
                Some (Result.Error ("constant-pad-width-malformed", text))
            | Some width when width > max_wire_constant_bytes ->
                Some
                  (Result.Error ("constant-pad-width-too-large", text))
            | Some width when width < 0 ->
                Some (Result.Error ("constant-pad-width-malformed", text))
            | Some width -> (
                let len = String.length after in
                if len < 3 || after.[0] <> '"' || after.[len - 1] <> ')' then
                  None
                else if after.[len - 2] <> '"' then None
                else
                  let body = String.sub after 1 (len - 3) in
                  Some
                    (match
                       decode_compact_literal_body ~context:text body
                     with
                    | Ok raw -> Ok (width, raw)
                    | Result.Error _ as problem -> problem))))

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter (fun ch -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code ch))) bytes;
  Buffer.contents buf

let pad_bytes_right ~width raw =
  let len = String.length raw in
  if len > width then None
  else Some (raw ^ String.make (width - len) '\x00')

(* Declared Bytes<N> width of a wire type, via checked conversion.
   [None] is not a well-formed Bytes width (caller reports
   constant-type-mismatch); never raises. *)
let bytes_declared_width typ =
  let prefix_len = String.length "Bytes<" in
  let len = String.length typ in
  if len < prefix_len + 2 then None
  else
    let inner =
      String.sub typ prefix_len (len - prefix_len - 1) |> String.trim
    in
    match int_of_string_opt inner with
    | Some width when width >= 0 -> Some width
    | _ -> None

(* Resolve a wire constantValue string against its compact type.
   The pad width must equal the declared Bytes<N> width exactly,
   checked BEFORE any width-sized allocation (the caller has no other
   width validation); content longer than the width is still
   constant-pad-overflow, never silently truncated. *)
let resolve_wire_constant ~typ const_text =
  let trimmed = String.trim const_text in
  match trimmed with
  | "true" | "false" -> (
      match typ with
      | Some "Boolean" -> Ok (VBool (String.equal trimmed "true"))
      | _ -> error ("constant-type-mismatch", trimmed))
  | _ -> (
      match parse_decimal trimmed with
      | Some decimal -> (
          match typ with
          | Some t when String.length t >= 4 && String.sub t 0 4 = "Uint" ->
              Ok (VUint decimal)
          | _ -> error ("constant-type-mismatch", trimmed))
      | None -> (
          match parse_pad trimmed with
          | None -> error ("constant-unparseable", trimmed)
          | Some (Result.Error _ as problem) -> problem
          | Some (Ok (width, raw)) -> (
              match typ with
              | Some t
                when String.length t >= 7
                     && String.sub t 0 6 = "Bytes<"
                     && t.[String.length t - 1] = '>' -> (
                  match bytes_declared_width t with
                  | None -> error ("constant-type-mismatch", trimmed)
                  | Some declared when declared <> width ->
                      error ("constant-pad-width-mismatch", trimmed)
                  | Some _ -> (
                      match pad_bytes_right ~width raw with
                      | Some bytes -> Ok (VBytes (hex_of_bytes bytes))
                      | None -> error ("constant-pad-overflow", trimmed)))
              | _ -> error ("constant-type-mismatch", trimmed))))

(* ---------- descriptors ---------- *)

type descriptor = {
  desc_id : string;
  desc_kind : string;
  desc_bits : int option;
  desc_max : string option;
  desc_length : int option;
  desc_compact : string;
  desc_synthetic : bool;
  (* E1: Map<K,V> descriptors carry their interned key/value
     sub-descriptors (None for scalar kinds). *)
  desc_key : descriptor option;
  desc_value : descriptor option;
  desc_element : descriptor option;
}

let uint_max_decimal bits = Z.(to_string (pred (shift_left one bits)))

let string_has_prefix prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let vector_element_type_of_compact compact =
  let prefix = "Vector<" in
  if string_has_prefix prefix compact
     && String.length compact > String.length prefix
     && compact.[String.length compact - 1] = '>' then
    Some (String.sub compact (String.length prefix)
      (String.length compact - String.length prefix - 1) |> String.trim)
  else None

(* Split at the top-level '<'-'>' depth-0 comma (shape mirror of
   Direct_zkir_emit.top_level_comma, direct_zkir_emit.ml:2413-2424). *)
let top_level_comma text =
  let len = String.length text in
  let rec loop index depth =
    if index >= len then None
    else
      match text.[index] with
      | '<' -> loop (index + 1) (depth + 1)
      | '>' -> loop (index + 1) (max 0 (depth - 1))
      | ',' when depth = 0 -> Some index
      | _ -> loop (index + 1) depth
  in
  loop 0 0

(* Map<K,V> wire-type splitting, mirroring
   Direct_zkir_emit.map_type_parts (direct_zkir_emit.ml:2426-2442): the
   top-level comma keeps nested Map values intact for recursion. *)
let map_type_parts compact =
  if
    string_has_prefix "Map<" compact
    && String.length compact >= String.length "Map<" + 1
    && compact.[String.length compact - 1] = '>'
  then
    let prefix_len = String.length "Map<" in
    let inner =
      String.sub compact prefix_len (String.length compact - prefix_len - 1)
    in
    match top_level_comma inner with
    | None -> None
    | Some comma ->
        let key_type = String.sub inner 0 comma |> String.trim in
        let value_type =
          String.sub inner (comma + 1) (String.length inner - comma - 1)
          |> String.trim
        in
        if key_type = "" || value_type = "" then None
        else Some (key_type, value_type)
  else None

let parse_compact_type compact =
  let compact = String.trim compact in
  if compact = "Boolean" then
    Some ("boolean", None, None, None)
  else if compact = "Field" then Some ("field", None, None, None)
  else if map_type_parts compact <> None then
    (* E1: Map<K,V> ledger type. The parse shape is just the kind; the
       key/value sub-descriptors are interned by [intern_descriptor]
       through the same table (see its recursive map arm). *)
    Some ("map", None, None, None)
  else if vector_element_type_of_compact compact <> None then
    Some ("vector", None, None, None)
  else
    let parse_param prefix =
      let plen = String.length prefix in
      let clen = String.length compact in
      if
        clen > plen + 2
        && String.sub compact 0 plen = prefix
        && compact.[plen] = '<'
        && compact.[clen - 1] = '>'
      then
        let inner = String.sub compact (plen + 1) (clen - plen - 2) in
        parse_decimal inner
      else None
    in
    (match parse_param "Uint" with
    | Some bits_text -> (
        let bits = int_of_string bits_text in
        if bits > 0 && bits mod 8 = 0 then
          Some ("uint", Some bits, Some (uint_max_decimal bits), None)
        else None)
    | None -> (
        match parse_param "Bytes" with
        | Some len_text -> Some ("bytes", None, None, Some (int_of_string len_text))
        | None -> None))

let descriptor_json desc =
  let fields =
    [
      ("id", `String desc.desc_id);
      ("kind", `String desc.desc_kind);
      ("compactType", `String desc.desc_compact);
    ]
  in
  let fields =
    match desc.desc_bits with
    | Some bits -> ("bits", `Int bits) :: fields
    | None -> fields
  in
  let fields =
    match desc.desc_max with
    | Some max -> ("max", `String max) :: fields
    | None -> fields
  in
  let fields =
    match desc.desc_length with
    | Some len -> ("length", `Int len) :: fields
    | None -> fields
  in
  (* E1 item 2: map descriptors mirror compactc's contract-info ledger
     entry storage:"Map" + key/value objects (info-diff.md :43-54) as
     key/value sub-descriptor refs. *)
  let fields =
    match desc.desc_key with
    | Some key ->
        ( "key",
          `Assoc
            [
              ("descriptor", `String key.desc_id);
              ("compactType", `String key.desc_compact);
            ] )
        :: fields
    | None -> fields
  in
  let fields =
    match desc.desc_value with
    | Some value ->
        ( "value",
          `Assoc
            [
              ("descriptor", `String value.desc_id);
              ("compactType", `String value.desc_compact);
            ] )
        :: fields
    | None -> fields
  in
  let fields =
    match desc.desc_element with
    | Some element ->
        ("element", `Assoc [
          ("descriptor", `String element.desc_id);
          ("compactType", `String element.desc_compact);
        ]) :: fields
    | None -> fields
  in
  let fields =
    if desc.desc_synthetic then
      ("synthetic", `Bool true)
      :: ("note", `String "cell-index encoding (compactc _descriptor_9)")
      :: fields
    else fields
  in
  `Assoc (List.rev fields)

type desc_table = {
  mutable next_id : int;
  mutable entries : descriptor list;
  by_compact : (string, descriptor) Hashtbl.t;
}

let make_desc_table () =
  { next_id = 0; entries = []; by_compact = Hashtbl.create 16 }

let rec intern_descriptor ?occurs_count table compact =
  match Hashtbl.find_opt table.by_compact compact with
  | Some desc ->
      (match desc.desc_kind, occurs_count with
      | "vector", Some count when desc.desc_length <> Some count ->
          error ("exec-ir-vector-length-conflict", compact)
      | _ -> Ok desc)
  | None -> (
      match parse_compact_type compact with
      | None -> error ("unknown-compact-type", compact)
      | Some (kind, bits, max, length) -> (
          match kind with
          | "map" -> (
              (* E1 item 1: recursive Map<K,V> arm — key/value
                 sub-descriptors interned through the same table, then the
                 map descriptor itself (kind "map", key/value refs). *)
              match map_type_parts compact with
              | Some (key_compact, value_compact) -> (
                  match intern_descriptor table key_compact with
                  | Result.Error _ as problem -> problem
                  | Ok key_desc -> (
                      match intern_descriptor table value_compact with
                      | Result.Error _ as problem -> problem
                      | Ok value_desc ->
                          let id = Printf.sprintf "d%d" table.next_id in
                          table.next_id <- table.next_id + 1;
                          let desc =
                            {
                              desc_id = id;
                              desc_kind = kind;
                              desc_bits = bits;
                              desc_max = max;
                              desc_length = length;
                              desc_compact = compact;
                              desc_synthetic = false;
                              desc_key = Some key_desc;
                              desc_value = Some value_desc;
                              desc_element = None;
                            }
                          in
                          Hashtbl.add table.by_compact compact desc;
                          table.entries <- table.entries @ [ desc ];
                          Ok desc))
              (* Unreachable: parse_compact_type only yields kind "map"
                 when map_type_parts splits. Kept for totality. *)
              | None -> error ("unknown-compact-type", compact))
          | "vector" -> (
              match occurs_count, vector_element_type_of_compact compact with
              | Some count, Some element_compact when count = 2 ->
                  (match intern_descriptor table element_compact with
                  | Result.Error _ as problem -> problem
                  | Ok element_desc ->
                      let id = Printf.sprintf "d%d" table.next_id in
                      table.next_id <- table.next_id + 1;
                      let desc =
                        { desc_id = id; desc_kind = kind; desc_bits = None;
                          desc_max = None; desc_length = Some count;
                          desc_compact = compact; desc_synthetic = false;
                          desc_key = None; desc_value = None;
                          desc_element = Some element_desc }
                      in
                      Hashtbl.add table.by_compact compact desc;
                      table.entries <- table.entries @ [desc];
                      Ok desc)
              | Some _, Some _ -> error ("exec-ir-vector-length-unsupported", compact)
              | _ -> error ("exec-ir-vector-length-missing", compact))
          | _ ->
              let id = Printf.sprintf "d%d" table.next_id in
              table.next_id <- table.next_id + 1;
              let desc =
                {
                  desc_id = id;
                  desc_kind = kind;
                  desc_bits = bits;
                  desc_max = max;
                  desc_length = length;
                  desc_compact = compact;
                  desc_synthetic = false;
                  desc_key = None;
                  desc_value = None;
                  desc_element = None;
                }
              in
              Hashtbl.add table.by_compact compact desc;
              table.entries <- table.entries @ [ desc ];
              Ok desc))

let cell_index_descriptor table =
  match Hashtbl.find_opt table.by_compact "Uint<8>" with
  | Some desc -> desc
  | None ->
      let id = "dcell" in
      let desc =
        {
          desc_id = id;
          desc_kind = "uint";
          desc_bits = Some 8;
          desc_max = Some "255";
          desc_length = None;
          desc_compact = "Uint<8>";
          desc_synthetic = true;
          desc_key = None;
          desc_value = None;
          desc_element = None;
        }
      in
      Hashtbl.add table.by_compact "Uint<8>" desc;
      table.entries <- table.entries @ [ desc ];
      desc

(* ---------- ledger cells ---------- *)

type cell = {
  cell_index : int;
  cell_name : string;
  cell_compact : string;
  cell_desc : descriptor;
  cell_initial : value;
}

let zero_value_for_type compact =
  match parse_compact_type compact with
  | Some ("uint", _, _, _) -> Some (VUint "0")
  | Some ("bytes", _, _, Some len) -> Some (VBytes (String.make (len * 2) '0'))
  | Some ("boolean", _, _, _) -> Some (VBool false)
  | Some ("field", _, _, _) -> Some (VUint "0")
  | _ -> None

let bytes_of_literal ~width text =
  match pad_bytes_right ~width text with
  | Some bytes -> Ok (VBytes (hex_of_bytes bytes))
  | None -> error ("initial-bytes-overflow", text)

(* Resolve a structured declaration initial operand against its cell type. *)
let resolve_initial ~compact_type operand_opt =
  match operand_opt with
  | None -> (
      (* E1 item 3: a map field's initial is the empty-map constructor op
         (op-tables.md "Map field": push key; push newMap; ins), not a
         scalar zero — the cell carries the map-initial marker, consumed
         by the JS constructor's init pass (midnight_js_package.ml). *)
      if Option.is_some (map_type_parts compact_type) then Ok VMapInitial
      else
        match zero_value_for_type compact_type with
        | Some value -> Ok value
        | None -> error ("initial-zero-for-unknown-type", compact_type))
  | Some operand -> (
      let open Cabol_common.Ast in
      match operand with
      | OpInteger n when n >= 0 -> (
          match parse_compact_type compact_type with
          | Some ("uint", _, _, _) -> Ok (VUint (string_of_int n))
          | _ -> error ("initial-int-for-non-uint", compact_type))
      | OpLiteral lit -> (
          match parse_compact_type compact_type with
          | Some ("bytes", _, _, Some width) -> bytes_of_literal ~width lit
          | _ -> error ("initial-literal-for-non-bytes", compact_type))
      | OpBool boolean -> (
          match parse_compact_type compact_type with
          | Some ("boolean", _, _, _) -> Ok (VBool boolean)
          | _ -> error ("initial-bool-for-non-boolean", compact_type))
      | OpIdentifier id
        when id = "LOW-VALUE" || id = "LOW-VALUES" -> (
          match zero_value_for_type compact_type with
          | Some value -> Ok value
          | None -> error ("initial-zero-for-unknown-type", compact_type))
      | _ -> error ("initial-operand-not-lowerable", compact_type))

let cell_json cell =
  `Assoc
    [
      ("index", `Int cell.cell_index);
      ("name", `String cell.cell_name);
      ("compactName", `String cell.cell_compact);
      ("descriptor", `String cell.cell_desc.desc_id);
      ("initial", value_json cell.cell_initial);
    ]

(* ---------- per-circuit emission ---------- *)

type circuit_ctx = {
  wires : (string, wire) Hashtbl.t;
  expr_by_id : (string, expr_row) Hashtbl.t;
  expr_by_instr : (string, expr_row) Hashtbl.t;
  eval_index : (string, int) Hashtbl.t;
  emitted_exprs : (string, unit) Hashtbl.t;
  emitted_at : (string, int) Hashtbl.t;
  assign_points : (string, int list) Hashtbl.t;
  mutable cur_op : int;
  cells_by_name : (string, cell) Hashtbl.t;
  descs : desc_table;
  circuit_name : string;
}

let single_wire wires what =
  match wires with
  | [ wire ] -> Ok wire
  | _ -> error ("exec-ir-expected-single-wire", what)

let wire_role ctx wire_id =
  match Hashtbl.find_opt ctx.wires wire_id with
  | Some wire -> wire.role
  | None -> None

let wire_type ctx wire_id =
  match Hashtbl.find_opt ctx.wires wire_id with
  | Some wire -> wire.typ
  | None -> None

(* The ZKIR draft gives repeated ledger references occurrence names such as
   [balances@v2]. Resolve only that generated suffix form, and only for a
   ledger wire whose canonical base is an enrolled cell. *)
let cell_for_ledger_wire ctx (wire : wire) =
  match wire.role, wire.storage, wire.name with
  | Some "ledger", Some "ledger", Some name ->
      (match Hashtbl.find_opt ctx.cells_by_name name with
      | Some cell -> Some cell
      | None ->
          (match String.rindex_opt name '@' with
          | Some index when index + 2 < String.length name
                            && name.[index + 1] = 'v' ->
              let base = String.sub name 0 index in
              let version = String.sub name (index + 2) (String.length name - index - 2) in
              if version <> "" && String.for_all (function '0'..'9' -> true | _ -> false) version
              then Hashtbl.find_opt ctx.cells_by_name base else None
          | _ -> None))
  | _ -> None

let descriptor_for_type ctx typ what =
  match typ with
  | None -> error ("exec-ir-missing-type", what)
  | Some compact -> (
      match intern_descriptor ctx.descs compact with
      | Ok desc -> Ok desc
      | Result.Error (code, detail) -> error (code, detail))

let subst_wire subst wire =
  Option.value (Hashtbl.find_opt subst wire) ~default:wire

(* Resolve the ledger map cell behind a map-lookup's map wire (E1 item 5). *)
let map_cell_for_wire ctx wire_id =
  match Hashtbl.find_opt ctx.wires wire_id with
  | None -> error ("exec-ir-map-read-no-cell", wire_id)
  | Some wire ->
      (match cell_for_ledger_wire ctx wire with
      | Some cell when Option.is_some cell.cell_desc.desc_key -> Ok cell
      | Some _ -> error ("exec-ir-map-read-not-map", Option.value wire.name ~default:wire_id)
      | None -> error ("exec-ir-ledger-wire-no-cell", Option.value wire.name ~default:wire_id))

(* M2a (found rendering the first map-read fixture): the draft's
   mapInputWireId is the map OPERAND's expression wire — the child
   expression's wire (direct_zkir_draft.ml:517-523,559: mapInputWireId =
   first_child_wire of child_expression_input_wires), not the ledger wire —
   so the cell cannot be resolved from it by name (the operand wire is
   nameless). The operand is a reference row whose input wire IS the ledger
   map wire (same shape the scalar read arm consumes via
   row.input_wires); resolve the cell there. *)
let map_cell_for_lookup ctx row =
  match row.children with
  | map_child :: _ -> (
      match Hashtbl.find_opt ctx.expr_by_id map_child with
      | Some child when child.kind = Some "reference" -> (
          match child.input_wires with
          | [ source ] -> map_cell_for_wire ctx source
          | _ -> error ("exec-ir-bad-map-lookup", row.instr_id))
      | _ -> error ("exec-ir-bad-map-lookup", row.instr_id))
  | [] -> error ("exec-ir-bad-map-lookup", row.instr_id)

(* Emit one expression row as an eval (or query-read) step.
   Dynamically resolved child wires (conditional arms) are rewritten
   through [stale_subst] only: staleness dups propagate, ledger dups keep
   their prior behavior exactly. *)
let emit_eval_row ctx ~stale_subst row =
  let into_result = single_wire row.output_wires row.instr_id in
  match into_result with
  | Result.Error problem -> Result.Error problem
  | Ok into -> (
      match row.kind with
      | Some "reference" -> (
          match single_wire row.input_wires row.instr_id with
          | Result.Error problem -> Result.Error problem
          | Ok source -> (
              match wire_role ctx source with
              | Some "ledger" -> (
                  match Hashtbl.find_opt ctx.wires source with
                  | None -> error ("exec-ir-ledger-wire-nameless", source)
                  | Some wire -> (
                    match cell_for_ledger_wire ctx wire with
                      | None -> error ("exec-ir-ledger-wire-no-cell", Option.value wire.name ~default:source)
                      | Some cell when Option.is_some cell.cell_desc.desc_key ->
                          (* E1: a map cell has no scalar read op — the
                             field Idx is folded into the consuming
                             query-map-read/query-map-insert step
                             (ANALYSIS 2.1 C1 read). Bind the wire without
                             a transcript query so the map cell's only
                             touch is that step.
                             F2 (M1 review) — executor-side meaning of this
                             bind: the JS runner stores a NON-READABLE
                             ledger-map cell reference in the env under
                             [into] (SCHEMA §3.1 binds each wire exactly
                             once); envGet rejects the reference wherever a
                             value is required, so consuming a ledger-map
                             wire anywhere but as the map operand of a
                             query-map-read (its cell is carried by the
                             step itself) fails closed instead of reading
                             stale or leaking a transcript touch. *)
                          Ok
                            (`Assoc
                              [
                                ("step", `String "eval");
                                ("into", `String into);
                                ( "expr",
                                  `Assoc
                                    [
                                      ("kind", `String "reference");
                                      ("wire", `String source);
                                    ] );
                              ])
                      | Some cell ->
                          Ok
                            (`Assoc
                              [
                                ("step", `String "query-read");
                                ("cell", `Int cell.cell_index);
                                ("descriptor", `String cell.cell_desc.desc_id);
                                ("into", `String into);
                              ])))
              | _ ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "eval");
                        ("into", `String into);
                        ( "expr",
                          `Assoc
                            [
                              ("kind", `String "reference");
                              ("wire", `String source);
                            ] );
                      ])))
      | Some "uint-literal" -> (
          match row.literal with
          | Some (`Int n) when n >= 0 ->
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ( "expr",
                      `Assoc
                        [
                          ("kind", `String "uint-literal");
                          ("value", `String (string_of_int n));
                        ] );
                  ])
          | Some (`String text) -> (
              match parse_decimal text with
              | Some decimal ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "eval");
                        ("into", `String into);
                        ( "expr",
                          `Assoc
                            [
                              ("kind", `String "uint-literal");
                              ("value", `String decimal);
                            ] );
                      ])
              | None -> error ("exec-ir-bad-uint-literal", text))
          | _ -> error ("exec-ir-bad-uint-literal", row.instr_id))
      | Some "boolean-literal" -> (
          match row.literal with
          | Some (`Bool boolean) ->
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ( "expr",
                      `Assoc
                        [
                          ("kind", `String "boolean-literal");
                          ("value", `Bool boolean);
                        ] );
                  ])
          | _ -> error ("exec-ir-bad-boolean-literal", row.instr_id))
      | Some "bytes-literal" -> (
          match (row.literal, row.expr_type) with
          | Some (`String text), Some typ -> (
              match parse_compact_type typ with
              | Some ("bytes", _, _, Some width)
                when String.length text = width ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "eval");
                        ("into", `String into);
                        ( "expr",
                          `Assoc
                            [
                              ("kind", `String "bytes-literal");
                              ("hex", `String (hex_of_bytes text));
                            ] );
                      ])
              | _ -> error ("exec-ir-bytes-literal-width", row.instr_id))
          | _ -> error ("exec-ir-bad-bytes-literal", row.instr_id))
      | Some "pad-bytes-literal" -> (
          match (row.children, row.input_wires, row.literal_width) with
          | [ width_expr; _value_expr ], [ _width_wire; value_wire ], Some width
            -> (
              (* Verify the width child is the matching uint literal. *)
              match Hashtbl.find_opt ctx.expr_by_id width_expr with
              | Some width_row
                when width_row.kind = Some "uint-literal"
                     && width_row.literal = Some (`Int width) ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "eval");
                        ("into", `String into);
                        ( "expr",
                          `Assoc
                            [
                              ("kind", `String "pad-bytes");
                              ("width", `Int width);
                              ( "value",
                                `Assoc [ ("wire", `String value_wire) ] );
                            ] );
                      ])
              | _ -> error ("exec-ir-pad-width-mismatch", row.instr_id))
          | _ -> error ("exec-ir-bad-pad-bytes", row.instr_id))
      | Some "bytes-concat" ->
          let parts =
            List.map (fun wire -> `Assoc [ ("wire", `String wire) ]) row.input_wires
          in
          if parts = [] then error ("exec-ir-empty-concat", row.instr_id)
          else
            Ok
              (`Assoc
                [
                  ("step", `String "eval");
                  ("into", `String into);
                  ( "expr",
                    `Assoc
                      [ ("kind", `String "bytes-concat"); ("parts", `List parts) ]
                  );
                ])
      | Some "slice" -> (
          match
            ( single_wire row.input_wires row.instr_id,
              row.slice_offset,
              row.slice_width )
          with
          | Ok source, Some offset, Some width when offset >= 0 && width > 0 ->
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ( "expr",
                      `Assoc
                        [
                          ("kind", `String "slice");
                          ("source", `Assoc [ ("wire", `String source) ]);
                          ("offset", `Int offset);
                          ("width", `Int width);
                        ] );
                  ])
          | _ -> error ("exec-ir-bad-slice", row.instr_id))
      | Some "binary-op" -> (
          match (row.input_wires, row.operator) with
          | [ left; right ], Some operator ->
              let fields =
                [
                  ("kind", `String "binary-op");
                  ("operator", `String operator);
                  ("left", `Assoc [ ("wire", `String left) ]);
                  ("right", `Assoc [ ("wire", `String right) ]);
                ]
              in
              let fields =
                match row.operator_kind with
                | Some kind -> ("operatorKind", `String kind) :: fields
                | None -> fields
              in
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ("expr", `Assoc fields);
                  ])
          | _ -> error ("exec-ir-bad-binary-op", row.instr_id))
      | Some "unary-op" -> (
          match (row.input_wires, row.operator) with
          | [ operand ], Some operator ->
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ( "expr",
                      `Assoc
                        [
                          ("kind", `String "unary-op");
                          ("operator", `String operator);
                          ("operand", `Assoc [ ("wire", `String operand) ]);
                        ] );
                  ])
          | _ -> error ("exec-ir-bad-unary-op", row.instr_id))
      | Some "conditional" -> (
          let wire_of_child expr_id =
            match Hashtbl.find_opt ctx.expr_by_id expr_id with
            | Some child -> (
                match single_wire child.output_wires expr_id with
                | Ok wire -> Ok (subst_wire stale_subst wire)
                | Result.Error _ as error -> error)
            | None -> error ("exec-ir-unknown-expr", expr_id)
          in
          match (row.cond_id, row.then_id, row.else_id) with
          | Some cond_id, Some then_id, Some else_id -> (
              match
                ( wire_of_child cond_id,
                  wire_of_child then_id,
                  wire_of_child else_id )
              with
              | Ok cond_wire, Ok then_wire, Ok else_wire ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "eval");
                        ("into", `String into);
                        ( "expr",
                          `Assoc
                            [
                              ("kind", `String "conditional");
                              ( "condition",
                                `Assoc [ ("wire", `String cond_wire) ] );
                              ("then", `Assoc [ ("wire", `String then_wire) ]);
                              ("else", `Assoc [ ("wire", `String else_wire) ]);
                            ] );
                      ])
              | _ -> error ("exec-ir-conditional-arm-wire", row.instr_id))
          | _ -> error ("exec-ir-bad-conditional", row.instr_id))
      | Some "persistent-hash" ->
          let inputs_result =
            List.fold_left
              (fun acc wire_id ->
                match acc with
                | Result.Error _ as error -> error
                | Ok inputs -> (
                    match descriptor_for_type ctx (wire_type ctx wire_id) wire_id with
                    | Result.Error problem -> Result.Error problem
                    | Ok desc ->
                        Ok
                          (inputs
                          @ [
                                `Assoc
                                  [
                                    ("wire", `String wire_id);
                                    ("descriptor", `String desc.desc_id);
                                  ];
                              ])))
              (Ok []) row.input_wires
          in
          (match inputs_result with
          | Result.Error problem -> Result.Error problem
          | Ok inputs when inputs <> [] ->
              Ok
                (`Assoc
                  [
                    ("step", `String "eval");
                    ("into", `String into);
                    ( "expr",
                      `Assoc
                        [
                          ("kind", `String "persistent-hash");
                          ("inputs", `List inputs);
                        ] );
                  ])
          | Ok _ -> error ("exec-ir-empty-hash-inputs", row.instr_id))
      | Some "map-lookup" -> (
          (* E1 item 5 (ANALYSIS 2.1 C1 read): dup; idx{path:[field]};
             idx{path:[key]}; popeq — one query-map-read step carrying the
             map cell and the key wire; the key rides the Idx path as the
             disclosed gather-time value (M2 builds the op program).
             F1 (M1 review): the key MUST be the closure-prewritten input
             wire — inputWireIds is [mapWire; keyWire] and emit_eval_closure
             rewrites input_wires through the full closure subst (ledger dups
             included), the same pre-rewritten convention every other
             consuming arm reads; the raw payload key_wire with stale_subst
             alone would miss a ledger-dup fresh wire recorded only in subst
             and diverge from compactc's per-use-site re-query semantics. *)
          match (row.map_wire, row.input_wires) with
          | Some _map_wire, [ _map_input; key_wire ] -> (
              match map_cell_for_lookup ctx row with
              | Result.Error problem -> Result.Error problem
              | Ok cell ->
                  Ok
                    (`Assoc
                      [
                        ("step", `String "query-map-read");
                        ("cell", `Int cell.cell_index);
                        ("descriptor", `String cell.cell_desc.desc_id);
                        ("keyWire", `String key_wire);
                        ("into", `String into);
                              ]))
          | _ -> error ("exec-ir-bad-map-lookup", row.instr_id))
      | Some "index-access" -> (
          match row.input_wires, row.expr_type with
          | [ receiver_wire; index_wire ], Some result_type ->
              (match wire_type ctx receiver_wire, wire_type ctx index_wire with
              | Some receiver_type, Some "Uint<64>" ->
                  (match Hashtbl.find_opt ctx.descs.by_compact receiver_type with
                  | Some { desc_kind = "vector"; desc_length = Some 2;
                      desc_element = Some element; _ }
                    when element.desc_compact = result_type ->
                      Ok (`Assoc [
                        ("step", `String "eval");
                        ("into", `String into);
                        ("expr", `Assoc [
                          ("kind", `String "index-access");
                          ("receiver", `Assoc [("wire", `String receiver_wire)]);
                          ("index", `Assoc [("wire", `String index_wire)]);
                          ("length", `Int 2);
                        ]);
                      ])
                  | _ -> error ("exec-ir-vector-index-shape", row.instr_id))
              | _ -> error ("exec-ir-vector-index-types", row.instr_id))
          | _ -> error ("exec-ir-bad-vector-index", row.instr_id))
      | Some other -> error ("exec-ir-unknown-expr-kind", other)
      | None -> error ("exec-ir-expr-kind-missing", row.instr_id))

(* Transitive expression closure (roots + children), in wire eval order. *)
let eval_closure ctx roots =
  let seen = Hashtbl.create 16 in
  let rec visit expr_id =
    if Hashtbl.mem seen expr_id then ()
    else
      match Hashtbl.find_opt ctx.expr_by_id expr_id with
      | None -> Hashtbl.add seen expr_id ()
      | Some row ->
          Hashtbl.add seen expr_id ();
          List.iter visit row.children
  in
  List.iter visit roots;
  Hashtbl.fold
    (fun expr_id () acc ->
      match Hashtbl.find_opt ctx.expr_by_id expr_id with
      | Some row -> row :: acc
      | None -> acc)
    seen []
  |> List.sort (fun left right ->
         let rank row =
           Option.value (Hashtbl.find_opt ctx.eval_index row.instr_id) ~default:max_int
         in
         compare (rank left) (rank right))
  |> List.map (fun row -> row.instr_id)

(* A skipped (already emitted) row must be pure: reusing a ledger read would
   drop a transcript query vs compactc's per-use-site queries. *)
let bounded_public_static_index_is_pure ctx row =
  let child id = Hashtbl.find_opt ctx.expr_by_id id in
  let static_index = function
    | Some (`Int 0 | `String "0" | `Int 1 | `String "1") -> true
    | _ -> false
  in
  match row.kind, row.input_wires, row.children, row.output_wires,
      row.expr_type with
  | Some "index-access", [ receiver_wire; index_wire ],
    [ receiver_expr_id; index_expr_id ], [ output_wire ], Some "Uint<64>" ->
      let receiver_is_public_vector =
        match child receiver_expr_id with
        | Some { kind = Some "reference"; input_wires = [ source_wire ];
            output_wires = [ child_output ]; _ }
          when child_output = receiver_wire ->
            (match Hashtbl.find_opt ctx.wires source_wire with
             | Some source ->
                 source.typ = Some "Vector<Uint<64>>"
                 && source.vector_element_type = Some "Uint<64>"
                 && source.occurs_count = Some 2
                 && source.role = Some "public-input"
                 && source.storage = Some "linkage"
                 && not (Hashtbl.mem ctx.assign_points source_wire)
             | None -> false)
        | _ -> false
      in
      let index_is_static_literal =
        match child index_expr_id with
        | Some { kind = Some "uint-literal"; literal; output_wires = [ child_output ]; _ }
          when child_output = index_wire -> static_index literal
        | _ -> false
      in
      receiver_is_public_vector && index_is_static_literal
      && wire_type ctx output_wire = Some "Uint<64>"
  | _ -> false

let skipped_row_is_pure ctx row =
  match row.kind with
  | Some "reference" -> (
      match row.input_wires with
      | [ source ] -> wire_role ctx source <> Some "ledger"
      | _ -> false)
      | Some
      ( "uint-literal" | "boolean-literal" | "bytes-literal" | "pad-bytes-literal"
      | "bytes-concat" | "slice" | "binary-op" | "unary-op" | "conditional"
      | "persistent-hash" ) ->
      true
  | Some "index-access" -> bounded_public_static_index_is_pure ctx row
  | _ -> false

let is_ledger_ref_row ctx row =
  match row.kind with
  | Some "reference" -> (
      match row.input_wires with
      | [ source ] -> wire_role ctx source = Some "ledger"
      | _ -> false)
  | _ -> false

(* Uses of a ledger row within one closure: root occurrences + parent edges.
   More than one use needs per-encounter duplication the linear body cannot
   place; fail closed (unobserved in golden families). *)
let check_closure_uses ctx roots instr_ids =
  let in_closure = Hashtbl.create 16 in
  List.iter (fun instr_id -> Hashtbl.replace in_closure instr_id ()) instr_ids;
  let uses = Hashtbl.create 16 in
  let bump instr_id =
    let count = Option.value (Hashtbl.find_opt uses instr_id) ~default:0 in
    Hashtbl.replace uses instr_id (count + 1)
  in
  List.iter
    (fun expr_id ->
      match Hashtbl.find_opt ctx.expr_by_id expr_id with
      | Some row when Hashtbl.mem in_closure row.instr_id -> bump row.instr_id
      | _ -> ())
    roots;
  List.iter
    (fun instr_id ->
      match Hashtbl.find_opt ctx.expr_by_instr instr_id with
      | None -> ()
      | Some row ->
          List.iter
            (fun child_expr ->
              match Hashtbl.find_opt ctx.expr_by_id child_expr with
              | Some child when Hashtbl.mem in_closure child.instr_id ->
                  bump child.instr_id
              | _ -> ())
            row.children)
    instr_ids;
  Hashtbl.fold
    (fun instr_id count acc ->
      match acc with
      | Result.Error _ as error -> error
      | Ok () ->
          if count > 1 then
            match Hashtbl.find_opt ctx.expr_by_instr instr_id with
            | Some row when is_ledger_ref_row ctx row ->
                error ("exec-ir-shared-ledger-use", instr_id)
            | _ -> Ok ()
          else Ok ())
    uses (Ok ())

(* Duplicate an already-emitted row into a fresh output wire, rewriting
   downstream references within this closure. [stale] marks reassignment
   staleness dups (R7) so consumers re-emit too; ledger dups keep the
   prior behavior exactly (recorded in [subst] only). *)
let dup_emitted_row ctx ~stale subst subst_stale dup_counter steps result
    instr_id expr_row =
  match single_wire expr_row.output_wires instr_id with
  | Result.Error problem -> result := Result.Error problem
  | Ok orig -> (
      let rec unused count =
        let candidate = Printf.sprintf "%s_dup_%d" orig count in
        if Hashtbl.mem ctx.wires candidate then unused (count+1)
        else count,candidate in
      let count,fresh = unused
        (Option.value (Hashtbl.find_opt dup_counter instr_id) ~default:0 + 1) in
      Hashtbl.replace dup_counter instr_id count;
      Hashtbl.add subst orig fresh;
      if stale then Hashtbl.add subst_stale orig fresh;
      (match Hashtbl.find_opt ctx.wires orig with
      | Some template ->
          Hashtbl.add ctx.wires fresh { template with id = fresh };
          (match template.typ with
          | Some compact -> (
              match intern_descriptor ctx.descs compact with
              | Ok _ -> ()
              | Result.Error _ -> ())
          | None -> ())
      | None -> ());
      let dup_row = { expr_row with output_wires = [ fresh ] } in
      (match emit_eval_row ctx ~stale_subst:subst_stale dup_row with
      | Result.Error problem -> result := Result.Error problem
      | Ok step -> steps := !steps @ [ step ]))

(* A re-encountered row is stale when an assign to any of its direct input
   wires falls in [emission_op, current_op): the value changed since the
   row was emitted. Rows consuming a stale-duplicated wire in this closure
   re-emit as well (freshness propagates to consumers). *)
let row_is_stale ctx subst_stale orig_inputs instr_id =
  if List.exists (Hashtbl.mem subst_stale) orig_inputs then true
  else
    match Hashtbl.find_opt ctx.emitted_at instr_id with
    | None -> false
    | Some emitted ->
        List.exists
          (fun wire ->
            match Hashtbl.find_opt ctx.assign_points wire with
            | None -> false
            | Some points ->
                List.exists
                  (fun point -> emitted <= point && point < ctx.cur_op)
                  points)
          orig_inputs

(* Emit eval steps for not-yet-emitted closure rows. Pure rows emit once
   globally; ledger reads emit fresh per closure encounter (compactc
   re-queries per use site), with substitution for downstream refs.
   Re-encountered rows that are stale across a reassignment re-emit into
   fresh wires (R7); stable sharing still emits once. *)
let emit_eval_closure ctx roots =
  let instr_ids = eval_closure ctx roots in
  let steps = ref [] in
  let result = ref (Ok ()) in
  (match check_closure_uses ctx roots instr_ids with
  | Result.Error _ as error -> result := error
  | Ok () -> ());
  (* Substitution of original output wires to duplication-fresh wires,
     threaded through this closure only. *)
  let subst = Hashtbl.create 8 in
  (* Staleness-driven dups only (ledger dups excluded): consumers of these
     wires re-emit in this closure. *)
  let subst_stale = Hashtbl.create 8 in
  let rewrite wires =
    List.map
      (fun wire -> Option.value (Hashtbl.find_opt subst wire) ~default:wire)
      wires
  in
  let dup_counter = Hashtbl.create 4 in
  List.iter
    (fun instr_id ->
      if !result = Ok () then
        match Hashtbl.find_opt ctx.expr_by_instr instr_id with
        | None -> result := error ("exec-ir-unknown-expr-instr", instr_id)
        | Some row ->
            let orig_inputs = row.input_wires in
            let expr_row = { row with input_wires = rewrite row.input_wires } in
            if Hashtbl.mem ctx.emitted_exprs instr_id then
              if is_ledger_ref_row ctx expr_row then
                (* Re-encountered ledger read: duplicate into a fresh wire. *)
                dup_emitted_row ctx ~stale:false subst subst_stale dup_counter
                  steps result instr_id expr_row
              else if row_is_stale ctx subst_stale orig_inputs instr_id then
                (* Re-encountered across a reassignment: re-emit fresh. *)
                dup_emitted_row ctx ~stale:true subst subst_stale dup_counter
                  steps result instr_id expr_row
              else if skipped_row_is_pure ctx expr_row then ()
              else result := error ("exec-ir-shared-impure-row", instr_id)
            else
              (match emit_eval_row ctx ~stale_subst:subst_stale expr_row with
              | Result.Error problem -> result := Result.Error problem
              | Ok step ->
                  Hashtbl.add ctx.emitted_exprs instr_id ();
                  Hashtbl.add ctx.emitted_at instr_id ctx.cur_op;
                  steps := !steps @ [ step ]))
    instr_ids;
  match !result with
  | Result.Error problem -> Result.Error problem
  | Ok () -> Ok (!steps, subst)

(* Branch scoping for the emitted-expression cache: an expression emitted
   inside one IF branch must not be assumed to dominate the sibling branch
   or post-IF code. Snapshot before the IF, restore between branches, and
   merge afterwards to (pre-IF ∪ (then ∩ else)) so branch-local emissions
   re-emit on the paths where they were never computed.
   Ledger reads are the exception: compactc re-queries per use site, so a
   ledger row emitted in the then branch must stay "emitted" for the else
   branch (which then duplicates it into a fresh wire, as before) and for
   post-IF code. Pure/impure non-ledger rows are branch-scoped. *)
let snapshot_emitted ctx =
  (Hashtbl.copy ctx.emitted_exprs, Hashtbl.copy ctx.emitted_at)

let restore_emitted ctx (exprs, ats) =
  Hashtbl.clear ctx.emitted_exprs;
  Hashtbl.iter (fun k v -> Hashtbl.replace ctx.emitted_exprs k v) exprs;
  Hashtbl.clear ctx.emitted_at;
  Hashtbl.iter (fun k v -> Hashtbl.replace ctx.emitted_at k v) ats

let is_ledger_instr ctx instr_id =
  match Hashtbl.find_opt ctx.expr_by_instr instr_id with
  | Some row -> is_ledger_ref_row ctx row
  | None -> false

let merge_emitted ctx base then_snap else_snap =
  restore_emitted ctx base;
  let (then_exprs, then_ats) = then_snap in
  let (else_exprs, else_ats) = else_snap in
  Hashtbl.iter
    (fun k v ->
      if Hashtbl.mem else_exprs k || is_ledger_instr ctx k then
        Hashtbl.replace ctx.emitted_exprs k v)
    then_exprs;
  Hashtbl.iter
    (fun k v ->
      if Hashtbl.mem else_ats k || is_ledger_instr ctx k then
        Hashtbl.replace ctx.emitted_at k v)
    then_ats;
  (* Ledger rows first emitted in the else branch also remain emitted
     for post-IF encounters (they duplicate per use site). *)
  Hashtbl.iter
    (fun k v ->
      if is_ledger_instr ctx k then Hashtbl.replace ctx.emitted_exprs k v)
    else_exprs;
  Hashtbl.iter
    (fun k v ->
      if is_ledger_instr ctx k then Hashtbl.replace ctx.emitted_at k v)
    else_ats

let restore_between_branches ctx base then_snap =
  restore_emitted ctx base;
  let (then_exprs, then_ats) = then_snap in
  Hashtbl.iter
    (fun k v ->
      if is_ledger_instr ctx k then Hashtbl.replace ctx.emitted_exprs k v)
    then_exprs;
  Hashtbl.iter
    (fun k v ->
      if is_ledger_instr ctx k then Hashtbl.replace ctx.emitted_at k v)
    then_ats

(* ---------- statement lockstep (ir statements × wire op rows) ---------- *)

let expect_row ctx rows what =
  match rows with
  | [] -> error ("exec-ir-rows-exhausted", what)
  | row :: rest ->
      ctx.cur_op <- ctx.cur_op + 1;
      Ok (row, rest)

let expect_kind row expected what =
  if row.op_kind = Some expected then Ok ()
  else
    error
      ( "exec-ir-kind-mismatch",
        Printf.sprintf "%s: expected %s got %s" what expected
          (Option.value row.op_kind ~default:"<missing>") )

let ( let* ) = Result.bind

(* Emit one op row's own step (after its eval closure). Returns step + kind. *)
let emit_op_step ctx row =
  match row.op_kind with
  | Some "assign" -> (
      let* closure, subst =
        emit_eval_closure ctx (Option.to_list row.assign_expr)
      in
      match (row.assign_target, row.assign_value_wire) with
      | Some target, Some raw_value_wire -> (
          let value_wire = subst_wire subst raw_value_wire in
          match row.assign_target_storage with
          | Some "ledger" -> (
              match Hashtbl.find_opt ctx.cells_by_name target with
              | None -> error ("exec-ir-assign-no-cell", target)
              | Some cell ->
                  Ok
                    ( closure
                      @ [
                          `Assoc
                            [
                              ("step", `String "query-write");
                              ("cell", `Int cell.cell_index);
                              ("descriptor", `String cell.cell_desc.desc_id);
                              ("valueWire", `String value_wire);
                            ];
                        ] ))
          | _ -> (
              match row.assign_target_wire with
              | None -> error ("exec-ir-assign-no-target-wire", target)
              | Some target_wire ->
                  Ok
                    (closure
                    @ [
                        `Assoc
                          [
                            ("step", `String "assign");
                            ("target", `String target);
                            ("targetWire", `String target_wire);
                            ("valueWire", `String value_wire);
                            ("disclosure", `Bool row.assign_disclosure);
                          ];
                      ])))
      | _ -> error ("exec-ir-bad-assign", row.op_instr_id))
  | Some "reject" -> (
      match (row.reject_code, row.reject_reason) with
      | Some code, reason ->
          Ok
            [
              `Assoc
                ([
                   ("step", `String "fail");
                   ("code", `String code);
                 ]
                @ Option.to_list
                    (Option.map (fun text -> ("reason", `String text)) reason));
            ]
      | _ -> error ("exec-ir-bad-reject", row.op_instr_id))
  | Some "host-call" -> (
      let* closure, subst = emit_eval_closure ctx row.host_arg_exprs in
      let arg_wires_result =
        List.fold_left
          (fun acc expr_id ->
            match acc with
            | Result.Error _ as error -> error
            | Ok wires -> (
                match Hashtbl.find_opt ctx.expr_by_id expr_id with
                | None -> error ("exec-ir-unknown-arg-expr", expr_id)
                | Some arg_row -> (
                    match single_wire arg_row.output_wires expr_id with
                    | Result.Error problem -> Result.Error problem
                    | Ok wire -> Ok (wires @ [ subst_wire subst wire ]))))
          (Ok []) row.host_arg_exprs
      in
      match
        ( arg_wires_result,
          row.host_target,
          row.host_compact_target,
          row.host_return_wire,
          row.host_return_type )
      with
      | Ok arg_wires, Some target, Some compact_target, Some into, Some ret_type
        -> (
          match descriptor_for_type ctx (Some ret_type) row.op_instr_id with
          | Result.Error problem -> Result.Error problem
          | Ok desc ->
              Ok
                (closure
                @ [
                    `Assoc
                      [
                        ("step", `String "witness");
                        ("target", `String target);
                        ("compactTarget", `String compact_target);
                        ( "args",
                          `List
                            (List.map
                               (fun wire -> `Assoc [ ("wire", `String wire) ])
                               arg_wires) );
                        ("into", `String into);
                        ("returnType", `String ret_type);
                        ("returnDescriptor", `String desc.desc_id);
                      ];
                  ]))
      | _ -> error ("exec-ir-bad-host-call", row.op_instr_id))
  | Some "return" -> (
      let* closure, subst = emit_eval_closure ctx row.expr_roots in
      match (row.return_wire, row.return_type) with
      | Some raw_wire, Some ret_type -> (
          let wire = subst_wire subst raw_wire in
          match descriptor_for_type ctx (Some ret_type) row.op_instr_id with
          | Result.Error problem -> Result.Error problem
          | Ok desc ->
              Ok
                (closure
                @ [
                    `Assoc
                      [
                        ("step", `String "return");
                        ("wire", `String wire);
                        ("returnType", `String ret_type);
                        ("returnDescriptor", `String desc.desc_id);
                      ];
                  ]))
      | _ -> error ("exec-ir-bad-return", row.op_instr_id))
  | Some "return-unit" ->
      Ok [ `Assoc [ ("step", `String "return"); ("wire", `Null) ] ]
  | Some "map-insert" -> (
      (* E1 item 4 (ANALYSIS 2.1 insert row): idx{pushPath}; push key;
         push value; ins{cached:false}; ins{cached:true} — one
         query-map-insert step carrying the map cell, the key/value wires,
         and the draft row's mapWrite metadata (M2 builds the op program
         and the JS constructor replays it). *)
      let* closure, subst = emit_eval_closure ctx row.expr_roots in
      match (row.map_name, row.map_key_wire, row.map_value_wire) with
      | Some map_name, Some raw_key_wire, Some raw_value_wire -> (
          let key_wire = subst_wire subst raw_key_wire in
          let value_wire = subst_wire subst raw_value_wire in
          match Hashtbl.find_opt ctx.cells_by_name map_name with
          | None -> error ("exec-ir-map-insert-no-cell", map_name)
          | Some cell -> (
              match
                ( row.map_write_operation,
                  row.map_write_source_operation,
                  row.map_write_semantics,
                  row.map_read_modify_write )
              with
              | Some operation, Some source_operation, Some semantics,
                Some read_modify_write -> (
                  (* Same field vocabulary as
                     Midnight_ir.map_write_operation_json_fields. *)
                  let map_write =
                    [
                      ("operation", `String operation);
                      ("sourceOperation", `String source_operation);
                      ("operationSemantics", `String semantics);
                      ("readModifyWrite", `Bool read_modify_write);
                    ]
                    @ Option.to_list
                        (Option.map
                           (fun operator ->
                             ("readModifyOperator", `String operator))
                           row.map_read_modify_operator)
                  in
                  Ok
                    (closure
                    @ [
                        `Assoc
                          [
                            ("step", `String "query-map-insert");
                            ("cell", `Int cell.cell_index);
                            ("descriptor", `String cell.cell_desc.desc_id);
                            ("keyWire", `String key_wire);
                            ("valueWire", `String value_wire);
                            ("mapWrite", `Assoc map_write);
                            ("disclosure", `Bool row.map_disclosure);
                          ];
                      ]))
              | _ -> error ("exec-ir-bad-map-insert", row.op_instr_id)))
      | _ -> error ("exec-ir-bad-map-insert", row.op_instr_id))
  | Some other -> error ("exec-ir-unknown-op-kind", other)
  | None -> error ("exec-ir-op-kind-missing", row.op_instr_id)

(* Walk ir statements alongside wire op rows; nesting recovered from ir. *)
let rec emit_stmts ctx ir_return_type stmts rows =
  match stmts with
  | [] -> Ok ([], rows)
  | stmt :: rest -> (
      match stmt with
      | Assign { target; _ } -> (
          let* row, rows = expect_row ctx rows "assign" in
          let* () = expect_kind row "assign" "assign" in
          (match (row.assign_target, target.compact) with
          | Some expected, actual when expected = actual -> Ok ()
          | _ ->
              error
                ( "exec-ir-assign-target-mismatch",
                  Printf.sprintf "ir=%s wire=%s" target.compact
                    (Option.value row.assign_target ~default:"<missing>") ))
          |> fun check ->
          let* () = check in
          let* steps = emit_op_step ctx row in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (steps @ more, rows))
      | If { then_body; else_body; _ } -> (
          let* row, rows = expect_row ctx rows "if" in
          let* () = expect_kind row "if" "if" in
          let* closure, subst = emit_eval_closure ctx row.expr_roots in
          (* The condition value is expressionReadIds' root output wire. *)
          let* cond_wire =
            match row.expr_roots with
            | [ root ] -> (
                match Hashtbl.find_opt ctx.expr_by_id root with
                | Some root_row -> (
                    match single_wire root_row.output_wires root with
                    | Result.Error problem -> Result.Error problem
                    | Ok wire -> Ok (subst_wire subst wire))
                | None -> error ("exec-ir-unknown-expr", root))
            | _ -> error ("exec-ir-branch-roots", row.op_instr_id)
          in
          let emitted_before_if = snapshot_emitted ctx in
          let* then_steps, rows = emit_stmts ctx ir_return_type then_body rows in
          let emitted_after_then = snapshot_emitted ctx in
          restore_between_branches ctx emitted_before_if emitted_after_then;
          let* else_steps, rows = emit_stmts ctx ir_return_type else_body rows in
          let emitted_after_else = snapshot_emitted ctx in
          merge_emitted ctx emitted_before_if emitted_after_then
            emitted_after_else;
          let if_step =
            `Assoc
              [
                ("step", `String "if");
                ("conditionWire", `String cond_wire);
                ("then", `List then_steps);
                ("else", `List else_steps);
              ]
          in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (closure @ [ if_step ] @ more, rows))
      | Reject { code; _ } -> (
          let* row, rows = expect_row ctx rows "reject" in
          let* () = expect_kind row "reject" "reject" in
          (match row.reject_code with
          | Some actual when actual = code -> Ok ()
          | _ ->
              error
                ( "exec-ir-reject-code-mismatch",
                  Printf.sprintf "ir=%s wire=%s" code
                    (Option.value row.reject_code ~default:"<missing>") ))
          |> fun check ->
          let* () = check in
          let* steps = emit_op_step ctx row in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (steps @ more, rows))
      | HostCall { compact_target; _ } -> (
          let* row, rows = expect_row ctx rows "host-call" in
          let* () = expect_kind row "host-call" "host-call" in
          (match row.host_compact_target with
          | Some actual when actual = compact_target -> Ok ()
          | _ ->
              error
                ( "exec-ir-host-target-mismatch",
                  Printf.sprintf "ir=%s wire=%s" compact_target
                    (Option.value row.host_compact_target ~default:"<missing>") ))
          |> fun check ->
          let* () = check in
          let* steps = emit_op_step ctx row in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (steps @ more, rows))
      | Return { value_type; _ } -> (
          let* row, rows = expect_row ctx rows "return" in
          (match row.op_kind with
          | Some "return" -> (
              (match row.return_type with
              | Some actual when actual = value_type -> Ok ()
              | _ ->
                  error
                    ( "exec-ir-return-type-mismatch",
                      Printf.sprintf "ir=%s wire=%s" value_type
                        (Option.value row.return_type ~default:"<missing>") ))
              |> fun check ->
              let* () = check in
              let* steps = emit_op_step ctx row in
              let* more, rows = emit_stmts ctx ir_return_type rest rows in
              Ok (steps @ more, rows))
          | Some "return-unit" when ir_return_type = "[]" ->
              let* steps = emit_op_step ctx row in
              let* more, rows = emit_stmts ctx ir_return_type rest rows in
              Ok (steps @ more, rows)
          | _ -> error ("exec-ir-return-kind", row.op_instr_id)))
      | ExitCircuit _ -> (
          let* row, rows = expect_row ctx rows "exit-circuit" in
          let* () = expect_kind row "return-unit" "exit-circuit" in
          let* steps = emit_op_step ctx row in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (steps @ more, rows))
      | Display _ -> error ("exec-ir-display-unmapped", ctx.circuit_name)
      | MapInsert { map_name; _ } -> (
          (* E1 item 4: map-insert rows now consume (LANES wire-row table);
             the lockstep target check mirrors the assign arm. *)
          let* row, rows = expect_row ctx rows "map-insert" in
          let* () = expect_kind row "map-insert" "map-insert" in
          (match row.map_name with
          | Some actual when actual = map_name -> Ok ()
          | _ ->
              error
                ( "exec-ir-map-insert-target-mismatch",
                  Printf.sprintf "ir=%s wire=%s" map_name
                    (Option.value row.map_name ~default:"<missing>") ))
          |> fun check ->
          let* () = check in
          let* steps = emit_op_step ctx row in
          let* more, rows = emit_stmts ctx ir_return_type rest rows in
          Ok (steps @ more, rows)))

(* ---------- transcript order ---------- *)

let transcript_entries public_inputs steps =
  let seq = ref 0 in
  let entries = ref [] in
  let push entry =
    entries :=
      !entries @ [ `Assoc ([ ("seq", `Int !seq) ] @ entry) ];
    incr seq
  in
  List.iter
    (fun (wire, desc_id) ->
      push
        [
          ("kind", `String "input");
          ("wire", `String wire);
          ("descriptor", `String desc_id);
        ])
    public_inputs;
  let rec walk path step =
    let kind = assoc_string "step" step in
    (match kind with
    | Some "query-read" ->
        push
          [
            ("kind", `String "query-read");
            ("cell", field_or_null "cell" step);
            ("stepIndex", `String path);
          ]
    | Some "query-write" ->
        push
          [
            ("kind", `String "query-write");
            ("cell", field_or_null "cell" step);
            ("stepIndex", `String path);
          ]
    | Some "query-map-read" ->
        push
          [
            ("kind", `String "query-map-read");
            ("cell", field_or_null "cell" step);
            ("stepIndex", `String path);
          ]
    | Some "query-map-insert" ->
        push
          [
            ("kind", `String "query-map-insert");
            ("cell", field_or_null "cell" step);
            ("stepIndex", `String path);
          ]
    | Some "witness" ->
        push
          [
            ("kind", `String "witness");
            ("compactTarget", field_or_null "compactTarget" step);
            ("stepIndex", `String path);
          ]
    | Some "return" ->
        push [ ("kind", `String "return"); ("stepIndex", `String path) ]
    | Some "if" ->
        List.iteri
          (fun index arm -> walk (Printf.sprintf "%s.then[%d]" path index) arm)
          (assoc_list "then" step);
        List.iteri
          (fun index arm -> walk (Printf.sprintf "%s.else[%d]" path index) arm)
          (assoc_list "else" step)
    | _ -> ());
  in
  List.iteri (fun index step -> walk (Printf.sprintf "body[%d]" index) step) steps;
  !entries

(* ---------- circuit assembly ---------- *)

let wire_json ctx wire =
  let constant_json =
    match wire.constant with
    | None -> `Null
    | Some text -> (
        match (wire.typ, resolve_wire_constant ~typ:wire.typ text) with
        | _, Ok value -> value_json value
        | _, Result.Error _ -> `Null)
  in
  let desc_id =
    match wire.typ with
    | None -> None
    | Some compact -> (
        match Hashtbl.find_opt ctx.descs.by_compact compact with
        | Some desc -> Some desc.desc_id
        | None -> None)
  in
  `Assoc
    ([
       ("id", `String wire.id);
       ("type", Option.value (Option.map (fun typ -> `String typ) wire.typ) ~default:`Null);
       ("role", Option.value (Option.map (fun role -> `String role) wire.role) ~default:`Null);
       ( "storage",
         Option.value
           (Option.map (fun storage -> `String storage) wire.storage)
           ~default:`Null );
       ("constant", constant_json);
     ]
    @ Option.to_list (Option.map (fun name -> ("name", `String name)) wire.name)
    @ Option.to_list
        (Option.map (fun id -> ("descriptor", `String id)) desc_id))

(** Reference-copy elimination over the emitted steps of one circuit.
    A plain [eval reference] step (source wire not in ledger role —
    the ledger [query-read] and map-cell binds keep their steps)
    only copies its source wire into a fresh wire; every later use
    of the copy wire can read the source wire directly. Drop such
    steps and their wire entries and rewrite remaining wire
    references through the (transitive) copy map. Wire ids keep
    their original names, so surviving references stay stable.
    Stale-duplicate wires ([_dup_], minted when a re-encountered
    row must snapshot a value across reassignment) are exempt:
    eliminating the snapshot copy would re-read the source at use
    time instead of the value current at duplication time. *)
let optimize_copy_steps ctx steps wires_json =
  let role_of wire_id =
    match Hashtbl.find_opt ctx.wires wire_id with
    | Some wire -> wire.role
    | None -> None
  in
  let is_dup_wire id =
    let n = String.length id and m = String.length "_dup_" in
    let rec go i =
      i + m <= n && (String.sub id i m = "_dup_" || go (i + 1))
    in
    go 0
  in
  let copy_map = Hashtbl.create 16 in
  (* A source wire bound by more than one step may have been rebound
     between the copy and a later use; rewriting that use to the
     source would read the later binding. Count producers first. *)
  let producer_counts = Hashtbl.create 16 in
  let rec count_producers steps =
    List.iter
      (fun step ->
        match step with
        | `Assoc fields ->
            List.iter
              (fun (k, v) ->
                match (k, v) with
                | "then", `List nested -> count_producers nested
                | "else", `List nested -> count_producers nested
                | _ -> ())
              fields;
            (match assoc_string "into" step with
            | Some into ->
                let prev =
                  Option.value (Hashtbl.find_opt producer_counts into)
                    ~default:0
                in
                Hashtbl.replace producer_counts into (prev + 1)
            | None -> ())
        | _ -> ())
      steps
  in
  count_producers steps;
  let single_producer wire =
    Option.value (Hashtbl.find_opt producer_counts wire) ~default:0 <= 1
  in
  (* Wires read by a stale-duplicate step are the snapshot's base:
     eliminating the copy that defines such a wire would drop its
     declaration from under the dup. Collect those sources first. *)
  let dup_sources = Hashtbl.create 8 in
  let dup_bases = Hashtbl.create 8 in
  let rec collect_dup_sources steps =
    List.iter
      (fun step ->
        match step with
        | `Assoc fields ->
            List.iter
              (fun (k, v) ->
                match (k, v) with
                | "then", `List nested -> collect_dup_sources nested
                | "else", `List nested -> collect_dup_sources nested
                | _ -> ())
              fields;
            (match assoc_string "into" step with
            | Some into when is_dup_wire into ->
                (* dup wire [base_dup_N]: the base wire's declaration
                   must survive alongside the duplicate. *)
                (match
                   (try Some (String.index into '_') with Not_found -> None)
                 with
                | Some idx ->
                    Hashtbl.replace dup_bases
                      (String.sub into 0 idx) ()
                | None -> ());
                (match assoc "expr" step with
                | Some (`Assoc expr_fields) -> (
                    match assoc_string "wire" (`Assoc expr_fields) with
                    | Some source -> Hashtbl.replace dup_sources source ()
                    | None -> ())
                | _ -> ())
            | _ -> ())
        | _ -> ())
      steps
  in
  collect_dup_sources steps;
  let is_dup_source wire = Hashtbl.mem dup_sources wire in
  let rec collect steps =
    List.iter
      (fun step ->
        match step with
        | `Assoc fields ->
            List.iter
              (fun (k, v) ->
                match (k, v) with
                | "then", `List nested -> collect nested
                | "else", `List nested -> collect nested
                | _ -> ())
              fields;
            if
            assoc_string "step" step = Some "eval"
            && (match assoc "expr" step with
                | Some (`Assoc expr_fields) ->
                    assoc_string "kind" (`Assoc expr_fields)
                    = Some "reference"
                | _ -> false)
          then
            (match
               ( assoc_string "into" step,
                 match assoc "expr" step with
                 | Some (`Assoc expr_fields) ->
                     assoc_string "wire" (`Assoc expr_fields)
                 | _ -> None )
             with
            | Some into, Some source
              when into <> source
                   && not (is_dup_wire into)
                   && not (is_dup_source into)
                   && not (Hashtbl.mem dup_bases into)
                   && single_producer source
                   && role_of source <> Some "ledger"
                   && role_of into <> Some "ledger" ->
                Hashtbl.replace copy_map into source
            | _ -> ())
        | _ -> ())
    steps
  in
  collect steps;
  if Hashtbl.length copy_map = 0 then (steps, wires_json)
  else begin
    let resolve wire_id =
      let seen = Hashtbl.create 8 in
      let rec go current =
        match Hashtbl.find_opt copy_map current with
        | Some next when not (Hashtbl.mem seen current) ->
            Hashtbl.add seen current ();
            go next
        | _ -> current
      in
      go wire_id
    in
    (* Rewrite wire references everywhere except a step's own
       [into] definition target, and drop copy steps at any nesting
       depth (conditional arms included). *)
    let rec rewrite = function
      | `String s -> `String (resolve s)
      | `List xs -> `List (List.map rewrite xs)
      | `Assoc fields ->
          `Assoc
            (List.map
               (fun (k, v) -> if k = "into" then (k, v) else (k, rewrite v))
               fields)
      | other -> other
    in
    let is_copy_step step =
      match step with
      | `Assoc _ -> (
          match assoc_string "into" step with
          | Some into -> Hashtbl.mem copy_map into
          | None -> false)
      | _ -> false
    in
    let rec clean_steps steps =
      steps
      |> List.filter (fun step -> not (is_copy_step step))
      |> List.map (fun step ->
             match step with
             | `Assoc fields ->
                 `Assoc
                   (List.map
                      (fun (k, v) ->
                        match (k, v) with
                        | "then", `List nested -> (k, `List (clean_steps nested))
                        | "else", `List nested -> (k, `List (clean_steps nested))
                        | k, v -> (k, if k = "into" then v else rewrite v))
                      fields)
             | other -> rewrite other)
    in
    let steps' = clean_steps steps in
    let wires' =
      List.filter
        (fun wire_json ->
          match assoc_string "id" wire_json with
          | Some id -> not (Hashtbl.mem copy_map id)
          | None -> true)
        wires_json
    in
    (List.map rewrite steps', wires')
  end

let emit_circuit ctx (ir_circuit : circuit) wire_circuit_json =
  let wire_rows_json = assoc_list "wireTable" wire_circuit_json in
  let expr_rows_json = assoc_list "expressionProgram" wire_circuit_json in
  let op_rows_json = assoc_list "operationProgram" wire_circuit_json in
  let eval_order = assoc_string_list "expressionInstructionOrder" wire_circuit_json in
  let op_order = assoc_string_list "operationInstructionOrder" wire_circuit_json in
  let wires_result =
    List.fold_left
      (fun acc wire_json ->
        match acc with
        | Result.Error _ as error -> error
        | Ok () -> (
            let wire = wire_of_json wire_json in
            if wire.id = "" then Ok ()
            else
              let* () =
                match wire.constant with
                | None -> Ok ()
                | Some text -> (
                    match resolve_wire_constant ~typ:wire.typ text with
                    | Ok _ -> Ok ()
                    | Result.Error (code, detail) ->
                        error
                          ( code,
                            Printf.sprintf "%s: %s" wire.id detail ))
              in
              Hashtbl.replace ctx.wires wire.id wire;
              Ok ()))
      (Ok ()) wire_rows_json
  in
  match wires_result with
  | Result.Error problem -> Result.Error problem
  | Ok () -> (
  (* Intern every referenced type up front so descriptor refs resolve. *)
  Hashtbl.iter
    (fun _ wire ->
      match wire.typ with
      | Some compact -> (
          match intern_descriptor ?occurs_count:wire.occurs_count ctx.descs compact with
          | Ok _ -> ()
          | Result.Error _ -> ())
      | None -> ())
    ctx.wires;
  let expr_rows = List.map expr_row_of_json expr_rows_json in
  List.iter
    (fun row ->
      (match row.expr_id with
      | Some expr_id -> Hashtbl.replace ctx.expr_by_id expr_id row
      | None -> ());
      if row.instr_id <> "" then Hashtbl.replace ctx.expr_by_instr row.instr_id row)
    expr_rows;
  List.iteri
    (fun index instr_id -> Hashtbl.replace ctx.eval_index instr_id index)
    eval_order;
  let op_rows_by_id =
    List.map
      (fun json ->
        let row = op_row_of_json json in
        (row.op_instr_id, row))
      op_rows_json
  in
  let op_rows =
    List.filter_map
      (fun instr_id -> List.assoc_opt instr_id op_rows_by_id)
      op_order
  in
  (* Assign points per written wire (1-based row positions, matching the
     cur_op clock advanced by expect_row in consumption order). *)
  List.iteri
    (fun index (row : op_row) ->
      let point = index + 1 in
      let note = function
        | None -> ()
        | Some wire ->
            let prev =
              Hashtbl.find_opt ctx.assign_points wire
              |> Option.value ~default:[]
            in
            Hashtbl.replace ctx.assign_points wire (prev @ [ point ])
      in
      note row.assign_target_wire;
      note row.host_return_wire)
    op_rows;
  (* Public inputs in declaration order with wires resolved. *)
  let public_inputs_result =
    List.fold_left
      (fun acc (order, (decl : declaration)) ->
        match acc with
        | Result.Error _ as error -> error
        | Ok inputs -> (
            let arg_wires =
              Hashtbl.fold
                (fun _ wire found ->
                  match (wire.name, wire.role) with
                  | Some name, Some "public-input" when name = decl.compact_name ->
                      wire.id :: found
                  | _ -> found)
                ctx.wires []
            in
            match arg_wires with
            | [ wire_id ] -> (
                match intern_descriptor
                    ?occurs_count:(Option.map fst decl.occurs)
                    ctx.descs decl.value_type.compact_type with
                | Result.Error (code, detail) -> error (code, detail)
                | Ok desc ->
                    Ok
                      (inputs
                      @ [
                          `Assoc
                            [
                              ("name", `String decl.source_name);
                              ("compactName", `String decl.compact_name);
                              ("descriptor", `String desc.desc_id);
                              ("wire", `String wire_id);
                              ("order", `Int order);
                            ];
                        ]))
            | _ ->
                error
                  ( "exec-ir-public-input-wire",
                    Printf.sprintf "%s: %d wires" decl.compact_name
                      (List.length arg_wires))))
      (Ok []) (List.mapi (fun order decl -> (order, decl)) ir_circuit.public_args)
  in
  match public_inputs_result with
  | Result.Error problem -> Result.Error problem
  | Ok public_inputs -> (
      match emit_stmts ctx ir_circuit.return_type ir_circuit.body op_rows with
      | Result.Error problem -> Result.Error problem
      | Ok (steps, remaining) -> (
          match remaining with
          | _ :: _ ->
              error
                ( "exec-ir-trailing-rows",
                  Printf.sprintf "%d unconsumed" (List.length remaining) )
          | [] -> (
              let input_wires =
                List.filter_map
                  (fun input ->
                    match (assoc_string "wire" input, assoc_string "descriptor" input) with
                    | Some wire, Some desc -> Some (wire, desc)
                    | _ -> None)
                  public_inputs
              in
              let wires_json =
                Hashtbl.fold (fun _ wire acc -> wire_json ctx wire :: acc) ctx.wires []
                |> List.sort (fun left right ->
                       compare
                         (Option.value (assoc_string "id" left) ~default:"")
                         (Option.value (assoc_string "id" right) ~default:""))
              in
              let steps, wires_json = optimize_copy_steps ctx steps wires_json in
              let transcript = transcript_entries input_wires steps in
              let return_desc =
                if ir_circuit.return_type = "[]" then Ok None
                else
                  Result.map Option.some
                    (match intern_descriptor ctx.descs ir_circuit.return_type with
                    | Ok desc -> Ok desc
                    | Result.Error (code, detail) -> error (code, detail))
              in
              match return_desc with
              | Result.Error problem -> Result.Error problem
              | Ok return_descriptor ->
                  Ok
                    (`Assoc
                      ([
                         ("sourceName", `String ir_circuit.source_name);
                         ("compactName", `String ir_circuit.compact_name);
                         ("returnType", `String ir_circuit.return_type);
                         ( "returnDescriptor",
                           match return_descriptor with
                           | None -> `Null
                           | Some desc -> `String desc.desc_id );
                         ("publicInputs", `List public_inputs);
                         ("wires", `List wires_json);
                         ("body", `List steps);
                         ("transcriptOrder", `List transcript);
                         ("status", `String "ready");
                         ("unavailable", `Null);
                       ]))))))

let unavailable_circuit (ir_circuit : circuit) code detail =
  `Assoc
    [
      ("sourceName", `String ir_circuit.source_name);
      ("compactName", `String ir_circuit.compact_name);
      ("returnType", `String ir_circuit.return_type);
      ("returnDescriptor", `Null);
      ("publicInputs", `List []);
      ("wires", `List []);
      ("body", `List []);
      ("transcriptOrder", `List []);
      ("status", `String "unavailable");
      ("unavailable", `Assoc [ ("reason", `String code); ("detail", `String detail) ]);
    ]

(* ---------- top level ---------- *)

let to_yojson_from_wire_program ?source_wire_program wire_json (ir : t) =
  let notes = ref [] in
  let note code detail =
    notes := !notes @ [ `Assoc [ ("code", `String code); ("detail", `String detail) ] ]
  in
  let descs = make_desc_table () in
  let wire_circuits = assoc_list "circuits" wire_json in
  let wire_by_compact =
    List.filter_map
      (fun circuit ->
        match assoc_string "compactName" circuit with
        | Some name -> Some (name, circuit)
        | None -> None)
      wire_circuits
  in
  (* Cells from ledger declarations in order. *)
  let ledger_decls =
    List.filter (fun (decl : declaration) -> decl.storage = Ledger) ir.declarations
  in
  let cells_result =
    List.fold_left
      (fun acc (index, (decl : declaration)) ->
        match acc with
        | Result.Error _ as error -> error
        | Ok cells -> (
            match intern_descriptor descs decl.value_type.compact_type with
            | Result.Error (code, detail) -> error (code, detail)
            | Ok desc -> (
                match
                  resolve_initial ~compact_type:decl.value_type.compact_type decl.value
                with
                | Result.Error (code, detail) -> error (code, detail)
                | Ok initial ->
                    Ok
                      (cells
                      @ [
                          {
                            cell_index = index;
                            cell_name = decl.source_name;
                            cell_compact = decl.compact_name;
                            cell_desc = desc;
                            cell_initial = initial;
                          };
                        ]))))
      (Ok [])
      (List.mapi (fun index decl -> (index, decl)) ledger_decls)
  in
  match cells_result with
  | Result.Error (code, detail) ->
      note code detail;
      let cell_circuits =
        List.map
          (fun (ir_circuit : circuit) ->
            unavailable_circuit ir_circuit "exec-ir-cells-unavailable"
              (Printf.sprintf "%s: %s" code detail))
          ir.circuits
      in
      `Assoc
        [
          ("format", `String "cabol-midnight-exec-ir");
          ("execIrVersion", `Int 1);
          ("target", `String "MIDNIGHT-ZKIR-V1");
          ("contract", `String ir.contract_name);
          ("compactContract", `String ir.compact_name);
          ("status", `String "partial");
          ("descriptors", `List (List.map descriptor_json descs.entries));
          ("cells", `List []);
          ("circuits", `List cell_circuits);
          ( "costModel",
            `Assoc
              [
                ("runtime", `String "@midnight-ntwrk/compact-runtime@0.16.0");
                ("model", `String "onchain-runtime-v3 CostModel.initialCostModel");
                ("accrual", `String "queryLedgerState-only");
                ( "note",
                  `String
                    "gasCost accrues exclusively inside queryLedgerState; pure \
                     evaluation is cost-free. Lane E reproduces gasCost by \
                     interpreting body steps in order through the runtime." );
              ] );
          ("notes", `List !notes);
        ]
  | Ok cells -> (
      let cells_by_name =
        let table = Hashtbl.create 8 in
        List.iter (fun cell -> Hashtbl.add table cell.cell_compact cell) cells;
        table
      in
      let any_unavailable = ref false in
      let circuits =
        List.map
          (fun (ir_circuit : circuit) ->
            match List.assoc_opt ir_circuit.compact_name wire_by_compact with
            | None ->
                any_unavailable := true;
                note "exec-ir-no-wire-circuit" ir_circuit.compact_name;
                unavailable_circuit ir_circuit "exec-ir-no-wire-circuit"
                  ir_circuit.compact_name
            | Some wire_circuit ->
                let ctx =
                  {
                    wires = Hashtbl.create 64;
                    expr_by_id = Hashtbl.create 64;
                    expr_by_instr = Hashtbl.create 64;
                    eval_index = Hashtbl.create 64;
                    emitted_exprs = Hashtbl.create 64;
                    emitted_at = Hashtbl.create 64;
                    assign_points = Hashtbl.create 16;
                    cur_op = 0;
                    cells_by_name;
                    descs;
                    circuit_name = ir_circuit.compact_name;
                  }
                in
                (match emit_circuit ctx ir_circuit wire_circuit with
                | Ok circuit_json -> circuit_json
                | Result.Error (code, detail) ->
                    any_unavailable := true;
                    note code
                      (Printf.sprintf "%s: %s" ir_circuit.compact_name detail);
                    unavailable_circuit ir_circuit code detail))
          ir.circuits
      in
      (* Ensure the cell-index descriptor exists when cells do. *)
      if cells <> [] then ignore (cell_index_descriptor descs);
      `Assoc
        ([
           ("format", `String "cabol-midnight-exec-ir");
           ("execIrVersion", `Int 1);
           ("target", `String "MIDNIGHT-ZKIR-V1");
           ("contract", `String ir.contract_name);
           ("compactContract", `String ir.compact_name);
           ( "status",
             `String (if !any_unavailable then "partial" else "ready") );
           ("descriptors", `List (List.map descriptor_json descs.entries));
           ("cells", `List (List.map cell_json cells));
           ("circuits", `List circuits);
           ( "costModel",
             `Assoc
               [
                 ("runtime", `String "@midnight-ntwrk/compact-runtime@0.16.0");
                 ("model", `String "onchain-runtime-v3 CostModel.initialCostModel");
                 ("accrual", `String "queryLedgerState-only");
                 ( "note",
                   `String
                     "gasCost accrues exclusively inside queryLedgerState; pure \
                      evaluation is cost-free. Lane E reproduces gasCost by \
                      interpreting body steps in order through the runtime." );
               ] );
           ("notes", `List !notes);
         ]
        @ Option.to_list
            (Option.map
               (fun source -> ("sourceWireProgram", `String source))
               source_wire_program)))

let to_yojson ?source_wire_program ir =
  let wire_program = Direct_zkir_wire_program.to_yojson ir in
  to_yojson_from_wire_program ?source_wire_program wire_program ir

let render ?source_wire_program ir =
  to_yojson ?source_wire_program ir |> Midnight_ir.pp_json

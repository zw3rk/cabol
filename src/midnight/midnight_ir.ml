open Cabol_common.Ast

type storage_class = Working | Ledger | Witness | Linkage

type severity = Info | Warning | Error

type diagnostic = {
  severity : severity;
  code : string;
  message : string;
  loc : loc;
}

type value_type = {
  picture : string option;
  usage : usage option;
  compact_type : string;
}

type declaration = {
  source_name : identifier;
  compact_name : string;
  group_path : identifier list;
  storage : storage_class;
  value_type : value_type;
  map_of : map_decl option;
  occurs : (integer * identifier option) option;
  value : operand option;
  loc : loc;
}

type occurs_binding = {
  occurs_name : identifier;
  occurs_group_path : identifier list;
  occurs_count : int;
  occurs_indexed_by : identifier option;
}

type search_value_context = {
  search_table_name : identifier;
  search_index_name : identifier;
  search_occurs_count : int;
  search_current_value : operand option;
  search_values : (int * operand) list;
}

type condition_binding = {
  condition_name : identifier;
  condition_compact_name : string;
  field_name : identifier;
  field_compact_name : string;
  field_group_path : identifier list;
  condition_value : literal;
}

type synthetic_value_kind =
  | OccursIndex
  | LoopTemp

type synthetic_value = {
  synthetic_source_name : identifier;
  synthetic_compact_name : string;
  synthetic_type : string;
  synthetic_storage : storage_class;
  synthetic_kind : synthetic_value_kind;
  synthetic_loc : loc;
}

(* R7-FOLLOWUP-2: [compact_checked] is the .compact-FILE rendering of the
   expression, carrying checked Uint casts ("(<l> + <r>) as Uint<64>") that
   compactc 0.31.1 range inference requires. [compact] is the plan/exec
   rendering and MUST stay byte-identical: the plan parses [compact] text
   (binary splitter, expression_type cascade, DEF-E-21 shape policy), so
   cast syntax there would corrupt lowering. Only Compact_gen's file
   emission reads [compact_checked]; every other consumer reads [compact].
   Invariant: [compact_checked] differs from [compact] only by
   semantics-preserving (exact-or-abort) cast wraps on Uint [+]/[*]. *)
type expression = {
  source : string;
  compact : string;
  compact_checked : string;
}

type map_write_operation = Map_insert | Map_add | Map_subtract

let map_write_operation_to_string = function
  | Map_insert -> "insert"
  | Map_add -> "add"
  | Map_subtract -> "subtract"

let map_write_source_operation_to_string = function
  | Map_insert -> "assign"
  | Map_add -> "add"
  | Map_subtract -> "subtract"

let map_write_operation_semantics = function
  | Map_insert -> "insert"
  | Map_add | Map_subtract -> "read-modify-write"

let map_write_operation_is_read_modify = function
  | Map_insert -> false
  | Map_add | Map_subtract -> true

let map_write_operation_operator = function
  | Map_insert -> None
  | Map_add -> Some "+"
  | Map_subtract -> Some "-"

let map_write_operation_of_arithmetic_operator = function
  | "+" -> Map_add
  | "-" -> Map_subtract
  | _ -> Map_insert

let optional_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let map_write_operation_json_fields operation =
  [
    ("operation", `String (map_write_operation_to_string operation));
    ( "sourceOperation",
      `String (map_write_source_operation_to_string operation) );
    ( "operationSemantics",
      `String (map_write_operation_semantics operation) );
    ( "readModifyWrite",
      `Bool (map_write_operation_is_read_modify operation) );
  ]
  @ optional_string_field "readModifyOperator"
      (map_write_operation_operator operation)

type statement =
  | Assign of {
      target : expression;
      source : expression;
      disclosure : bool;
      loc : loc;
    }
  | MapInsert of {
      map_name : string;
      key : expression;
      value : expression;
      operation : map_write_operation;
      disclosure : bool;
      loc : loc;
    }
  | If of {
      condition : expression;
      then_body : statement list;
      else_body : statement list;
      loc : loc;
    }
  | Reject of {
      code : string;
      reason : string option;
      loc : loc;
    }
  | HostCall of {
      target : string;
      compact_target : string;
      args : expression list;
      arg_types : string list;
      returning : expression option;
      loc : loc;
    }
  | Display of {
      message : expression;
      loc : loc;
    }
  | Return of {
      value : expression;
      value_type : string;
      loc : loc;
    }
  | ExitCircuit of loc

type circuit = {
  source_name : identifier;
  compact_name : string;
  public_args : declaration list;
  return_type : string;
  body : statement list;
  loc : loc;
}

type t = {
  contract_name : identifier;
  compact_name : string;
  declarations : declaration list;
  synthetic_values : synthetic_value list;
  conditions : condition_binding list;
  circuits : circuit list;
  diagnostics : diagnostic list;
}

let severity_to_string = function
  | Info -> "info"
  | Warning -> "warning"
  | Error -> "error"

let storage_to_string = function
  | Working -> "working"
  | Ledger -> "ledger"
  | Witness -> "witness"
  | Linkage -> "linkage"

let loc_to_yojson loc =
  `Assoc
    [
      ("filename", `String loc.filename);
      ("line_start", `Int loc.line_start);
      ("line_end", `Int loc.line_end);
      ("col_start", `Int loc.col_start);
      ("col_end", `Int loc.col_end);
    ]

let diagnostic_to_yojson (d : diagnostic) =
  `Assoc
    [
      ("severity", `String (severity_to_string d.severity));
      ("code", `String d.code);
      ("message", `String d.message);
      ("location", loc_to_yojson d.loc);
    ]

let value_type_to_yojson vt =
  `Assoc
    [
      ("picture", (match vt.picture with None -> `Null | Some p -> `String p));
      ( "usage",
        match vt.usage with
        | None -> `Null
        | Some u -> `String (string_of_usage u) );
      ("compact_type", `String vt.compact_type);
    ]

let map_type_to_string = function
  | MapBytestring -> "BYTESTRING"
  | MapInteger -> "INTEGER"
  | MapData -> "DATA"

let map_decl_to_yojson (m : map_decl) =
  `Assoc
    [
      ("key_type", `String (map_type_to_string m.key_type));
      ("value_type", `String (map_type_to_string m.value_type));
    ]

let declaration_to_yojson (d : declaration) =
  `Assoc
    [
      ("source_name", `String d.source_name);
      ("compact_name", `String d.compact_name);
      ("group_path", `List (List.map (fun p -> `String p) d.group_path));
      ("storage", `String (storage_to_string d.storage));
      ("type", value_type_to_yojson d.value_type);
      ( "map_of",
        match d.map_of with None -> `Null | Some m -> map_decl_to_yojson m );
      ( "value",
        match d.value with
        | None -> `Null
        | Some op -> `String (Cabol_common.Ast_pp.show_operand op) );
      ("location", loc_to_yojson d.loc);
    ]

let expression_to_yojson e =
  `Assoc [ ("source", `String e.source); ("compact", `String e.compact) ]

let rec statement_to_yojson = function
  | Assign { target; source; disclosure; loc } ->
      `Assoc
        [
          ("kind", `String "assign");
          ("target", expression_to_yojson target);
          ("source", expression_to_yojson source);
          ("disclosure", `Bool disclosure);
          ("location", loc_to_yojson loc);
        ]
  | MapInsert { map_name; key; value; operation; disclosure; loc } ->
      `Assoc
        ([
          ("kind", `String "map_insert");
          ("map", `String map_name);
          ("key", expression_to_yojson key);
          ("value", expression_to_yojson value);
          ("disclosure", `Bool disclosure);
          ("location", loc_to_yojson loc);
        ]
        @ [ ("mapWrite", `Assoc (map_write_operation_json_fields operation)) ])
  | If { condition; then_body; else_body; loc } ->
      `Assoc
        [
          ("kind", `String "if");
          ("condition", expression_to_yojson condition);
          ("then", `List (List.map statement_to_yojson then_body));
          ("else", `List (List.map statement_to_yojson else_body));
          ("location", loc_to_yojson loc);
        ]
  | Reject { code; reason; loc } ->
      `Assoc
        [
          ("kind", `String "reject");
          ("code", `String code);
          ("reason", (match reason with None -> `Null | Some r -> `String r));
          ("location", loc_to_yojson loc);
        ]
  | HostCall { target; compact_target; args; arg_types; returning; loc } ->
      `Assoc
        [
          ("kind", `String "host_call");
          ("target", `String target);
          ("compact_target", `String compact_target);
          ("args", `List (List.map expression_to_yojson args));
          ("arg_types", `List (List.map (fun typ -> `String typ) arg_types));
          ( "returning",
            match returning with None -> `Null | Some e -> expression_to_yojson e );
          ("location", loc_to_yojson loc);
        ]
  | Display { message; loc } ->
      `Assoc
        [
          ("kind", `String "display");
          ("message", expression_to_yojson message);
          ("location", loc_to_yojson loc);
        ]
  | Return { value; value_type; loc } ->
      `Assoc
        [
          ("kind", `String "return");
          ("value", expression_to_yojson value);
          ("return_type", `String value_type);
          ("location", loc_to_yojson loc);
        ]
  | ExitCircuit loc ->
      `Assoc [ ("kind", `String "exit_circuit"); ("location", loc_to_yojson loc) ]

let condition_binding_to_yojson (c : condition_binding) =
  `Assoc
    [
      ("condition_name", `String c.condition_name);
      ("condition_compact_name", `String c.condition_compact_name);
      ("field_name", `String c.field_name);
      ("field_compact_name", `String c.field_compact_name);
      ( "field_group_path",
        `List (List.map (fun p -> `String p) c.field_group_path) );
      ("value", `String c.condition_value);
    ]

let synthetic_value_kind_to_string = function
  | OccursIndex -> "occurs-index"
  | LoopTemp -> "loop-temp"

let synthetic_value_to_yojson (v : synthetic_value) =
  `Assoc
    [
      ("source_name", `String v.synthetic_source_name);
      ("compact_name", `String v.synthetic_compact_name);
      ("type", `String v.synthetic_type);
      ("storage", `String (storage_to_string v.synthetic_storage));
      ("kind", `String (synthetic_value_kind_to_string v.synthetic_kind));
      ("location", loc_to_yojson v.synthetic_loc);
    ]

let circuit_to_yojson (c : circuit) =
  `Assoc
    [
      ("source_name", `String c.source_name);
      ("compact_name", `String c.compact_name);
      ("public_args", `List (List.map declaration_to_yojson c.public_args));
      ("return_type", `String c.return_type);
      ("body", `List (List.map statement_to_yojson c.body));
      ("location", loc_to_yojson c.loc);
    ]

let to_yojson ir =
  `Assoc
    ([
       ("target", `String "MIDNIGHT-ZKIR-V1");
       ("contract_name", `String ir.contract_name);
       ("compact_name", `String ir.compact_name);
       ("declarations", `List (List.map declaration_to_yojson ir.declarations));
     ]
    @
    (if ir.synthetic_values = [] then []
     else
       [
         ( "synthetic_values",
           `List (List.map synthetic_value_to_yojson ir.synthetic_values) );
       ])
    @ [
        ("conditions", `List (List.map condition_binding_to_yojson ir.conditions));
        ("circuits", `List (List.map circuit_to_yojson ir.circuits));
        ("diagnostics", `List (List.map diagnostic_to_yojson ir.diagnostics));
      ])

let pp_json json = Yojson.Safe.pretty_to_string json ^ "\n"

let compact_keywords =
  [
    (* R7-FOLLOWUP-2: "as" is emitted by checked Uint arithmetic casts
       ("(<l> + <r>) as Uint<64>"); a user variable compact-named "as"
       would collide with the cast keyword under alias rewriting, so it
       must escape to "as_" like every other keyword. *)
    "as";
    "assert";
    "boolean";
    "byte";
    "bytes";
    "circuit";
    "const";
    "constructor";
    "default";
    "disclose";
    "else";
    "enum";
    "export";
    "false";
    "field";
    "for";
    "from";
    "if";
    "include";
    "import";
    "ledger";
    "module";
    "new";
    "pragma";
    "pure";
    "return";
    "sealed";
    "struct";
    "true";
    "type";
    "uint";
    "vector";
    "witness";
  ]

let compact_name_of_identifier id =
  let buf = Buffer.create (String.length id) in
  String.iter
    (fun ch ->
      match ch with
      | 'A' .. 'Z' -> Buffer.add_char buf (Char.lowercase_ascii ch)
      | 'a' .. 'z' | '0' .. '9' | '_' -> Buffer.add_char buf ch
      | '-' | ' ' -> Buffer.add_char buf '_'
      | _ -> ())
    id;
  let raw = Buffer.contents buf in
  let raw = if raw = "" then "unnamed" else raw in
  let raw =
    match raw.[0] with
    | 'a' .. 'z' | '_' -> raw
    | _ -> "x_" ^ raw
  in
  if List.mem raw compact_keywords then raw ^ "_" else raw

(* PIC display width under the pinned count-includes-symbol rule
   ([c(n)] is [n] copies of the single preceding symbol), mirroring
   [Cabol_cps.Redefines_utils.pic_length] — this library does not
   depend on [cabol.cps], so the scan is local. The former impl
   returned only the first parenthesised count ([X(3)X] = 3) or the
   leading run ([9X9] = 1). [None] when no position is counted. *)
(* Saturating addition for picture widths: a repeat count near max_int
   (e.g. X(max_int)X) must saturate at max_int, never wrap to a negative
   width that would render as Bytes<negative>. Declaration validation
   rejects the saturated shape with MIDNIGHT-TYPE-008. *)
let sat_add_int a b =
  if a > 0 && b > max_int - a then max_int
  else if a < 0 && b < min_int - a then min_int
  else a + b

(* PIC repeat-count decode (R2): counts beyond the host [int] range
   (e.g. [X(99999999999999999999)]) previously fell back to 1 via
   [int_of_string_opt], silently shrinking the picture. Decode via
   [Z] and saturate at [max_int] (the non-Midnight PIC sites decode
   via Z the same way), so downstream saturation/diagnostics see the
   oversized shape instead of a wrapped or unit count. Non-positive
   or malformed counts keep the historical fallback of 1. *)
let pic_repeat_count_saturating txt =
  match (try Some (Z.of_string txt) with _ -> None) with
  | Some z when z > Z.zero ->
      if z > Z.of_int max_int then max_int else Z.to_int z
  | _ -> 1

let pic_width pic =
  let up = String.uppercase_ascii pic in
  let n = String.length up in
  let is_position = function
    | '9' | 'X' | 'A' | 'Z' | 'B' | '0' | '*' | '$' | '-' | '+' | '/'
    | ',' | '.' -> true
    | _ -> false
  in
  let rec scan i prev_counted acc =
    if i >= n then acc
    else
      let c = up.[i] in
      if c = '(' then begin
        match String.index_from_opt up (i + 1) ')' with
        | None -> scan (i + 1) false acc
        | Some close ->
            let reps =
              pic_repeat_count_saturating
                (String.sub up (i + 1) (close - i - 1))
            in
            let acc =
              if prev_counted then sat_add_int acc (reps - 1) else acc
            in
            scan (min n (close + 1)) false acc
      end
      else if is_position c then scan (i + 1) true (sat_add_int acc 1)
      else scan (i + 1) false acc
  in
  let count = scan 0 false 0 in
  if count = 0 then None else Some count

let compact_type_of_map_type = function
  | MapBytestring -> "Bytes<32>"
  | MapInteger -> "Uint<64>"
  | MapData -> "Field"

let compact_type_of_map_decl (map_decl : map_decl) =
  Printf.sprintf "Map<%s, %s>"
    (compact_type_of_map_type map_decl.key_type)
    (compact_type_of_map_type map_decl.value_type)

let boolean_picture = function
  | Some pic -> String.equal (String.uppercase_ascii (String.trim pic)) "BOOLEAN"
  | None -> false

let compact_type_of_description (desc : data_description) =
  match desc.map_of with
  | Some map_decl ->
      {
        picture = desc.picture;
        usage = desc.usage;
        compact_type = compact_type_of_map_decl map_decl;
      }
  | None -> (
  match (desc.picture, desc.usage) with
  | Some _, _ when boolean_picture desc.picture ->
      { picture = desc.picture; usage = desc.usage; compact_type = "Boolean" }
  | Some pic, Some OctetVector ->
      let n = Option.value (pic_width pic) ~default:32 in
      { picture = desc.picture; usage = desc.usage; compact_type = Printf.sprintf "Bytes<%d>" n }
  | _, Some ComputationalX ->
      { picture = desc.picture; usage = desc.usage; compact_type = "Field" }
  | Some pic, _ when String.length pic > 0 && Char.uppercase_ascii pic.[0] = 'X' ->
      let n = Option.value (pic_width pic) ~default:1 in
      { picture = desc.picture; usage = desc.usage; compact_type = Printf.sprintf "Bytes<%d>" n }
  | Some _, _ ->
      { picture = desc.picture; usage = desc.usage; compact_type = "Uint<64>" }
  | None, Some Data ->
      { picture = None; usage = desc.usage; compact_type = "Field" }
  | None, Some OctetVector ->
      { picture = None; usage = desc.usage; compact_type = "Bytes<32>" }
  | None, _ ->
      { picture = None; usage = desc.usage; compact_type = "Field" })

let compact_type_of_storage_description storage (desc : data_description) =
  let value_type = compact_type_of_description desc in
  match (storage, desc.occurs, desc.map_of) with
  | (Linkage | Ledger), Some _, None ->
      {
        value_type with
        compact_type = Printf.sprintf "Vector<%s>" value_type.compact_type;
      }
  | _ -> value_type

let has_elementary_shape (desc : data_description) =
  desc.picture <> None || desc.usage <> None || desc.map_of <> None || desc.value <> None

(* WP3/WP4: ZKIR v3 typed IR (midnight-zkir 3.x). v2 is an untyped Fr
   register file; v3 is a typed named value store with Encode at every
   boundary. Serde spellings follow the v3 spec (HEAD: Bool, Byte,
   Bytes(n) with ceil(n/31) Fr elements; Native is Scalar<BLS12-381>).

   Lane 44 r7 (Fable note #5): PERFORM TIMES, WITH TEST AFTER, and
   EXIT PERFORM CYCLE stay explicitly refused on the Midnight target
   (see perform_times_diagnostic / perform_test_after_diagnostic /
   exit_perform_cycle_diagnostic below and their lowering call sites).
   The v3 emitter lists them as explicit non-goals, not lowering
   candidates. *)
(* Single source of truth for the ZKIR v3 IrType wire vocabulary: the
   full upstream midnight-zkir 3.0.0/3.1.0 [IrType] (ir_types.rs), all
   15 constructors, in upstream declaration order with their serde
   spellings. Zkir_binary_emit derives its discriminant bytes from
   [zkir_v3_wire_byte_of_string] / [zkir_v3_type_to_string] here instead
   of keeping a second table.
   Binary discriminants are the upstream ZKIR 3.0 layout ([IrType::
   discriminant], hand-written upstream to keep that layout): tags
   0..12 are the original 3.0 types, where tag 1 is [Bytes(32)] with
   NO width payload; newer types append at the end: Bool=13, Byte=14,
   and tag 15 is [Bytes(n)] for n <> 32 FOLLOWED BY the u32 width
   payload (SCALE-compact in the binary serializer). So [V3Bytes] is
   one constructor carrying two canonical binary forms: [Bytes<32>]
   -> tag 1 alone, [Bytes<n>] (n <> 32) -> tag 15 + width. Encoded
   lengths are upstream [IrType::encoded_len] (raw Fr elements):
   Native/Bool/Byte/JubjubScalar=1, JubjubPoint=2,
   Secp256k1 Point/Base/Scalar=5/2/2, Secp256r1 Point/Base/Scalar=
   5/2/2, Curve25519 Point/Base/Scalar=4/2/2 (Edwards points encode
   as (x,y) with no is-identity flag), Bytes(n)=ceil(n/31).
   CABOL lowering note (separate from this vocabulary):
   [zkir_v3_type_of_compact_type] deliberately maps the CABOL
   [Boolean] compact type to [V3Native] (Scalar<BLS12-381>): shipped
   CABOL Boolean boundaries lower as native scalars, a compiler
   lowering choice documented at that function — the upstream [Bool]
   IrType above remains available and serializable for authentic
   upstream Bool-typed circuits, it is simply not what CABOL Boolean
   declarations lower to. *)
type zkir_v3_type =
  | V3Native
  | V3Bytes of int
  | V3JubjubPoint
  | V3JubjubScalar
  | V3Secp256k1Point
  | V3Secp256k1Base
  | V3Secp256k1Scalar
  | V3Secp256r1Point
  | V3Secp256r1Base
  | V3Secp256r1Scalar
  | V3Curve25519Point
  | V3Curve25519Base
  | V3Curve25519Scalar
  | V3Bool
  | V3Byte

(* One representative per binary tag 0..15. The tag-15 representative
   [V3Bytes 8] stands for every non-32 width; the width itself travels
   as the u32 payload after the tag (see [zkir_v3_bytes_width_of_string]
   and the binary emitter). *)
let zkir_v3_wire_discriminants =
  [
    (V3Native, 0);
    (V3Bytes 32, 1);
    (V3JubjubPoint, 2);
    (V3JubjubScalar, 3);
    (V3Secp256k1Point, 4);
    (V3Secp256k1Base, 5);
    (V3Secp256k1Scalar, 6);
    (V3Secp256r1Point, 7);
    (V3Secp256r1Base, 8);
    (V3Secp256r1Scalar, 9);
    (V3Curve25519Point, 10);
    (V3Curve25519Base, 11);
    (V3Curve25519Scalar, 12);
    (V3Bool, 13);
    (V3Byte, 14);
    (V3Bytes 8, 15);
  ]

let zkir_v3_type_to_string = function
  | V3Native -> "Scalar<BLS12-381>"
  | V3Bytes n -> Printf.sprintf "Bytes<%d>" n
  | V3JubjubPoint -> "Point<Jubjub>"
  | V3JubjubScalar -> "Scalar<Jubjub>"
  | V3Secp256k1Point -> "Point<Secp256k1>"
  | V3Secp256k1Base -> "Base<Secp256k1>"
  | V3Secp256k1Scalar -> "Scalar<Secp256k1>"
  | V3Secp256r1Point -> "Point<Secp256r1>"
  | V3Secp256r1Base -> "Base<Secp256r1>"
  | V3Secp256r1Scalar -> "Scalar<Secp256r1>"
  | V3Curve25519Point -> "Point<Curve25519>"
  | V3Curve25519Base -> "Base<Curve25519>"
  | V3Curve25519Scalar -> "Scalar<Curve25519>"
  | V3Bool -> "Bool"
  | V3Byte -> "Byte"

(* Canonical [Bytes<n>] width, mirroring upstream
   [IrType::from_type_string]: 1 <= n <= 2^24 (upstream MAX_BYTES_LEN),
   decimal without sign; [Bytes<0>] and out-of-range widths are not
   valid upstream spellings and return [None] here. *)
let zkir_v3_bytes_width_of_string s =
  let len = String.length s in
  if len >= 8 && String.sub s 0 6 = "Bytes<" && s.[len - 1] = '>' then
    match int_of_string_opt (String.sub s 6 (len - 7)) with
    | Some n when n >= 1 && n <= 16777216 -> Some n
    | _ -> None
  else None

let zkir_v3_wire_byte_of_string s =
  match List.find_opt
          (fun (t, _) -> String.equal (zkir_v3_type_to_string t) s)
          zkir_v3_wire_discriminants with
  | Some (_, byte) -> Some byte
  | None -> (
      match zkir_v3_bytes_width_of_string s with
      | Some 32 -> Some 1
      | Some _ -> Some 15
      | None -> None)

let zkir_v3_encoded_len = function
  | V3Native | V3Bool | V3Byte | V3JubjubScalar -> 1
  | V3Bytes n -> Field_policy.field_elements_for_bytes n
  | V3JubjubPoint -> 2
  | V3Secp256k1Point | V3Secp256r1Point -> 5
  | V3Secp256k1Base | V3Secp256k1Scalar -> 2
  | V3Secp256r1Base | V3Secp256r1Scalar -> 2
  | V3Curve25519Point -> 4
  | V3Curve25519Base | V3Curve25519Scalar -> 2

let zkir_v3_type_of_compact_type compact_type =
  match compact_type with
  | "Field" | "Boolean" | "Uint<64>" -> Some V3Native
  | _ ->
      let len = String.length compact_type in
      if len >= 8 && String.sub compact_type 0 6 = "Bytes<" && compact_type.[len - 1] = '>' then
        (match int_of_string_opt (String.sub compact_type 6 (len - 7)) with
         | Some n when n >= 0 -> Some (V3Bytes n)
         | _ -> None)
      else None

let zkir_v3_serde_json v3type = `String (zkir_v3_type_to_string v3type)

(* ledger-v9 storage 3.0.0: map keys must implement serialize::EncodingShape
   via MapKey. Scalar/bytes/uint key shapes are encodable; nested
   Vector/Map keys are rejected. *)
let validate_map_key_for_ledger_v9 compact_key_type =
  match zkir_v3_type_of_compact_type compact_key_type with
  | Some (V3Native | V3Bytes _) -> Ok ()
  | Some _ -> Error ("ledger-v9 map key not encodable as MapKey: " ^ compact_key_type)
  | None ->
      if String.length compact_key_type >= 7 && String.sub compact_key_type 0 7 = "Vector<" then
        Error ("ledger-v9 map key must satisfy EncodingShape via MapKey; nested vectors are not MapKeys: " ^ compact_key_type)
      else if String.length compact_key_type >= 4 && String.sub compact_key_type 0 4 = "Map<" then
        Error ("ledger-v9 map key must satisfy EncodingShape via MapKey; nested maps are not MapKeys: " ^ compact_key_type)
      else Error ("ledger-v9 map key not encodable as MapKey: " ^ compact_key_type)

let collect_declarations storage entries =
  let declarations = ref [] in
  let conditions = ref [] in
  let add_decl group_path (desc : data_description) loc =
    let decl =
      {
        source_name = desc.name;
        compact_name = compact_name_of_identifier desc.name;
        group_path;
        storage;
        value_type = compact_type_of_storage_description storage desc;
        map_of = desc.map_of;
        occurs = desc.occurs;
        value = desc.value;
        loc;
      }
    in
    declarations := decl :: !declarations;
    Some decl
  in
  let rec walk group_path current = function
    | [] -> current
    | entry :: rest -> (
        match entry.node with
        | DataDescription desc ->
            let current =
              if has_elementary_shape desc then add_decl group_path desc entry.loc
              else current
            in
            let current =
              match desc.subordinates with
              | [] -> current
              | subs -> walk (group_path @ [ desc.name ]) current subs
            in
            walk group_path current rest
        | ConditionName cn ->
            (match current with
            | Some field ->
                conditions :=
                  {
                    condition_name = cn.cn_name;
                    condition_compact_name = compact_name_of_identifier cn.cn_name;
                    field_name = field.source_name;
                    field_compact_name = field.compact_name;
                    field_group_path = field.group_path;
                    condition_value = cn.cn_value;
                  }
                  :: !conditions
            | None -> ());
            walk group_path current rest)
  in
  ignore (walk [] None entries);
  (List.rev !declarations, List.rev !conditions)

let normalized_name name = String.uppercase_ascii name

let same_group_path a b =
  List.map normalized_name a = List.map normalized_name b

let assign_unique_compact_names
    (declarations : declaration list)
    (conditions : condition_binding list) =
  let counts = Hashtbl.create 32 in
  declarations
  |> List.iter (fun (d : declaration) ->
       let key = normalized_name d.source_name in
       Hashtbl.replace counts key
         (1 + Option.value (Hashtbl.find_opt counts key) ~default:0));
  let declarations =
    declarations
    |> List.map (fun (d : declaration) ->
         let duplicate =
           Option.value (Hashtbl.find_opt counts (normalized_name d.source_name))
             ~default:0
           > 1
         in
         let compact_name =
           if duplicate && d.group_path <> [] then
             compact_name_of_identifier
               (String.concat "-" (d.group_path @ [ d.source_name ]))
           else compact_name_of_identifier d.source_name
         in
         { d with compact_name })
  in
  let compact_for_field field_name field_group_path =
    declarations
    |> List.find_opt (fun (d : declaration) ->
         String.equal (normalized_name d.source_name)
           (normalized_name field_name)
         && same_group_path d.group_path field_group_path)
    |> Option.map (fun (d : declaration) -> d.compact_name)
    |> Option.value ~default:(compact_name_of_identifier field_name)
  in
  let conditions =
    conditions
    |> List.map (fun (c : condition_binding) ->
         { c with
           field_compact_name =
             compact_for_field c.field_name c.field_group_path
         })
  in
  (declarations, conditions)

let collect_program_declarations program =
  let data = program.data.node in
  let ws, ws_conditions = collect_declarations Working data.working_storage in
  let ledger, ledger_conditions = collect_declarations Ledger data.ledger_storage in
  let witness, witness_conditions = collect_declarations Witness data.witness_storage in
  let linkage_decls, linkage_conditions =
    data.linkage_records
    |> List.map (fun (_, _, entries) -> collect_declarations Linkage entries)
    |> List.split
  in
  assign_unique_compact_names
    (ws @ ledger @ witness @ List.concat linkage_decls)
    (ws_conditions @ ledger_conditions @ witness_conditions
   @ List.concat linkage_conditions)

let collect_occurs_bindings program =
  let collect entries =
    let rec walk group_path acc = function
      | [] -> acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc ->
            let acc =
                match desc.occurs with
                | Some (count, indexed_by) ->
                    {
                      occurs_name = desc.name;
                      occurs_group_path = group_path;
                      occurs_count = count;
                      occurs_indexed_by = indexed_by;
                    }
                    :: acc
                | None -> acc
              in
              let acc =
                match desc.subordinates with
                | [] -> acc
                | subs -> walk (group_path @ [ desc.name ]) acc subs
              in
              walk group_path acc rest
          | ConditionName _ -> walk group_path acc rest)
    in
    walk [] [] entries
  in
  let data = program.data.node in
  let linkage =
    data.linkage_records
    |> List.concat_map (fun (_, _, entries) -> collect entries)
  in
  List.rev
    (collect data.working_storage @ collect data.ledger_storage
   @ collect data.witness_storage @ linkage)

let find_occurs_binding_in bindings table_name =
  let key = normalized_name table_name in
  bindings
  |> List.find_opt (fun binding ->
       String.equal (normalized_name binding.occurs_name) key)

(* MZK-O S1/S4/S5: shared with the undeclared-reference validation pass so
   SEARCH index names are scoped precisely per search. *)
let index_name_for_search occurs_bindings table_name explicit =
  match explicit with
  | Some name -> Some name
  | None -> (
      match find_occurs_binding_in occurs_bindings table_name with
      | Some { occurs_indexed_by = Some name; _ } -> Some name
      | Some _ -> Some (table_name ^ "-IDX")
      | None -> None)

let collect_synthetic_search_indexes program occurs_bindings =
  let seen = Hashtbl.create 16 in
  let add loc name =
    let compact_name = compact_name_of_identifier name in
    if Hashtbl.mem seen compact_name then []
    else (
      Hashtbl.add seen compact_name ();
      [
        {
          synthetic_source_name = name;
          synthetic_compact_name = compact_name;
          synthetic_type = "Uint<64>";
          synthetic_storage = Working;
          synthetic_kind = OccursIndex;
          synthetic_loc = loc;
        };
      ])
  in
  let index_name_for_search_here = index_name_for_search occurs_bindings in
  let rec collect_stmt stmt =
    match stmt.node with
    | IfStmt { then_stmts; else_stmts; _ } ->
        collect_stmts then_stmts
        @ Option.value
            (Option.map collect_stmts else_stmts)
            ~default:[]
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.concat_map (fun (_, stmts) -> collect_stmts stmts) when_clauses
        @ Option.value
            (Option.map collect_stmts when_other)
            ~default:[]
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.concat_map (fun arm -> collect_stmts arm.arm_stmts) arms
        @ Option.value
            (Option.map collect_stmts when_other)
            ~default:[]
    | PerformStmt perform -> collect_perform perform
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ } ->
        Option.value
          (Option.map collect_stmts on_size_error)
          ~default:[]
        @ Option.value
            (Option.map collect_stmts not_on_size_error)
            ~default:[]
    | SearchStmt search -> collect_search stmt.loc search
    | MoveStmt _ | MoveDisclosureStmt _ | MoveCorresponding _ | ComputeStmt _
    | InspectStmt _ | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _
    | RejectStmt _ | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt
    | DisplayStmt _ | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _
    | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
    | ContinueStmt ->
        []
  and collect_stmts stmts = List.concat_map collect_stmt stmts
  and collect_perform = function
    | PerformParagraph _ | PerformThru _ -> []
    | PerformVarying { body; _ }
    | PerformUntil { body; _ }
    | PerformVaryingMap { body; _ }
    | PerformTimes { body; _ } ->
        collect_stmts body
    | PerformTestAfter inner -> collect_perform inner
  and collect_search loc = function
    | SearchBasic { table_name; varying; at_end; when_clauses } ->
        (match index_name_for_search_here table_name varying with
        | Some index_name -> add loc index_name
        | None -> [])
        @ collect_stmts at_end
        @ List.concat_map (fun (_, stmts) -> collect_stmts stmts) when_clauses
    | SearchAll { table_name; at_end; when_clause = (_condition, stmts) } ->
        (match index_name_for_search_here table_name None with
        | Some index_name -> add loc index_name
        | None -> [])
        @ collect_stmts at_end @ collect_stmts stmts
  in
  let procedure = program.procedure.node in
  let entry_indexes =
    procedure.entry_points
    |> List.concat_map (fun entry ->
         entry.node.entry_sentences |> List.concat |> collect_stmts)
  in
  let paragraph_indexes =
    procedure.paragraphs
    |> List.concat_map (fun paragraph ->
         paragraph.node.sentences |> List.concat |> collect_stmts)
  in
  entry_indexes @ paragraph_indexes

let find_decl (declarations : declaration list) name : declaration option =
  let key = normalized_name name in
  List.find_opt
    (fun (d : declaration) ->
      String.equal (normalized_name d.source_name) key)
    declarations

let find_decl_by_compact declarations name =
  List.find_opt
    (fun (d : declaration) -> String.equal d.compact_name name)
    declarations

let group_path_matches_records group_path records =
  let expected = records |> List.rev |> List.map normalized_name in
  let path = List.map normalized_name group_path in
  let rec suffix haystack needle =
    match (haystack, needle) with
    | _, [] -> true
    | [], _ :: _ -> false
    | _ :: rest, _ ->
        List.length haystack = List.length needle && haystack = needle
        || suffix rest needle
  in
  suffix path expected

let find_decl_in_group declarations field records =
  let field_key = normalized_name field in
  List.find_opt
    (fun (d : declaration) ->
      String.equal (normalized_name d.source_name) field_key
      && group_path_matches_records d.group_path records)
    declarations

let decl_of_operand declarations = function
  | OpIdentifier id -> find_decl declarations id
  | OpQualified (field, record) -> (
      match find_decl_in_group declarations field [ record ] with
      | Some d -> Some d
      | None -> find_decl declarations field)
  | OpQualifiedMulti (field, records) -> (
      match find_decl_in_group declarations field records with
      | Some d -> Some d
      | None -> find_decl declarations field)
  | OpArrayAccess (id, _indices) -> find_decl declarations id
  | OpQualifiedArray (field, record, _indices) -> (
      match find_decl_in_group declarations field [ record ] with
      | Some d -> Some d
      | None -> find_decl declarations field)
  | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ | OpDecimal _ -> None

let group_path_contains_records group_path records =
  let expected = List.map normalized_name records in
  let path = List.map normalized_name group_path in
  let rec starts_with haystack needle =
    match (haystack, needle) with
    | _, [] -> true
    | head :: rest, wanted :: wanted_rest ->
        String.equal head wanted && starts_with rest wanted_rest
    | [], _ :: _ -> false
  in
  let rec contains = function
    | [] -> expected = []
    | _ :: rest as current -> starts_with current expected || contains rest
  in
  expected <> [] && contains path

let declarations_under_group_operand declarations = function
  | OpIdentifier id -> (
      match find_decl declarations id with
      | Some _ -> []
      | None ->
          declarations
          |> List.filter (fun (d : declaration) ->
                 group_path_contains_records d.group_path [ id ]))
  | OpQualified (field, record) -> (
      match find_decl_in_group declarations field [ record ] with
      | Some _ -> []
      | None ->
          declarations
          |> List.filter (fun (d : declaration) ->
                 group_path_contains_records d.group_path [ record; field ]))
  | OpQualifiedMulti (field, records) -> (
      match find_decl_in_group declarations field records with
      | Some _ -> []
      | None ->
          let path = List.rev records @ [ field ] in
          declarations
          |> List.filter (fun (d : declaration) ->
                 group_path_contains_records d.group_path path))
  | OpArrayAccess _ | OpQualifiedArray _ | OpLiteral _ | OpInteger _ | OpBool _
  | OpFunctionCall _ | OpDecimal _ ->
      []

(* Saturated picture widths (X(max_int)X) must never reach an allocator:
   declaration validation refuses them with MIDNIGHT-TYPE-008, and every
   lowering-time zero-fill goes through this guard instead of a raw
   [String.make] on the counted width. *)
(* R2: an oversized width is a loud refusal, never a silent [""]:
   callers that lower already-diagnosed declarations use
   [zero_bytes_or_none] below (oversized -> [None], and declaration
   validation emits MIDNIGHT-TYPE-008), so no fake empty literal ever
   stands in for a zero-fill. *)
let safe_zero_bytes width =
  if width >= 0 && width <= Sys.max_string_length then String.make width '\000'
  else
    invalid_arg
      (Printf.sprintf
         "midnight: zero-fill width %d exceeds the maximum string length \
          %d; refused instead of silently returning an empty string"
         width Sys.max_string_length)

let zero_bytes_or_none width =
  if width >= 0 && width <= Sys.max_string_length then
    Some (safe_zero_bytes width)
  else None

let bytes_width compact_type =
  if String.length compact_type >= 7 && String.sub compact_type 0 6 = "Bytes<" then
    try
      let close_idx = String.index compact_type '>' in
      Some (int_of_string (String.sub compact_type 6 (close_idx - 6)))
    with _ -> None
  else
    None

let vector_element_type compact_type =
  let prefix = "Vector<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    Some
      (String.sub compact_type prefix_len
         (String.length compact_type - prefix_len - 1)
      |> String.trim)
  else None

let declaration_is_occurs (decl : declaration) = Option.is_some decl.occurs

let find_condition conditions name =
  List.find_opt (fun c -> String.equal c.condition_name name) conditions

let expression ?checked source compact =
  { source; compact; compact_checked = Option.value checked ~default:compact }

(* DEF-E-26: one escaper for Compact string-literal bodies. OCaml's
   String.escaped emits \ddd decimal and other escapes the Compact grammar
   does not define; Compact literals only need backslash, quote and control
   / non-ASCII bytes (hex) escaped. *)
let compact_string_escaped text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun ch ->
      let code = Char.code ch in
      if code < 32 || code > 126 then Buffer.add_string buf (Printf.sprintf "\\x%02x" code)
      else
        match ch with
        | '\\' -> Buffer.add_string buf "\\\\"
        | '"' -> Buffer.add_string buf "\\\""
        | ch -> Buffer.add_char buf ch)
    text;
  Buffer.contents buf

let literal_to_compact ?expected_type lit =
  match expected_type with
  | Some typ when String.length typ >= 5 && String.sub typ 0 5 = "Bytes" ->
      Printf.sprintf "pad(%s, \"%s\")"
        (try
           let open_idx = String.index typ '<' in
           let close_idx = String.index typ '>' in
           String.sub typ (open_idx + 1) (close_idx - open_idx - 1)
         with _ -> "32")
        (compact_string_escaped lit)
  | _ -> Printf.sprintf "\"%s\"" (compact_string_escaped lit)

let integer_literal_from_string s =
  try Some (int_of_string s) with _ -> None

(* DEF-E-07: an 88-level VALUE literal is compared against the condition
   field's full fixed width; render it at the field's Compact type (pad to
   the declared byte width, mirroring how MOVE pads string writes to the
   target width) so both comparison operands agree. *)
let condition_value_compact declarations (c : condition_binding) =
  match find_decl_by_compact declarations c.field_compact_name with
  | Some decl when bytes_width decl.value_type.compact_type <> None ->
      literal_to_compact ~expected_type:decl.value_type.compact_type
        c.condition_value
  | _ -> literal_to_compact c.condition_value

let normalized_intrinsic_name name =
  String.uppercase_ascii name |> String.map (function '_' -> '-' | ch -> ch)

let is_persistent_hash_name name =
  String.equal (normalized_intrinsic_name name) "PERSISTENT-HASH"

let is_identity_name name =
  String.equal (normalized_intrinsic_name name) "IDENTITY"

let is_slice_bytes_name name =
  match normalized_intrinsic_name name with
  | "SLICE-BYTESTRING" | "SLICE-BYTES" -> true
  | _ -> false

let slice_result_width = function
  | [ OpInteger _start; OpInteger width; _bytes ] when width >= 0 -> Some width
  | _ -> None

type value_kind =
  | KindBytes of int option
  | KindUint
  | KindField
  | KindBool
  | KindUnknown

type crypto_arg_policy = CryptoBytes

type crypto_function_signature =
  { crypto_result_type : string;
    crypto_result_kind : value_kind;
    crypto_arg_policies : crypto_arg_policy list }

let crypto_function_signature name =
  match normalized_intrinsic_name name with
  | "SHA-256" | "SHA2-256" | "SHA256" | "SHA3-256" | "BLAKE2B-256"
  | "KECCAK-256" ->
      Some
        { crypto_result_type = "Bytes<32>";
          crypto_result_kind = KindBytes (Some 32);
          crypto_arg_policies = [ CryptoBytes ] }
  | "BLAKE2B-224" ->
      Some
        { crypto_result_type = "Bytes<28>";
          crypto_result_kind = KindBytes (Some 28);
          crypto_arg_policies = [ CryptoBytes ] }
  | "VERIFY-ED25519" | "VERIFY-ED25519-SIGNATURE"
  | "VERIFY-ECDSA-SECP256K1" | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
  | "VERIFY-SCHNORR-SECP256K1" | "VERIFY-SCHNORR-SECP256K1-SIGNATURE" ->
      Some
        { crypto_result_type = "Boolean";
          crypto_result_kind = KindBool;
          crypto_arg_policies = [ CryptoBytes; CryptoBytes; CryptoBytes ] }
  | _ -> None

let indexed_access_type_of_decl (decl : declaration) =
  match decl.map_of with
  | Some map_decl -> compact_type_of_map_type map_decl.value_type
  | None ->
      (match vector_element_type decl.value_type.compact_type with
      | Some element_type -> element_type
      | None ->
          if (not (declaration_is_occurs decl))
             && Option.is_some (bytes_width decl.value_type.compact_type)
          then "Bytes<1>"
          else decl.value_type.compact_type)

let compact_type_of_indexed_operand declarations = function
  | OpArrayAccess (arr, _) -> (
      match find_decl declarations arr with
      | Some decl -> indexed_access_type_of_decl decl
      | None -> "Field")
  | OpQualifiedArray _ as op -> (
      match decl_of_operand declarations op with
      | Some decl -> indexed_access_type_of_decl decl
      | None -> "Field")
  | op -> (
      match decl_of_operand declarations op with
      | Some decl -> decl.value_type.compact_type
      | None -> "Field")

let function_type_arg_of_operand declarations = function
  | OpLiteral lit -> Printf.sprintf "Bytes<%d>" (String.length lit)
  | OpInteger _ -> "Uint<64>"
  | OpBool _ -> "Boolean"
  | op -> compact_type_of_indexed_operand declarations op

let figurative_low_values_identifier id =
  match String.uppercase_ascii id with
  | "LOW-VALUE" | "LOW-VALUES" -> true
  | _ -> false

let zero_bytes_for_type compact_type =
  match bytes_width compact_type with
  | Some width -> Some (Printf.sprintf "pad(%d, \"\")" width)
  | None -> None

let compact_of_function_call declarations fname args compact_args =
  let type_args = List.map (function_type_arg_of_operand declarations) args in
  if is_persistent_hash_name fname then
    match (compact_args, type_args) with
    | [ arg ], [ typ ] -> Printf.sprintf "persistentHash<%s>(%s)" typ arg
    | _ ->
        Printf.sprintf "persistentHash<[%s]>([%s])"
          (String.concat ", " type_args)
          (String.concat ", " compact_args)
  else if is_identity_name fname then
    match (compact_args, type_args) with
    | [ arg ], [ typ ] -> Printf.sprintf "identity<%s>(%s)" typ arg
    | _ ->
        Printf.sprintf "identity<[%s]>([%s])"
          (String.concat ", " type_args)
          (String.concat ", " compact_args)
  else if is_slice_bytes_name fname then
    match (args, compact_args) with
    | [ OpInteger start; OpInteger width; _ ], [ _; _; bytes_arg ]
      when start >= 0 && width >= 0 ->
        Printf.sprintf "slice<%d>(%s, %d)" width bytes_arg start
    | _ ->
        Printf.sprintf "%s(%s)" (compact_name_of_identifier fname)
          (String.concat ", " compact_args)
  else
    Printf.sprintf "%s(%s)" (compact_name_of_identifier fname)
      (String.concat ", " compact_args)

let rec compact_of_operand declarations = function
  | OpIdentifier id -> (
      match find_decl declarations id with
      | Some d -> d.compact_name
      | None -> compact_name_of_identifier id)
  | OpQualified (field, record) -> (
      match find_decl_in_group declarations field [ record ] with
      | Some d -> d.compact_name
      | None -> compact_name_of_identifier field)
  | OpQualifiedMulti (field, records) -> (
      match find_decl_in_group declarations field records with
      | Some d -> d.compact_name
      | None -> compact_name_of_identifier field)
  | OpLiteral lit -> literal_to_compact lit
  | OpInteger n -> string_of_int n
  | OpDecimal (v, s) -> Cabol_common.Ast_pp.decimal_literal_text v s
  | OpBool b -> if b then "true" else "false"
  | OpArrayAccess (arr, indices) -> (
      match find_decl declarations arr with
      | Some { map_of = Some _; compact_name; _ } ->
          let key =
            match indices with
            | [ key ] -> compact_of_operand declarations key
            | _ ->
                String.concat ", "
                  (List.map (compact_of_operand declarations) indices)
          in
          Printf.sprintf "%s.lookup(%s)" compact_name key
      | Some { compact_name; _ } ->
          Printf.sprintf "%s[%s]" compact_name
            (String.concat "]["
               (List.map (compact_of_operand declarations) indices))
      | _ ->
          Printf.sprintf "%s[%s]" (compact_name_of_identifier arr)
            (String.concat "][" (List.map (compact_of_operand declarations) indices)))
  | OpQualifiedArray (field, record, indices) ->
      let base =
        match find_decl_in_group declarations field [ record ] with
        | Some d -> d.compact_name
        | None -> compact_name_of_identifier field
      in
      Printf.sprintf "%s[%s]" base
        (String.concat "][" (List.map (compact_of_operand declarations) indices))
  | OpFunctionCall (fname, args) ->
      let compact_args = List.map (compact_of_operand declarations) args in
      compact_of_function_call declarations fname args compact_args

let identity_result_type declarations = function
  | [ arg ] -> Some (function_type_arg_of_operand declarations arg)
  | _ -> None

let compact_type_of_operand declarations = function
  | OpArrayAccess _ | OpQualifiedArray _ as op ->
      compact_type_of_indexed_operand declarations op
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ as op -> (
      match decl_of_operand declarations op with
      | Some d -> d.value_type.compact_type
      | None -> "Field")
  | OpLiteral lit -> Printf.sprintf "Bytes<%d>" (String.length lit)
  | OpInteger _ | OpDecimal _ -> "Uint<64>"
  | OpBool _ -> "Boolean"
  | OpFunctionCall (fname, args) ->
      if is_persistent_hash_name fname then "Bytes<32>"
      else if is_slice_bytes_name fname then
        match slice_result_width args with
        | Some width -> Printf.sprintf "Bytes<%d>" width
        | None -> "Bytes"
      else
        match crypto_function_signature fname with
        | Some signature -> signature.crypto_result_type
        | None -> (
            if is_identity_name fname then
              match identity_result_type declarations args with
              | Some typ -> typ
              | None -> "Field"
            else
              match normalized_intrinsic_name fname with
              | "DATA-CONSTR-TAG" | "DATA-CONSTR-FIELD-INT" -> "Uint<64>"
              | "DATA-CONSTR-FIELD-BYTES" -> "Bytes<32>"
              | "DATA-CONSTR-FIELD-DATA" -> "Field"
              | _ -> "Field")

let expression_of_operand declarations op =
  expression
    (Cabol_common.Ast_pp.show_operand op)
    (compact_of_operand declarations op)

let expression_of_operand_with_type declarations expected_type op =
  match op with
  | OpLiteral lit ->
      expression
        (Cabol_common.Ast_pp.show_operand op)
        (literal_to_compact ~expected_type lit)
  | OpIdentifier id when figurative_low_values_identifier id -> (
      match zero_bytes_for_type expected_type with
      | Some compact ->
          expression (Cabol_common.Ast_pp.show_operand op) compact
      | None -> expression_of_operand declarations op)
  | _ -> expression_of_operand declarations op

let map_lookup_expression compact_name key_expr =
  expression
    (Printf.sprintf "%s(%s)" compact_name key_expr.source)
    (Printf.sprintf "%s.lookup(%s)" compact_name key_expr.compact)

let target_allows_dynamic_source declarations = function
  | OpArrayAccess (name, _) -> (
      match find_decl declarations name with
      | Some { map_of = Some _; _ } -> true
      | _ -> false)
  | OpQualifiedArray _ -> false
  | _ -> true

(* DIVIDE fail-closed (CURRENT-LIMITATIONS §8 finding ii, 2026-10-02):
   Compact 0.23 (pinned compactc 0.31.1, language 0.23.0) has NO `/`
   operator — compactc rejects it with a parse error whose
   expected-token list is [|| && == != as + - * [ . ? = += -= < <= >=
   > ( {] — and NO division stdlib call (div/divide/quotient/remainder/
   mod/udiv all unbound). Rendering `/` would be unparseable output,
   so emission refuses LOUDLY with the named reason instead, mirroring
   the direct route's range-policy-not-pinned:divide honesty shape.
   Constant divides never reach here: the static paths fold them to
   literals first. (A witness-and-constrain gadget is expressible in
   principle but needs pinned divide semantics + controller approval —
   proposed in the lane dossier, NOT implemented.) *)
let divide_not_expressible =
  "MIDNIGHT-ARITH-002: DIVIDE is not expressible in Compact 0.23 \
   (reason compact-binary-op-uint-arithmetic-not-expressible:divide): \
   the pinned toolchain (compactc 0.31.1, language 0.23.0) has no `/` \
   operator and no division stdlib call. Rewrite the computation to \
   avoid division."

let rec compact_of_arithmetic_expr declarations = function
  | AEOperand op -> compact_of_operand declarations op
  | AEBinary (left, op, right) ->
      let op =
        match op with
        | Add -> "+"
        | Subtract -> "-"
        | Multiply -> "*"
        | Divide -> failwith divide_not_expressible
      in
      Printf.sprintf "(%s %s %s)"
        (compact_of_arithmetic_expr declarations left.node)
        op
        (compact_of_arithmetic_expr declarations right.node)
  | AELengthOf id -> Printf.sprintf "%s.length" (compact_name_of_identifier id)

let comparison_to_compact = function
  | Equal -> "=="
  | NotEqual -> "!="
  | LessThan -> "<"
  | NotLessThan -> ">="
  | GreaterThan -> ">"
  | NotGreaterThan -> "<="

let rec compact_of_condition declarations conditions = function
  | CondCompare (left, op, right) ->
      Printf.sprintf "%s %s %s"
        (compact_of_arithmetic_expr declarations left.node)
        (comparison_to_compact op)
        (compact_of_arithmetic_expr declarations right.node)
  | CondIdentifier (id, _qualifier) -> (
      match find_condition conditions id with
      | Some c -> (
          match integer_literal_from_string c.condition_value with
          | Some n -> Printf.sprintf "%s == %d" c.field_compact_name n
          | None ->
              Printf.sprintf "%s == %s" c.field_compact_name
                (condition_value_compact declarations c))
      | None -> compact_name_of_identifier id)
  | CondQualified (cond_name, _field, _record) -> (
      match find_condition conditions cond_name with
      | Some c -> (
          match integer_literal_from_string c.condition_value with
          | Some n -> Printf.sprintf "%s == %d" c.field_compact_name n
          | None ->
              Printf.sprintf "%s == %s" c.field_compact_name
                (condition_value_compact declarations c))
      | None -> compact_name_of_identifier cond_name)
  | CondContains (list, item) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
        (compact_name_of_identifier item)
  | CondContainsOp (list, op) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
        (compact_of_operand declarations op)
  | CondIn (op, arr) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier arr)
        (compact_of_operand declarations op)
  | CondNot c -> Printf.sprintf "!(%s)" (compact_of_condition declarations conditions c.node)
  | CondAnd (a, b) ->
      Printf.sprintf "(%s && %s)"
        (compact_of_condition declarations conditions a.node)
        (compact_of_condition declarations conditions b.node)
  | CondOr (a, b) ->
      Printf.sprintf "(%s || %s)"
        (compact_of_condition declarations conditions a.node)
        (compact_of_condition declarations conditions b.node)
  | CondTrue -> "true"
  | CondFalse -> "false"

let expression_of_condition declarations conditions cond =
  expression
    (Cabol_common.Ast_pp.show_condition cond)
    (compact_of_condition declarations conditions cond)

let diagnostic severity loc code message = { severity; code; message; loc }

let arithmetic_size_handler_diagnostic loc construct =
  diagnostic Error loc "MIDNIGHT-ARITH-001"
    (Printf.sprintf
       "%s SIZE ERROR / NOT ON SIZE ERROR handlers are not supported under MIDNIGHT-ZKIR-V1. Use explicit checked conditions with REJECT-TRANSACTION CODE or a handler-free arithmetic statement."
       construct)

let map_iteration_diagnostic loc map_name =
  diagnostic Error loc "MIDNIGHT-MAP-004"
    (Printf.sprintf
       "PERFORM VARYING ... IN %s is not supported under MIDNIGHT-ZKIR-V1. The current Compact target supports MAP-OF lookup by explicit key, plus disclosed ledger inserts, but CABOL has not specified a bounded, deterministic map entry materialization model for circuit iteration; pass an explicit key and use %s(KEY) instead."
       map_name map_name)

let map_iteration_not_map_diagnostic loc map_name =
  diagnostic Error loc "MIDNIGHT-MAP-004"
    (Printf.sprintf
       "PERFORM VARYING ... IN %s under MIDNIGHT-ZKIR-V1 requires %s to be declared as a ledger MAP-OF item."
       map_name map_name)

let cardano_only_diagnostic loc construct =
  diagnostic Error loc "MIDNIGHT-TARGET-001"
    (Printf.sprintf
       "%s is Cardano/UPLC-only source and is not valid under MIDNIGHT-ZKIR-V1. Use Midnight entry-point logic, REJECT-TRANSACTION CODE, and explicit disclosure instead."
       construct)

let cardano_asset_inspect_diagnostic loc asset_id =
  diagnostic Error loc "MIDNIGHT-TARGET-001"
    (Printf.sprintf
       "INSPECT ... FOR ANY ASSET OF %s reads Cardano txInfo.mint and is not valid under MIDNIGHT-ZKIR-V1. Pass explicit Midnight entry-point data or use ledger MAP-OF lookups instead."
       asset_id)

let midnight_size_error loc name width actual exact =
  let shape =
    if exact then
      Printf.sprintf "requires exactly %d bytes" width
    else Printf.sprintf "is fixed at %d bytes" width
  in
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "%s %s, but the supplied literal has %d bytes. MIDNIGHT-ZKIR-V1 does not silently truncate fixed-width values."
       name shape actual)

let validate_literal_width loc (decl : declaration) lit =
  match bytes_width decl.value_type.compact_type with
  | None -> []
  | Some width ->
      let actual = String.length lit in
      let exact = decl.value_type.usage = Some OctetVector in
      if actual > width || (exact && actual <> width) then
        [ midnight_size_error loc decl.source_name width actual exact ]
      else []

let is_get_local_witness_name name =
  String.equal (normalized_intrinsic_name name) "GET-LOCAL-WITNESS"

let data_constr_function_kind name =
  match normalized_intrinsic_name name with
  | "DATA-CONSTR-TAG" | "DATA-CONSTR-FIELD-INT" -> Some KindUint
  | "DATA-CONSTR-FIELD-BYTES" -> Some (KindBytes None)
  | "DATA-CONSTR-FIELD-DATA" -> Some KindField
  | _ -> None

let kind_of_compact_type compact_type =
  if String.length compact_type >= 7 && String.sub compact_type 0 6 = "Bytes<" then
    KindBytes (bytes_width compact_type)
  else if String.length compact_type >= 5 && String.sub compact_type 0 5 = "Uint<" then
    KindUint
  else if compact_type = "Field" then KindField
  else if compact_type = "Boolean" then KindBool
  else KindUnknown

let kind_of_map_type = function
  | MapBytestring -> KindBytes (Some 32)
  | MapInteger -> KindUint
  | MapData -> KindField

let kind_of_operand declarations op =
  match op with
  | OpIdentifier id -> (
      match find_decl declarations id with
      | Some decl -> kind_of_compact_type decl.value_type.compact_type
      | None when figurative_low_values_identifier id -> KindBytes None
      | None -> KindUnknown)
  | OpArrayAccess (id, _) -> (
      match find_decl declarations id with
      | Some { map_of = Some map_decl; _ } -> kind_of_map_type map_decl.value_type
      | Some decl -> kind_of_compact_type (indexed_access_type_of_decl decl)
      | None -> KindUnknown)
  | OpQualified _ | OpQualifiedMulti _
  | OpQualifiedArray _ as op -> (
      match decl_of_operand declarations op with
      | Some decl ->
          kind_of_compact_type
            (match op with
            | OpQualifiedArray _ -> indexed_access_type_of_decl decl
            | _ -> decl.value_type.compact_type)
      | None -> KindUnknown)
  | OpLiteral lit -> KindBytes (Some (String.length lit))
  | OpInteger _ | OpDecimal _ -> KindUint
  | OpBool _ -> KindBool
  | OpFunctionCall (fname, _args) when is_persistent_hash_name fname ->
      KindBytes (Some 32)
  | OpFunctionCall (fname, args) when is_slice_bytes_name fname ->
      KindBytes (slice_result_width args)
  | OpFunctionCall (fname, args) -> (
      match crypto_function_signature fname with
      | Some signature -> signature.crypto_result_kind
      | None -> (
          if is_identity_name fname then
            match identity_result_type declarations args with
            | Some typ -> kind_of_compact_type typ
            | None -> KindUnknown
          else
            match data_constr_function_kind fname with
            | Some kind -> kind
            | None -> KindUnknown))

let string_of_kind = function
  | KindBytes None -> "Bytes"
  | KindBytes (Some n) -> Printf.sprintf "Bytes<%d>" n
  | KindUint -> "Uint"
  | KindField -> "Field"
  | KindBool -> "Boolean"
  | KindUnknown -> "unknown"

let crypto_function_arity_diagnostic loc fname expected actual =
  diagnostic Error loc "MIDNIGHT-INTRINSIC-002"
    (Printf.sprintf
       "FUNCTION %s expects %d argument%s under MIDNIGHT-ZKIR-V1, but got %d."
       (normalized_intrinsic_name fname)
       expected
       (if expected = 1 then "" else "s")
       actual)

let crypto_function_argument_diagnostic loc fname index expected actual =
  diagnostic Error loc "MIDNIGHT-INTRINSIC-002"
    (Printf.sprintf
       "FUNCTION %s argument %d must be %s under MIDNIGHT-ZKIR-V1, but found %s."
       (normalized_intrinsic_name fname)
       index expected (string_of_kind actual))

let slice_function_bounds_diagnostic loc fname start width source_width =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "FUNCTION %s selects %d bytes starting at offset %d, but the source is only %d bytes. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       (normalized_intrinsic_name fname)
       width start source_width)

let crypto_function_target_diagnostic loc fname result_type (decl : declaration) =
  diagnostic Error loc "MIDNIGHT-TYPE-001"
    (Printf.sprintf
       "FUNCTION %s returns %s, but %s has Compact type %s."
       (normalized_intrinsic_name fname)
       result_type decl.source_name decl.value_type.compact_type)

let crypto_policy_expected_type = function CryptoBytes -> "bytes"

let crypto_policy_accepts_kind policy kind =
  match (policy, kind) with CryptoBytes, KindBytes _ -> true | _ -> false

let validate_crypto_function_call declarations loc fname args =
  match crypto_function_signature fname with
  | None -> []
  | Some signature ->
      let expected = List.length signature.crypto_arg_policies in
      let actual = List.length args in
      if expected <> actual then
        [ crypto_function_arity_diagnostic loc fname expected actual ]
      else
        List.mapi
          (fun index (policy, arg) ->
            let kind = kind_of_operand declarations arg in
            if crypto_policy_accepts_kind policy kind then []
            else
              [
                crypto_function_argument_diagnostic loc fname (index + 1)
                  (crypto_policy_expected_type policy)
                  kind;
              ])
          (List.combine signature.crypto_arg_policies args)
        |> List.concat

let validate_slice_function_call declarations loc fname args =
  if not (is_slice_bytes_name fname) then []
  else if List.length args <> 3 then
    [ crypto_function_arity_diagnostic loc fname 3 (List.length args) ]
  else
    match args with
    | [ start_arg; width_arg; bytes_arg ] ->
        let start_diags =
          match start_arg with
          | OpInteger start when start >= 0 -> []
          | _ ->
              [
                crypto_function_argument_diagnostic loc fname 1
                  "a non-negative integer literal"
                  (kind_of_operand declarations start_arg);
              ]
        in
        let width_diags =
          match width_arg with
          | OpInteger width when width >= 0 -> []
          | _ ->
              [
                crypto_function_argument_diagnostic loc fname 2
                  "a non-negative integer literal"
                  (kind_of_operand declarations width_arg);
              ]
        in
        let bytes_kind = kind_of_operand declarations bytes_arg in
        let bytes_diags =
          match bytes_kind with
          | KindBytes _ -> []
          | _ ->
              [
                crypto_function_argument_diagnostic loc fname 3 "bytes"
                  bytes_kind;
              ]
        in
        let bounds_diags =
          match (start_arg, width_arg, bytes_kind) with
          | OpInteger start, OpInteger width, KindBytes (Some source_width)
            when start >= 0 && width >= 0 && start + width > source_width ->
              [ slice_function_bounds_diagnostic loc fname start width source_width ]
          | _ -> []
        in
        start_diags @ width_diags @ bytes_diags @ bounds_diags
    | _ -> []

let assignment_type_diagnostic loc (decl : declaration) source_kind =
  diagnostic Error loc "MIDNIGHT-TYPE-002"
    (Printf.sprintf
       "Cannot assign %s source to %s, which has Compact type %s."
       (string_of_kind source_kind) decl.source_name decl.value_type.compact_type)

let string_source_type_diagnostic loc op source_kind =
  diagnostic Error loc "MIDNIGHT-TYPE-002"
    (Printf.sprintf
       "STRING source %s must be fixed-width bytes under MIDNIGHT-ZKIR-V1, but found %s."
       (Cabol_common.Ast_pp.show_operand op)
       (string_of_kind source_kind))

let string_target_type_diagnostic loc target_name target_type =
  diagnostic Error loc "MIDNIGHT-TYPE-002"
    (Printf.sprintf
       "STRING target %s must be fixed-width bytes under MIDNIGHT-ZKIR-V1, but has Compact type %s."
       target_name target_type)

let validate_assignment_kind loc target_decl source_kind =
  match target_decl with
  | None -> []
  | Some decl -> (
      let target_kind = kind_of_compact_type decl.value_type.compact_type in
      match (target_kind, source_kind) with
      | _, KindUnknown -> []
      | KindBytes _, KindBytes _ -> []
      | KindUint, KindUint -> []
      | KindField, (KindField | KindUint) -> []
      | KindBool, KindBool -> []
      | KindBytes _, (KindUint | KindField | KindBool)
      | KindUint, (KindBytes _ | KindField | KindBool)
      | KindField, (KindBytes _ | KindBool)
      | KindBool, (KindBytes _ | KindUint | KindField) ->
          [ assignment_type_diagnostic loc decl source_kind ]
      | KindUnknown, _ -> [])

let validate_assignment_type declarations loc target_decl source =
  validate_assignment_kind loc target_decl (kind_of_operand declarations source)

let arithmetic_result_kind left right =
  match (left, right) with
  | KindUnknown, _ | _, KindUnknown -> KindUnknown
  | KindBool, _ | _, KindBool -> KindUnknown
  | KindBytes _, _ | _, KindBytes _ -> KindUnknown
  | KindField, KindField -> KindField
  | KindUint, KindUint -> KindUint
  | KindField, KindUint | KindUint, KindField -> KindField

let rec kind_of_arithmetic_expr declarations expr =
  match expr.node with
  | AEOperand op -> kind_of_operand declarations op
  | AEBinary (left, _op, right) ->
      arithmetic_result_kind
        (kind_of_arithmetic_expr declarations left)
        (kind_of_arithmetic_expr declarations right)
  | AELengthOf _ -> KindUint

(* R7-FOLLOWUP-2: compactc 0.31.1 range inference widens Uint [+] and [*]
   past any ascribed Uint type (verified: [+] infers Uint<0..2^65-1>,
   [*] Uint<0..2^128-1>), while [-] infers narrowly and aborts at
   runtime on underflow (verified via generated-TS assert), so only
   [+] and [*] need the checked cast. Field arithmetic never widens
   and must never be cast to Uint (that would abort on large fields).
   Returns (plain_compact, checked_compact); the plain rendering feeds
   plan/exec unchanged, the checked one feeds the .compact file. *)
let uint_widening_op = function "+" | "*" -> true | _ -> false

(* Wrap a parenthesized "(<l> <op> <r>)" inner rendering with the checked
   cast when the op widens ([+]/[*]) and the result is Uint. [inner] is
   built from the parts' checked renderings by the caller. *)
let maybe_wrap_checked op_c result_kind inner =
  match (uint_widening_op op_c, result_kind) with
  | true, KindUint -> Printf.sprintf "(%s as Uint<64>)" inner
  | _ -> inner

let arithmetic_operand_type_diagnostic loc kind =
  diagnostic Error loc "MIDNIGHT-TYPE-003"
    (Printf.sprintf
       "Arithmetic expressions under MIDNIGHT-ZKIR-V1 require numeric operands, but found %s."
       (string_of_kind kind))

let validate_arithmetic_operand_kind loc kind =
  match kind with
  | KindBytes _ | KindBool -> [ arithmetic_operand_type_diagnostic loc kind ]
  | KindUint | KindField | KindUnknown -> []

let rec validate_arithmetic_kinds declarations loc expr =
  match expr.node with
  | AEOperand op ->
      validate_arithmetic_operand_kind loc (kind_of_operand declarations op)
  | AEBinary (left, _op, right) ->
      validate_arithmetic_kinds declarations loc left
      @ validate_arithmetic_kinds declarations loc right
  | AELengthOf _ -> []

let persistent_hash_arity_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-INTRINSIC-001"
    "FUNCTION PERSISTENT-HASH requires at least one argument under MIDNIGHT-ZKIR-V1."

let persistent_hash_call_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-INTRINSIC-001"
    "PERSISTENT-HASH is a deterministic intrinsic; use FUNCTION PERSISTENT-HASH(...) instead of CALL \"PERSISTENT-HASH\"."

let witness_implicit_output_diagnostic loc target =
  diagnostic Error loc "MIDNIGHT-WITNESS-002"
    (Printf.sprintf
       "%s uses USING as an implicit output parameter. Under MIDNIGHT-ZKIR-V1 witness fetches must use RETURNING so private data flow is visible to the privacy checker."
       target)

let data_constr_call_diagnostic loc target message =
  diagnostic Error loc "MIDNIGHT-DATA-CONSTR-001"
    (Printf.sprintf "%s: %s" target message)

let data_constr_call_diagnostics loc target using_params returning =
  let require_returning =
    match returning with
    | Some _ -> []
    | None ->
        [
          data_constr_call_diagnostic loc target
            "requires a RETURNING target under MIDNIGHT-ZKIR-V1";
        ]
  in
  match normalized_intrinsic_name target with
  | "DATA-CONSTR-TAG" ->
      let arity_diags =
        if List.length using_params = 1 then []
        else
          [
            data_constr_call_diagnostic loc target
              "requires exactly one data argument";
          ]
      in
      require_returning @ arity_diags
  | "DATA-CONSTR-FIELD-INT" | "DATA-CONSTR-FIELD-BYTES"
  | "DATA-CONSTR-FIELD-DATA" ->
      let arity_diags =
        if List.length using_params = 2 then []
        else
          [
            data_constr_call_diagnostic loc target
              "requires a data argument and an integer literal field index";
          ]
      in
      let index_diags =
        match using_params with
        | [ _; OpInteger n ] when n >= 0 -> []
        | [ _; OpInteger _ ] ->
            [
              data_constr_call_diagnostic loc target
                "field index must be non-negative";
            ]
        | [ _; _ ] ->
            [
              data_constr_call_diagnostic loc target
                "field index must be an integer literal";
            ]
        | _ -> []
      in
      require_returning @ arity_diags @ index_diags
  | _ -> []

let map_lookup_diagnostic loc map_name message =
  diagnostic Error loc "MIDNIGHT-MAP-001"
    (Printf.sprintf "%s lookup: %s" map_name message)

let map_assignment_diagnostic loc map_name =
  diagnostic Error loc "MIDNIGHT-MAP-002"
    (Printf.sprintf
       "Assignment to %s(KEY) under MIDNIGHT-ZKIR-V1 requires a ledger MAP-OF target, exactly one key operand, a compatible value type, and WITH DISCLOSURE."
       map_name)

let map_arithmetic_diagnostic loc map_name =
  diagnostic Error loc "MIDNIGHT-MAP-002"
    (Printf.sprintf
       "Arithmetic update to %s(KEY) under MIDNIGHT-ZKIR-V1 requires a ledger MAP-OF ... TO INTEGER target, exactly one key operand, a numeric source, and WITH DISCLOSURE."
       map_name)

let map_assignment_value_diagnostic loc map_name expected actual =
  diagnostic Error loc "MIDNIGHT-TYPE-002"
    (Printf.sprintf
       "Assignment to %s(KEY) requires a %s value, but found %s."
       map_name (string_of_kind expected) (string_of_kind actual))

let map_storage_diagnostic loc map_name storage =
  diagnostic Error loc "MIDNIGHT-MAP-003"
    (Printf.sprintf
       "MAP-OF %s is currently supported only in LEDGER-STORAGE or LINKAGE SECTION under MIDNIGHT-ZKIR-V1, but %s is %s storage."
       map_name map_name (storage_to_string storage))

let map_iteration_diagnostics declarations loc map_name =
  match find_decl declarations map_name with
  | Some { map_of = Some _; storage = (Ledger | Linkage); _ } ->
      [ map_iteration_diagnostic loc map_name ]
  | Some { map_of = Some _; storage; _ } ->
      [ map_storage_diagnostic loc map_name storage ]
  | Some { map_of = None; _ } | None ->
      [ map_iteration_not_map_diagnostic loc map_name ]

let map_type_name = function
  | MapBytestring -> "BYTESTRING"
  | MapInteger -> "INTEGER"
  | MapData -> "DATA"

let map_lookup_diagnostics declarations loc map_name indices =
  match find_decl declarations map_name with
  | Some { map_of = Some map_decl; _ } ->
      let arity_diags =
        match indices with
        | [ _ ] -> []
        | _ ->
            [
              map_lookup_diagnostic loc map_name
                "MAP-OF lookup requires exactly one key operand";
            ]
      in
      let key_diags =
        match indices with
        | [ key ] ->
            let expected = kind_of_map_type map_decl.key_type in
            let actual = kind_of_operand declarations key in
            if actual = KindUnknown || actual = expected then []
            else
              [
                map_lookup_diagnostic loc map_name
                  (Printf.sprintf "key must be %s / %s, but found %s"
                     (map_type_name map_decl.key_type)
                     (compact_type_of_map_type map_decl.key_type)
                     (string_of_kind actual));
              ]
        | _ -> []
      in
      arity_diags @ key_diags
  | _ -> []

let map_value_assignment_diagnostics declarations loc map_name
    (map_decl : map_decl) source =
  let expected = kind_of_map_type map_decl.value_type in
  let actual = kind_of_operand declarations source in
  if actual = KindUnknown || actual = expected then []
  else [ map_assignment_value_diagnostic loc map_name expected actual ]

let map_assignment_diagnostics declarations loc target source =
  match target with
  | OpArrayAccess (map_name, indices) -> (
      match find_decl declarations map_name with
      | Some { map_of = Some map_decl; storage = Ledger; _ } ->
          map_lookup_diagnostics declarations loc map_name indices
          @ map_value_assignment_diagnostics declarations loc map_name map_decl
              source
      | Some { map_of = Some _; _ } -> [ map_assignment_diagnostic loc map_name ]
      | _ -> [])
  | _ -> []

let map_arithmetic_target_diagnostics declarations loc disclosure = function
  | OpArrayAccess (map_name, _) -> (
      match find_decl declarations map_name with
      | Some { map_of = Some map_decl; storage = Ledger; _ } ->
          if not disclosure || map_decl.value_type <> MapInteger then
            [ map_arithmetic_diagnostic loc map_name ]
          else []
      | Some { map_of = Some _; _ } -> [ map_arithmetic_diagnostic loc map_name ]
      | _ -> [])
  | _ -> []

let rec validate_operand_intrinsics declarations loc = function
  | OpFunctionCall (fname, args) ->
      let current =
        if is_persistent_hash_name fname && args = [] then
          [ persistent_hash_arity_diagnostic loc ]
        else if is_identity_name fname && List.length args <> 1 then
          [ crypto_function_arity_diagnostic loc fname 1 (List.length args) ]
        else if is_slice_bytes_name fname then
          validate_slice_function_call declarations loc fname args
        else validate_crypto_function_call declarations loc fname args
      in
      current @ List.concat_map (validate_operand_intrinsics declarations loc) args
  | OpArrayAccess (_id, indices) ->
      List.concat_map (validate_operand_intrinsics declarations loc) indices
  | OpQualifiedArray (_id, _record, indices) ->
      List.concat_map (validate_operand_intrinsics declarations loc) indices
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      []

let rec validate_operand_maps declarations loc = function
  | OpArrayAccess (id, indices) ->
      map_lookup_diagnostics declarations loc id indices
      @ List.concat_map (validate_operand_maps declarations loc) indices
  | OpQualifiedArray (_id, _record, indices) ->
      List.concat_map (validate_operand_maps declarations loc) indices
  | OpFunctionCall (_fname, args) ->
      List.concat_map (validate_operand_maps declarations loc) args
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      []

let rec validate_arithmetic_intrinsics declarations expr =
  match expr.node with
  | AEOperand op -> validate_operand_intrinsics declarations expr.loc op
  | AEBinary (left, _op, right) ->
      validate_arithmetic_intrinsics declarations left
      @ validate_arithmetic_intrinsics declarations right
  | AELengthOf _ -> []

let rec validate_arithmetic_maps declarations expr =
  match expr.node with
  | AEOperand op -> validate_operand_maps declarations expr.loc op
  | AEBinary (left, _op, right) ->
      validate_arithmetic_maps declarations left
      @ validate_arithmetic_maps declarations right
  | AELengthOf _ -> []

let rec validate_condition_intrinsics declarations condition =
  match condition.node with
  | CondCompare (left, _op, right) ->
      validate_arithmetic_intrinsics declarations left
      @ validate_arithmetic_intrinsics declarations right
  | CondContainsOp (_list, op) ->
      validate_operand_intrinsics declarations condition.loc op
  | CondIn (op, _arr) -> validate_operand_intrinsics declarations condition.loc op
  | CondNot c -> validate_condition_intrinsics declarations c
  | CondAnd (a, b) | CondOr (a, b) ->
      validate_condition_intrinsics declarations a
      @ validate_condition_intrinsics declarations b
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse ->
      []

let rec validate_condition_maps declarations condition =
  match condition.node with
  | CondCompare (left, _op, right) ->
      validate_arithmetic_maps declarations left
      @ validate_arithmetic_maps declarations right
  | CondContainsOp (_list, op) ->
      validate_operand_maps declarations condition.loc op
  | CondIn (op, _arr) -> validate_operand_maps declarations condition.loc op
  | CondNot c -> validate_condition_maps declarations c
  | CondAnd (a, b) | CondOr (a, b) ->
      validate_condition_maps declarations a
      @ validate_condition_maps declarations b
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse ->
      []

let validate_assignment_source declarations loc target_decl source =
  let map_diags = validate_operand_maps declarations loc source in
  match source with
  | OpLiteral lit -> (
      let type_diags = validate_assignment_type declarations loc target_decl source in
      match target_decl with
      | Some decl -> map_diags @ type_diags @ validate_literal_width loc decl lit
      | None -> map_diags @ type_diags)
  | OpFunctionCall (fname, _args) when is_persistent_hash_name fname ->
      map_diags
      @ (match target_decl with
      | Some decl when decl.value_type.compact_type <> "Bytes<32>" ->
          [
            diagnostic Error loc "MIDNIGHT-TYPE-001"
              (Printf.sprintf
                 "FUNCTION PERSISTENT-HASH returns Bytes<32>, but %s has Compact type %s."
                 decl.source_name decl.value_type.compact_type);
          ]
      | _ -> [])
  | OpFunctionCall (fname, args) -> (
      match identity_result_type declarations args with
      | Some result_type when is_identity_name fname ->
          map_diags
          @ (match target_decl with
          | Some decl when decl.value_type.compact_type <> result_type ->
              [
                diagnostic Error loc "MIDNIGHT-TYPE-001"
                  (Printf.sprintf
                     "FUNCTION IDENTITY returns %s, but %s has Compact type %s."
                     result_type decl.source_name decl.value_type.compact_type);
              ]
          | _ -> [])
      | _ -> (
          match crypto_function_signature fname with
          | Some signature ->
              map_diags
              @ (match target_decl with
                | Some decl
                  when decl.value_type.compact_type
                       <> signature.crypto_result_type ->
                    [
                      crypto_function_target_diagnostic loc fname
                        signature.crypto_result_type decl;
                    ]
                | _ -> [])
          | None ->
              if is_slice_bytes_name fname then
                map_diags
                @ (match (target_decl, slice_result_width args) with
                  | Some decl, Some width ->
                      let result_type = Printf.sprintf "Bytes<%d>" width in
                      if decl.value_type.compact_type = result_type then []
                      else
                        [
                          crypto_function_target_diagnostic loc fname
                            result_type decl;
                        ]
                  | _ ->
                      validate_assignment_type declarations loc target_decl
                        source)
              else
                map_diags
                @ validate_assignment_type declarations loc target_decl source))
  | _ -> map_diags @ validate_assignment_type declarations loc target_decl source

let validate_declaration_initializers declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match decl.value with
       | Some source ->
           Some
             (validate_assignment_source declarations decl.loc (Some decl) source)
       | _ -> None)
  |> List.concat

let normalized_picture pic =
  pic |> String.uppercase_ascii |> String.to_seq
  |> Seq.filter (fun ch -> ch <> ' ')
  |> String.of_seq

let byte_vector_picture pic =
  let pic = normalized_picture pic in
  if String.equal pic "X" then true
  else
    let len = String.length pic in
    if len < 4 || pic.[0] <> 'X' || pic.[1] <> '(' || pic.[len - 1] <> ')'
    then false
    else
      let width = String.sub pic 2 (len - 3) in
      match int_of_string_opt width with
      | Some n -> n > 0
      | None -> false

let field_scalar_picture pic = String.equal (normalized_picture pic) "9(78)"

let byte_vector_usage_diagnostic loc (decl : declaration) =
  diagnostic Error loc "MIDNIGHT-TYPE-005"
    (Printf.sprintf
       "OCTET-VECTOR usage for %s requires PIC X(N) under MIDNIGHT-ZKIR-V1. Use OCTET-VECTOR LENGTH N sugar or PIC X(N) USAGE IS OCTET-VECTOR."
       decl.source_name)

let field_scalar_usage_diagnostic loc (decl : declaration) =
  diagnostic Error loc "MIDNIGHT-TYPE-004"
    (Printf.sprintf
       "COMPUTATIONAL-X / ZK-FIELD-ELEMENT usage for %s requires PIC 9(78) under MIDNIGHT-ZKIR-V1. Use ZK-FIELD-ELEMENT sugar, PIC 9(78) USAGE IS COMPUTATIONAL-X, or PIC 9(78) USAGE IS ZK-FIELD-ELEMENT."
       decl.source_name)

let boolean_usage_diagnostic loc (decl : declaration) usage =
  diagnostic Error loc "MIDNIGHT-TYPE-006"
    (Printf.sprintf
       "PIC BOOLEAN for %s is a Midnight Boolean source type and does not accept explicit USAGE IS %s under MIDNIGHT-ZKIR-V1. Remove the USAGE clause."
       decl.source_name
       (string_of_usage usage))

let validate_declaration_types declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match (decl.value_type.picture, decl.value_type.usage) with
       | Some pic, Some usage when boolean_picture (Some pic) ->
           Some (boolean_usage_diagnostic decl.loc decl usage)
       | Some pic, Some OctetVector when byte_vector_picture pic -> None
       | _, Some OctetVector -> Some (byte_vector_usage_diagnostic decl.loc decl)
       | Some pic, Some ComputationalX when field_scalar_picture pic -> None
       | _, Some ComputationalX ->
           Some (field_scalar_usage_diagnostic decl.loc decl)
       | _ -> None)

let validate_map_declarations declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match (decl.map_of, decl.storage) with
       | Some _, (Ledger | Linkage) -> None
       | Some _, storage ->
           Some (map_storage_diagnostic decl.loc decl.source_name storage)
       | None, _ -> None)

(* DEF-E-09: numeric pictures were silently typed Uint<64> regardless of
   digit count; diagnose digit counts that can exceed the 64-bit unsigned
   range (10^19 - 1 always fits, 10^20 - 1 never does). *)
let numeric_picture_digit_count pic =
  (* R2: normalize case first so lowercase pictures ([s9(20)]) cannot
     bypass the MIDNIGHT-TYPE-007 digit guard below. *)
  let pic = String.uppercase_ascii pic in
  let len = String.length pic in
  let digits_from idx =
    let rec run j = if j < len && pic.[j] = '9' then run (j + 1) else j in
    run idx - idx
  in
  let rec loop idx total =
    if idx >= len then Some total
    else
      match pic.[idx] with
      | 'S' when idx = 0 -> loop (idx + 1) total
      | '9' ->
          let digits = digits_from idx in
          let after = idx + digits in
          if after < len && pic.[after] = '(' then
            match String.index_from pic after ')' with
            | exception Not_found -> None
            | close ->
                (* Count-includes-symbol (as in pic_width): 99(19) is
                   one plain 9 plus 19 copies of the second 9 = 20
                   digits, not 19. Repeat counts decode via Z and
                   saturate at max_int (R2), and saturating adds keep
                   the total from wrapping. *)
                let reps =
                  pic_repeat_count_saturating
                    (String.sub pic (after + 1) (close - after - 1))
                in
                let contribution = sat_add_int (digits - 1) reps in
                loop (close + 1) (sat_add_int total contribution)
          else loop after (sat_add_int total digits)
      | _ -> None
  in
  loop 0 0

let validate_declaration_numeric_width declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match decl.value_type.picture with
       | Some pic when decl.value_type.compact_type = "Uint<64>" -> (
           (* Only numeric pictures that silently typed as Uint<64> are
              guarded; ZK-FIELD-ELEMENT (PIC 9(78) -> Field) and MAP-OF
              declarations are intentional wide-number shapes. *)
           match numeric_picture_digit_count pic with
           | Some digits when digits > 19 ->
               Some
                 (diagnostic Error decl.loc "MIDNIGHT-TYPE-007"
                    (Printf.sprintf
                       "numeric picture %s for %s has %d digits, which can exceed the 64-bit unsigned range of Uint<64>. MIDNIGHT-ZKIR-V1 does not silently wrap numeric values."
                       pic decl.source_name digits))
           | _ -> None)
       | _ -> None)

(* A picture whose counted width saturates at max_int (e.g. X(max_int)X)
   would otherwise render a wrapped/negative Bytes width. pic_width
   saturates instead of wrapping; this validator turns the saturated
   shape into a clean Error diagnostic. *)
let validate_declaration_picture_width declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match decl.value_type.picture with
       | Some pic -> (
           match pic_width pic with
           | Some width when width > Sys.max_string_length ->
              (* R2: widths above the maximum string length can never
                 be materialized as zero-fills; refuse them here with
                 a clean diagnostic (this subsumes the former
                 saturated-at-max_int case). *)
              Some
                (diagnostic Error decl.loc "MIDNIGHT-TYPE-008"
                   (Printf.sprintf
                      "picture %s for %s has a width (%d) exceeding the supported maximum string length (%d); MIDNIGHT-ZKIR-V1 does not wrap or truncate picture widths."
                      pic decl.source_name width Sys.max_string_length))
           | _ -> None)
       | None -> None)

type privacy_env = {
  private_values : (string, unit) Hashtbl.t;
  static_values : (string, string) Hashtbl.t;
  static_int_values : (string, int) Hashtbl.t;
  static_array_values : (string, (int, operand) Hashtbl.t) Hashtbl.t;
  (* OCCURS indices whose static value is explicitly unknown/killed
     (a branch join disagreed, or the whole array was cleared by a
     non-static assignment). Distinct from absence: absence means
     "never statically assigned, declaration VALUE default applies";
     killed means "assigned on some path, value unknown here", so
     readers must NOT fall back to the declaration default. *)
  static_array_killed : (string, (int, unit) Hashtbl.t) Hashtbl.t;
  (* Names whose whole static array was cleared (non-static whole-array
     assignment / privacy marking): every index is unknown unless a
     later per-index install re-establishes it (installs are checked
     first by readers, so this set need not be cleared per index). *)
  static_array_unknown : (string, unit) Hashtbl.t;
  assigned_values : (string, unit) Hashtbl.t;
  snapshot_counter : int ref;
  occurs_bindings : occurs_binding list;
  loop_temps : synthetic_value list ref;
}

type paragraph_body = {
  paragraph_name : identifier;
  paragraph_statements : Cabol_common.Ast.statement node list;
  paragraph_loc : loc;
}

let create_privacy_env declarations occurs_bindings =
  let private_values = Hashtbl.create 32 in
  let static_values = Hashtbl.create 32 in
  let static_int_values = Hashtbl.create 32 in
  let static_array_values = Hashtbl.create 16 in
  let static_array_killed = Hashtbl.create 16 in
  let static_array_unknown = Hashtbl.create 16 in
  let assigned_values = Hashtbl.create 32 in
  let snapshot_counter = ref 0 in
  let loop_temps = ref [] in
  let has_default_initial_value decl =
    match kind_of_compact_type decl.value_type.compact_type with
    | KindUint | KindBytes _ | KindBool | KindField -> true
    | KindUnknown -> false
  in
  declarations
  |> List.iter (fun (decl : declaration) ->
       if decl.storage = Witness then Hashtbl.replace private_values decl.compact_name ();
       if
         decl.storage = Working
         && (decl.value <> None || has_default_initial_value decl)
       then
         Hashtbl.replace assigned_values decl.compact_name ();
       match decl.value with
       | Some (OpLiteral lit) when decl.storage = Working -> (
           match
             ( bytes_width decl.value_type.compact_type,
               kind_of_compact_type decl.value_type.compact_type )
           with
           | Some width, _ when String.length lit = width ->
               Hashtbl.replace static_values decl.compact_name lit
           | _, KindUint -> (
               match int_of_string_opt lit with
               | Some n -> Hashtbl.replace static_int_values decl.compact_name n
               | None -> ())
           | _ -> ())
       | Some (OpInteger n) when decl.storage = Working -> (
           match kind_of_compact_type decl.value_type.compact_type with
           | KindUint -> Hashtbl.replace static_int_values decl.compact_name n
           | _ -> ())
       | None when decl.storage = Working -> (
           match kind_of_compact_type decl.value_type.compact_type with
           | KindUint ->
               Hashtbl.replace static_int_values decl.compact_name 0
           | KindBytes _ -> (
               (* DEF-E-03: the runtime default for a no-VALUE WORKING bytes
                  item is `pad(N, "")` — N zero bytes — so the static model
                  must record the padded default, not the empty string, or
                  static width accounting diverges from the runtime. *)
               match bytes_width decl.value_type.compact_type with
               | Some width -> (
                   match zero_bytes_or_none width with
                   | Some zeros ->
                       Hashtbl.replace static_values decl.compact_name zeros
                   | None -> ())
               | None -> ())
           | KindField ->
               Hashtbl.replace static_int_values decl.compact_name 0
           | KindBool | KindUnknown -> ())
       | _ -> ());
  {
    private_values;
    static_values;
    static_int_values;
    static_array_values;
    static_array_killed;
    static_array_unknown;
    assigned_values;
    snapshot_counter;
    occurs_bindings;
    loop_temps;
  }

let clear_static_array_values env compact_name =
  Hashtbl.remove env.static_array_values compact_name;
  Hashtbl.replace env.static_array_unknown compact_name ()

let mark_static_array_killed env compact_name index =
  let killed =
    match Hashtbl.find_opt env.static_array_killed compact_name with
    | Some killed -> killed
    | None ->
        let killed = Hashtbl.create 8 in
        Hashtbl.replace env.static_array_killed compact_name killed;
        killed
  in
  Hashtbl.replace killed index ()

let static_array_index_killed env compact_name index =
  match Hashtbl.find_opt env.static_array_killed compact_name with
  | Some killed -> Hashtbl.mem killed index
  | None -> false

let clear_static_array_killed env compact_name index =
  match Hashtbl.find_opt env.static_array_killed compact_name with
  | Some killed -> Hashtbl.remove killed index
  | None -> ()

let static_array_index_unknown env compact_name index =
  Hashtbl.mem env.static_array_unknown compact_name
  || static_array_index_killed env compact_name index

(* Branch snapshot/merge for static state (Wave 1B D1): a MOVE inside
   one conditional branch must never leak its static constant into the
   sibling branch or the post-branch continuation. Branches lower on
   independent copies of the static/privacy tables; at the join a
   binding survives only when both sides agree on the exact value.
   Privacy/assignment marks merge by union (conservative). The
   snapshot counter and loop temps stay monotonic/shared. *)
type env_snapshot = {
  snap_private : string list;
  snap_static : (string * string) list;
  snap_int : (string * int) list;
  snap_array : (string * (int * operand) list) list;
  snap_killed_array : (string * int) list;
  snap_unknown_array : string list;
  snap_assigned : string list;
}

let snapshot_env env =
  {
    snap_private = Hashtbl.fold (fun k _ acc -> k :: acc) env.private_values [];
    snap_static = Hashtbl.fold (fun k v acc -> (k, v) :: acc) env.static_values [];
    snap_int =
      Hashtbl.fold (fun k v acc -> (k, v) :: acc) env.static_int_values [];
    snap_array =
      Hashtbl.fold
        (fun k values acc ->
          (k, Hashtbl.fold (fun i v acc -> (i, v) :: acc) values []) :: acc)
        env.static_array_values [];
    snap_killed_array =
      Hashtbl.fold
        (fun k killed acc ->
          Hashtbl.fold (fun i _ acc -> (k, i) :: acc) killed acc)
        env.static_array_killed [];
    snap_unknown_array =
      Hashtbl.fold (fun k _ acc -> k :: acc) env.static_array_unknown [];
    snap_assigned =
      Hashtbl.fold (fun k _ acc -> k :: acc) env.assigned_values [];
  }

let restore_env_snapshot env snap =
  Hashtbl.clear env.private_values;
  List.iter (fun k -> Hashtbl.replace env.private_values k ()) snap.snap_private;
  Hashtbl.clear env.static_values;
  List.iter (fun (k, v) -> Hashtbl.replace env.static_values k v) snap.snap_static;
  Hashtbl.clear env.static_int_values;
  List.iter (fun (k, v) -> Hashtbl.replace env.static_int_values k v) snap.snap_int;
  Hashtbl.clear env.static_array_values;
  List.iter
    (fun (k, entries) ->
      let values = Hashtbl.create 8 in
      List.iter (fun (i, v) -> Hashtbl.replace values i v) entries;
      Hashtbl.replace env.static_array_values k values)
    snap.snap_array;
  Hashtbl.clear env.static_array_killed;
  List.iter
    (fun (k, i) -> mark_static_array_killed env k i)
    snap.snap_killed_array;
  Hashtbl.clear env.static_array_unknown;
  List.iter
    (fun k -> Hashtbl.replace env.static_array_unknown k ())
    snap.snap_unknown_array;
  Hashtbl.clear env.assigned_values;
  List.iter (fun k -> Hashtbl.replace env.assigned_values k ()) snap.snap_assigned

let merge_env_snapshots env a b =
  let agree_list eqv xs ys =
    List.filter_map
      (fun (k, v) ->
        match List.assoc_opt k ys with
        | Some v' when eqv v v' -> Some (k, v)
        | _ -> None)
      xs
  in
  (* An OCCURS index survives the join only when both sides hold the
     same override and neither side killed it. Every other index that
     appears on either side (disagreement, one-sided assignment, or a
     killed mark) joins as killed/unknown — never as absence, which
     readers would misread as the declaration VALUE default. *)
  let killed_of snap =
    List.map (fun (k, i) -> (k, i)) snap.snap_killed_array
  in
  let merge_array_and_killed =
    let names =
      List.sort_uniq String.compare
        (List.map fst a.snap_array @ List.map fst b.snap_array
         @ List.map fst a.snap_killed_array
         @ List.map fst b.snap_killed_array)
    in
    let killed_in snap name =
      List.filter_map
        (fun (k, i) -> if String.equal k name then Some i else None)
        snap.snap_killed_array
    in
    List.fold_left
      (fun (arr_acc, killed_acc) name ->
        let a_entries =
          Option.value (List.assoc_opt name a.snap_array) ~default:[]
        in
        let b_entries =
          Option.value (List.assoc_opt name b.snap_array) ~default:[]
        in
        let a_killed = killed_in a name and b_killed = killed_in b name in
        let indices =
          List.sort_uniq compare
            (List.map fst a_entries @ List.map fst b_entries
             @ a_killed @ b_killed)
        in
        let kept =
          List.filter_map
            (fun i ->
              if List.mem i a_killed || List.mem i b_killed then None
              else
                match
                  (List.assoc_opt i a_entries, List.assoc_opt i b_entries)
                with
                | Some v, Some v' when v = v' -> Some (i, v)
                | _ -> None)
            indices
        in
        let killed =
          List.filter
            (fun i -> not (List.exists (fun (j, _) -> j = i) kept))
            indices
        in
        ( (if kept = [] then arr_acc else (name, kept) :: arr_acc),
          killed_acc @ List.map (fun i -> (name, i)) killed ))
      ([], killed_of a @ killed_of b |> List.sort_uniq compare)
      names
  in
  let merge_array, merge_killed_raw = merge_array_and_killed in
  let merge_killed = List.sort_uniq compare merge_killed_raw in
  restore_env_snapshot env
    {
      snap_private =
        List.sort_uniq String.compare (a.snap_private @ b.snap_private);
      snap_static = agree_list String.equal a.snap_static b.snap_static;
      snap_int = agree_list Int.equal a.snap_int b.snap_int;
      snap_array = merge_array;
      snap_killed_array = merge_killed;
      snap_unknown_array =
        List.sort_uniq String.compare
          (a.snap_unknown_array @ b.snap_unknown_array);
      snap_assigned =
        List.sort_uniq String.compare (a.snap_assigned @ b.snap_assigned);
    }

let mark_private env declarations name =
  match find_decl declarations name with
  | Some d ->
      Hashtbl.remove env.static_values d.compact_name;
      Hashtbl.remove env.static_int_values d.compact_name;
      clear_static_array_values env d.compact_name;
      Hashtbl.replace env.private_values d.compact_name ()
  | None ->
      let compact_name = compact_name_of_identifier name in
      Hashtbl.remove env.static_values compact_name;
      Hashtbl.remove env.static_int_values compact_name;
      clear_static_array_values env compact_name;
      Hashtbl.replace env.private_values compact_name ()

let operand_decl_is_private env (decl : declaration) =
  decl.storage = Witness || Hashtbl.mem env.private_values decl.compact_name

let rec operand_is_private env declarations = function
  | OpIdentifier id -> (
      match find_decl declarations id with
      | Some d -> operand_decl_is_private env d
      | None -> Hashtbl.mem env.private_values (compact_name_of_identifier id))
  | OpQualified (field, _record) as op -> (
      match decl_of_operand declarations op with
      | Some d -> operand_decl_is_private env d
      | None -> Hashtbl.mem env.private_values (compact_name_of_identifier field))
  | OpQualifiedMulti (field, _records) as op -> (
      match decl_of_operand declarations op with
      | Some d -> operand_decl_is_private env d
      | None -> Hashtbl.mem env.private_values (compact_name_of_identifier field))
  | OpArrayAccess (id, indices) as op -> (
      let array_private =
        match decl_of_operand declarations op with
        | Some d -> operand_decl_is_private env d
        | None -> Hashtbl.mem env.private_values (compact_name_of_identifier id)
      in
      array_private || List.exists (operand_is_private env declarations) indices)
  | OpQualifiedArray (field, _record, indices) as op -> (
      let array_private =
        match decl_of_operand declarations op with
        | Some d -> operand_decl_is_private env d
        | None -> Hashtbl.mem env.private_values (compact_name_of_identifier field)
      in
      array_private || List.exists (operand_is_private env declarations) indices)
  | OpFunctionCall (_fname, args) ->
      List.exists (operand_is_private env declarations) args
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> false

let disclosure_diagnostics loc target_decl disclosure =
  match target_decl with
  | Some d when d.storage = Ledger && not disclosure ->
      [
        diagnostic Error loc "MIDNIGHT-DISCLOSURE-001"
          (Printf.sprintf
             "Write to LEDGER-STORAGE item %s must use WITH DISCLOSURE or DISCLOSE source TO target."
             d.source_name);
      ]
  | Some d when d.storage <> Ledger && disclosure ->
      [
        diagnostic Error loc "MIDNIGHT-DISCLOSURE-002"
          (Printf.sprintf
             "WITH DISCLOSURE may only write to LEDGER-STORAGE; %s is %s storage."
             d.source_name (storage_to_string d.storage));
      ]
  | _ -> []

let witness_returning_disclosure_diagnostic loc (decl : declaration) =
  diagnostic Error loc "MIDNIGHT-DISCLOSURE-001"
    (Printf.sprintf
       "Witness callback RETURNING target %s is LEDGER-STORAGE. Return into WITNESS-STORAGE or WORKING-STORAGE, then use MOVE source TO %s WITH DISCLOSURE for the public ledger write."
       decl.source_name decl.source_name)

let display_privacy_diagnostic loc op =
  diagnostic Error loc "MIDNIGHT-PRIVACY-001"
    (Printf.sprintf
       "DISPLAY may not reference witness-tainted value %s under MIDNIGHT-ZKIR-V1."
       (Cabol_common.Ast_pp.show_operand op))

let returning_privacy_diagnostic loc op =
  diagnostic Error loc "MIDNIGHT-PRIVACY-003"
    (Printf.sprintf
       "GOBACK RETURNING may not return witness-tainted value %s under MIDNIGHT-ZKIR-V1."
       (Cabol_common.Ast_pp.show_operand op))

let goback_returning_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-GOBACK-001"
    "GOBACK RETURNING circuits must return a value on every non-rejecting path and must not mix value returns with [] exits."

let goback_return_type_diagnostic loc expected actual =
  diagnostic Error loc "MIDNIGHT-GOBACK-001"
    (Printf.sprintf
       "GOBACK RETURNING type mismatch: this entry circuit already returns %s, but this path returns %s."
       expected actual)

let goback_empty_exit_diagnostic loc expected =
  diagnostic Error loc "MIDNIGHT-GOBACK-001"
    (Printf.sprintf
       "This entry circuit returns %s through GOBACK RETURNING, so bare GOBACK, ACCEPT, and EXIT-CIRCUIT cannot be used on another path."
       expected)

let goback_returning_group_diagnostic loc op fields =
  let show_decl_operand (decl : declaration) =
    match decl.group_path with
    | [] -> decl.source_name
    | path -> String.concat " OF " (decl.source_name :: List.rev path)
  in
  let example =
    match fields with
    | first :: _ -> show_decl_operand first
    | [] -> "<group leaf>"
  in
  diagnostic Error loc "MIDNIGHT-GROUP-001"
    (Printf.sprintf
       "GOBACK RETURNING group item %s is not a scalar Midnight proof output. Return a leaf field such as %s, or use MOVE CORRESPONDING for group copies. Whole-group returns are not yet part of the MIDNIGHT-ZKIR-V1 ABI."
       (Cabol_common.Ast_pp.show_operand op)
       example)

let perform_missing_paragraph_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-PERFORM-001"
    (Printf.sprintf
       "PERFORM target paragraph %s was not found in PROCEDURE DIVISION."
       name)

let perform_recursive_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-PERFORM-002"
    (Printf.sprintf
       "PERFORM paragraph cycle involving %s is not supported under MIDNIGHT-ZKIR-V1."
       name)

let perform_thru_order_diagnostic loc from_para to_para =
  diagnostic Error loc "MIDNIGHT-PERFORM-003"
    (Printf.sprintf
       "PERFORM %s THRU %s cannot be lowered because %s appears after %s."
       from_para to_para from_para to_para)

let perform_static_varying_diagnostic loc reason =
  diagnostic Error loc "MIDNIGHT-PERFORM-004"
    (Printf.sprintf
       "PERFORM VARYING under MIDNIGHT-ZKIR-V1 must be statically bounded or fit the bounded public-runtime unrolling subset: %s."
       reason)

let perform_unroll_limit_diagnostic loc limit =
  diagnostic Error loc "MIDNIGHT-PERFORM-005"
    (Printf.sprintf
       "PERFORM VARYING did not reach its UNTIL condition within %d unrolled iterations."
       limit)

let perform_static_until_diagnostic loc reason =
  diagnostic Error loc "MIDNIGHT-PERFORM-006"
    (Printf.sprintf
       "PERFORM UNTIL under MIDNIGHT-ZKIR-V1 must be statically bounded or fit the bounded public-runtime unrolling subset: %s."
       reason)

let perform_until_unroll_limit_diagnostic loc limit =
  diagnostic Error loc "MIDNIGHT-PERFORM-007"
    (Printf.sprintf
       "PERFORM UNTIL did not reach its UNTIL condition within %d unrolled iterations."
       limit)

let nested_exit_perform_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PERFORM-008"
    "Nested EXIT PERFORM under MIDNIGHT-ZKIR-V1 must be controlled by a statically decidable branch or a public runtime IF/EVALUATE/EVALUATE MATCHING branch inside a bounded dynamic loop."

let exit_perform_outside_loop_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PERFORM-009"
    "EXIT PERFORM under MIDNIGHT-ZKIR-V1 is only valid inside a statically unrolled or bounded dynamic PERFORM loop body."

(* Lane 44 r7 (G2): the new control-flow forms lower on the Cardano
   target only; the Midnight target refuses each with a located
   diagnostic. *)
let perform_times_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PERFORM-011"
    "PERFORM ... TIMES is not supported on the Midnight target: restructure with a statically bounded PERFORM VARYING or PERFORM UNTIL loop."

let perform_test_after_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PERFORM-012"
    "WITH TEST AFTER is not supported on the Midnight target: restructure with WITH TEST BEFORE (the default)."

let exit_perform_cycle_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PERFORM-013"
    "EXIT PERFORM CYCLE is not supported on the Midnight target: restructure with IF."

let circuit_exit_inside_loop_diagnostic loc construct =
  diagnostic Error loc "MIDNIGHT-PERFORM-010"
    (Printf.sprintf
       "%s terminates the whole Midnight circuit and is not supported inside a PERFORM loop body under MIDNIGHT-ZKIR-V1. Use EXIT PERFORM for loop control, or move the circuit exit after the loop."
       construct)

let move_corresponding_group_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-CORRESPONDING-001"
    (Printf.sprintf
       "MOVE CORRESPONDING group %s was not found in DATA DIVISION."
       name)

let string_delimiter_diagnostic loc delimiter =
  diagnostic Error loc "MIDNIGHT-STRING-001"
    (Printf.sprintf
       "STRING DELIMITED BY %s under MIDNIGHT-ZKIR-V1 requires a bounded fixed-width delimiter scan; use DELIMITED BY SIZE, an exact static delimiter result, or fixed-width sources whose delimiter-position combinations can exactly fill the target."
       (Cabol_common.Ast_pp.show_operand delimiter))

let string_unknown_width_diagnostic loc op =
  diagnostic Error loc "MIDNIGHT-STRING-002"
    (Printf.sprintf
       "STRING source %s must have a statically known byte width under MIDNIGHT-ZKIR-V1."
       (Cabol_common.Ast_pp.show_operand op))

let string_pointer_diagnostic loc pointer reason =
  diagnostic Error loc "MIDNIGHT-STRING-003"
    (Printf.sprintf
       "STRING POINTER %s under MIDNIGHT-ZKIR-V1 requires bounded fixed-width pointer semantics: %s."
       pointer reason)

let string_width_diagnostic loc target_name expected actual =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "STRING result for %s requires exactly %d bytes, but the source widths add up to %d bytes. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       target_name expected actual)

(* DEF-E-02: an undeclared STRING/UNSTRING target used to lower to nothing
   (empty statements, no diagnostic), silently dropping the statement. The
   dynamic-loop lowering already diagnosed this; these mirror it on the
   static paths. *)
let string_target_undeclared_diagnostic loc target_name =
  diagnostic Error loc "MIDNIGHT-STRING-004"
    (Printf.sprintf "STRING target %s is not declared" target_name)

let unstring_target_undeclared_diagnostic loc target_name =
  diagnostic Error loc "MIDNIGHT-UNSTRING-005"
    (Printf.sprintf "UNSTRING target %s is not declared" target_name)

let unstring_static_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-UNSTRING-001"
    "UNSTRING under MIDNIGHT-ZKIR-V1 requires one non-empty fixed-width byte delimiter and fixed-width byte sources/targets so delimiter positions can be checked before assigning slices."

let unstring_target_count_diagnostic loc expected actual =
  diagnostic Error loc "MIDNIGHT-UNSTRING-002"
    (Printf.sprintf
       "UNSTRING produced %d split pieces, but the statement has %d targets. MIDNIGHT-ZKIR-V1 requires an exact static target count."
       expected actual)

let unstring_target_type_diagnostic loc target_name target_type =
  diagnostic Error loc "MIDNIGHT-TYPE-002"
    (Printf.sprintf
       "UNSTRING target %s must be fixed-width bytes under MIDNIGHT-ZKIR-V1, but has Compact type %s."
       target_name target_type)

let unstring_width_diagnostic loc target_name expected actual =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "UNSTRING target %s requires exactly %d bytes, but the split piece has %d bytes. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       target_name expected actual)

let unstring_pointer_diagnostic loc pointer reason =
  diagnostic Error loc "MIDNIGHT-UNSTRING-003"
    (Printf.sprintf
       "UNSTRING POINTER %s under MIDNIGHT-ZKIR-V1 requires bounded fixed-width pointer semantics: %s."
       pointer reason)

let unstring_tallying_diagnostic loc counter reason =
  diagnostic Error loc "MIDNIGHT-UNSTRING-004"
    (Printf.sprintf
       "UNSTRING TALLYING %s under MIDNIGHT-ZKIR-V1 requires a local numeric counter: %s."
       counter reason)

let search_occurs_diagnostic loc table_name =
  diagnostic Error loc "MIDNIGHT-SEARCH-001"
    (Printf.sprintf
       "SEARCH %s under MIDNIGHT-ZKIR-V1 requires a statically known OCCURS count."
       table_name)

let search_table_value_diagnostic loc table_name reason =
  diagnostic Error loc "MIDNIGHT-SEARCH-002"
    (Printf.sprintf
       "SEARCH table value access %s(...) under MIDNIGHT-ZKIR-V1 requires materialized OCCURS element values: %s."
       table_name reason)

let static_occurs_array_diagnostic loc table_name reason =
  diagnostic Error loc "MIDNIGHT-ARRAY-001"
    (Printf.sprintf
       "OCCURS table access %s(...) under MIDNIGHT-ZKIR-V1 requires finite materialized local element values: %s."
       table_name reason)

let inspect_static_diagnostic loc message =
  diagnostic Error loc "MIDNIGHT-INSPECT-001"
    (Printf.sprintf
       "INSPECT under MIDNIGHT-ZKIR-V1 currently lowers only statically known fixed-width byte values: %s."
       message)

let collect_paragraph_bodies paragraphs =
  List.map
    (fun p ->
      {
        paragraph_name = p.node.name;
        paragraph_statements = List.concat p.node.sentences;
        paragraph_loc = p.loc;
      })
    paragraphs

let find_paragraph paragraphs name =
  let key = normalized_name name in
  List.find_opt
    (fun p -> String.equal (normalized_name p.paragraph_name) key)
    paragraphs

let paragraph_index paragraphs name =
  let key = normalized_name name in
  paragraphs
  |> List.mapi (fun idx p -> (idx, p))
  |> List.find_opt (fun (_idx, p) ->
       String.equal (normalized_name p.paragraph_name) key)

let paragraph_range paragraphs loc from_para to_para =
  match (paragraph_index paragraphs from_para, paragraph_index paragraphs to_para) with
  | None, None ->
      ( [],
        [
          perform_missing_paragraph_diagnostic loc from_para;
          perform_missing_paragraph_diagnostic loc to_para;
        ] )
  | None, _ -> ([], [ perform_missing_paragraph_diagnostic loc from_para ])
  | _, None -> ([], [ perform_missing_paragraph_diagnostic loc to_para ])
  | Some (from_idx, _), Some (to_idx, _) when from_idx > to_idx ->
      ([], [ perform_thru_order_diagnostic loc from_para to_para ])
  | Some (from_idx, _), Some (to_idx, _) ->
      ( paragraphs
        |> List.mapi (fun idx p -> (idx, p))
        |> List.filter_map (fun (idx, p) ->
             if idx >= from_idx && idx <= to_idx then Some p else None),
        [] )

let paragraph_is_active active name =
  let key = normalized_name name in
  List.exists (fun current -> String.equal (normalized_name current) key) active

let declaration_is_under_group group_name (decl : declaration) =
  let key = normalized_name group_name in
  List.exists (fun part -> String.equal (normalized_name part) key) decl.group_path

let declarations_under_group declarations group_name =
  declarations |> List.filter (declaration_is_under_group group_name)

let operand_of_grouped_name name group_path =
  match group_path with
  | [] -> OpIdentifier name
  | [ record ] -> OpQualified (name, record)
  | path -> OpQualifiedMulti (name, List.rev path)

let operand_of_declaration (decl : declaration) =
  operand_of_grouped_name decl.source_name decl.group_path

let rec arithmetic_is_private env declarations expr =
  match expr.node with
  | AEOperand op -> operand_is_private env declarations op
  | AEBinary (left, _op, right) ->
      arithmetic_is_private env declarations left
      || arithmetic_is_private env declarations right
  | AELengthOf id -> operand_is_private env declarations (OpIdentifier id)

let rec condition_is_private env declarations conditions condition =
  match condition.node with
  | CondCompare (left, _op, right) ->
      arithmetic_is_private env declarations left
      || arithmetic_is_private env declarations right
  | CondIdentifier (id, _qualifier) | CondQualified (id, _qualifier, _) -> (
      match find_condition conditions id with
      | Some c ->
          operand_is_private env declarations
            (operand_of_grouped_name c.field_name c.field_group_path)
      | None -> operand_is_private env declarations (OpIdentifier id))
  | CondContains (list, item) ->
      operand_is_private env declarations (OpIdentifier list)
      || operand_is_private env declarations (OpIdentifier item)
  | CondContainsOp (list, op) ->
      operand_is_private env declarations (OpIdentifier list)
      || operand_is_private env declarations op
  | CondIn (op, arr) ->
      operand_is_private env declarations op
      || operand_is_private env declarations (OpIdentifier arr)
  | CondNot c -> condition_is_private env declarations conditions c
  | CondAnd (a, b) | CondOr (a, b) ->
      condition_is_private env declarations conditions a
      || condition_is_private env declarations conditions b
  | CondTrue | CondFalse -> false

let private_control_public_boundary_diagnostic loc =
  diagnostic Error loc "MIDNIGHT-PRIVACY-002"
    "Witness-tainted control flow controls a public Midnight boundary effect. Move the public write/return outside private control flow or disclose an explicit public value."

let rec statement_has_public_boundary_effect declarations = function
  | Assign { target; _ } -> (
      match find_decl_by_compact declarations target.compact with
      | Some d -> d.storage = Ledger
      | None -> false)
  | MapInsert _ -> true
  | Return _ -> true
  | If { then_body; else_body; _ } ->
      List.exists (statement_has_public_boundary_effect declarations) then_body
      || List.exists (statement_has_public_boundary_effect declarations) else_body
  | Display _ -> true
  | Reject _ | HostCall _ | ExitCircuit _ -> false

let private_control_diagnostics declarations loc condition_private lowered =
  if
    condition_private
    && List.exists (statement_has_public_boundary_effect declarations) lowered
  then [ private_control_public_boundary_diagnostic loc ]
  else []

let integer_value_of_decl (decl : declaration) =
  match decl.value with
  | Some (OpInteger n) -> Some n
  | Some (OpLiteral lit) -> int_of_string_opt lit
  | _ -> None

let static_integer_value_of_decl env (decl : declaration) =
  Hashtbl.find_opt env.static_int_values decl.compact_name

let int_binding bindings name =
  let key = normalized_name name in
  List.assoc_opt key bindings

let set_int_binding bindings name value =
  let key = normalized_name name in
  (key, value) :: List.remove_assoc key bindings

let remove_int_binding bindings name =
  List.remove_assoc (normalized_name name) bindings

let remove_int_bindings bindings names =
  List.fold_left remove_int_binding bindings names

let static_int_bindings_now env declarations =
  declarations
  |> List.filter_map (fun (decl : declaration) ->
       match Hashtbl.find_opt env.static_int_values decl.compact_name with
       | Some value -> Some (normalized_name decl.source_name, value)
       | None -> None)

let int_of_operand declarations bindings = function
  | OpInteger n -> Some n
  | OpLiteral lit -> int_of_string_opt lit
  | OpIdentifier id -> (
      match int_binding bindings id with
      | Some n -> Some n
      | None -> (
          match find_decl declarations id with
          | Some decl -> integer_value_of_decl decl
          | None -> None))
  | (OpQualified _ | OpQualifiedMulti _) as op -> (
      match decl_of_operand declarations op with
      | Some decl -> (
          match int_binding bindings decl.source_name with
          | Some n -> Some n
          | None -> integer_value_of_decl decl)
      | None -> None)
  | OpDecimal (v, 0) -> Some v | OpDecimal _ -> None
  | OpArrayAccess _ | OpQualifiedArray _ | OpBool _ | OpFunctionCall _ ->
      None

(* Exact folding for host ints (Wave 1B D2): compute in Zarith and
   refuse (None) results outside the OCaml int range instead of
   silently wrapping. Callers then take the checked runtime path. *)
let fold_int_arithmetic op l r =
  let lz = Z.of_int l and rz = Z.of_int r in
  let folded =
    match op with
    | Add -> Some (Z.add lz rz)
    | Subtract -> Some (Z.sub lz rz)
    | Multiply -> Some (Z.mul lz rz)
    | Divide when r <> 0 -> Some (Z.div lz rz)
    | Divide -> None
  in
  Option.bind folded (fun value ->
      if
        Z.compare value (Z.of_int max_int) > 0
        || Z.compare value (Z.of_int min_int) < 0
      then None
      else Some (Z.to_int value))

let rec int_of_arithmetic declarations bindings = function
  | AEOperand op -> int_of_operand declarations bindings op
  | AEBinary (left, op, right) -> (
      match
        ( int_of_arithmetic declarations bindings left.node,
          int_of_arithmetic declarations bindings right.node )
      with
      | Some l, Some r -> fold_int_arithmetic op l r
      | _ -> None)
  | AELengthOf _ -> None

let compare_int op left right =
  match op with
  | Equal -> left = right
  | NotEqual -> left <> right
  | LessThan -> left < right
  | NotLessThan -> left >= right
  | GreaterThan -> left > right
  | NotGreaterThan -> left <= right

let condition_value_operand value =
  match integer_literal_from_string value with
  | Some n -> OpInteger n
  | None -> OpLiteral value

let rec bool_of_condition declarations conditions bindings condition =
  match condition.node with
  | CondCompare (left, op, right) -> (
      match
        ( int_of_arithmetic declarations bindings left.node,
          int_of_arithmetic declarations bindings right.node )
      with
      | Some l, Some r -> Some (compare_int op l r)
      | _ -> None)
  | CondNot c ->
      Option.map not (bool_of_condition declarations conditions bindings c)
  | CondAnd (a, b) -> (
      match
        ( bool_of_condition declarations conditions bindings a,
          bool_of_condition declarations conditions bindings b )
      with
      | Some l, Some r -> Some (l && r)
      | _ -> None)
  | CondOr (a, b) -> (
      match
        ( bool_of_condition declarations conditions bindings a,
          bool_of_condition declarations conditions bindings b )
      with
      | Some l, Some r -> Some (l || r)
      | _ -> None)
  | CondTrue -> Some true
  | CondFalse -> Some false
  | CondIdentifier (id, _qualifier) | CondQualified (id, _qualifier, _) -> (
      match find_condition conditions id with
      | Some condition -> (
          match
            ( int_binding bindings condition.field_name,
              int_of_operand declarations bindings
                (condition_value_operand condition.condition_value) )
          with
          | Some field_value, Some condition_value ->
              Some (field_value = condition_value)
          | _ -> None)
      | None -> None)
  | CondContains _ | CondContainsOp _ | CondIn _ -> None

let evaluate_subject_operand expr =
  match String.uppercase_ascii expr with
  | "TRUE" -> OpBool true
  | "FALSE" -> OpBool false
  | _ -> OpIdentifier expr

let bool_of_operand_equality declarations bindings left right =
  match (left, right) with
  | OpBool l, OpBool r -> Some (l = r)
  | _ -> (
      match
        ( int_of_operand declarations bindings left,
          int_of_operand declarations bindings right )
      with
      | Some l, Some r -> Some (l = r)
      | _ -> None)

let bool_of_evaluate_value declarations conditions bindings subject value =
  let subject_op = evaluate_subject_operand subject in
  match value.node with
  | ValueCond op -> bool_of_operand_equality declarations bindings subject_op op
  | RangeCond (low, high) -> (
      match
        ( int_of_operand declarations bindings subject_op,
          int_of_operand declarations bindings low,
          int_of_operand declarations bindings high )
      with
      | Some subject_value, Some low_value, Some high_value ->
          Some (subject_value >= low_value && subject_value <= high_value)
      | _ -> None)
  | Condition cond -> bool_of_condition declarations conditions bindings cond

type static_evaluate_plan =
  | StaticEvaluateBody of Cabol_common.Ast.statement node list
  | StaticEvaluateUndecidable

let select_static_evaluate_body declarations conditions bindings subject when_clauses
    when_other =
  let rec loop = function
    | [] -> StaticEvaluateBody (Option.value when_other ~default:[])
    | (value, body) :: rest -> (
        match bool_of_evaluate_value declarations conditions bindings subject value with
        | Some true -> StaticEvaluateBody body
        | Some false -> loop rest
        | None -> StaticEvaluateUndecidable)
  in
  loop when_clauses

let max_perform_unroll = 512

type perform_varying_plan =
  | PerformValues of int list
  | PerformDiagnostics of diagnostic list

type static_bindings_plan =
  | StaticBindings of (string * int) list
  | StaticDiagnostics of diagnostic list

type perform_until_plan =
  | PerformUntilBodies of Cabol_common.Ast.statement node list list
  | PerformUntilDiagnostics of diagnostic list

let target_identifier = function OpIdentifier id -> Some id | _ -> None

let target_identifiers target =
  match target_identifier target with Some id -> [ id ] | None -> []

let static_target_identifier declarations = function
  | OpIdentifier id -> Some id
  | (OpQualified _ | OpQualifiedMulti _) as op ->
      Option.map (fun (decl : declaration) -> decl.source_name)
        (decl_of_operand declarations op)
  | OpArrayAccess _ | OpQualifiedArray _ | OpLiteral _ | OpInteger _ | OpBool _
  | OpFunctionCall _ | OpDecimal _ ->
      None

let set_condition_assigned_identifiers conditions id =
  match find_condition conditions id with
  | Some condition -> [ condition.field_name ]
  | None -> [ id ]

let rec statement_assigned_identifiers conditions stmt =
  match stmt.node with
  | MoveStmt (_source, target) | MoveDisclosureStmt (_source, target) ->
      target_identifiers target
  | AddStmt { dest; _ } | SubtractStmt { dest; _ } -> target_identifiers dest
  | ComputeStmt { dest; extra_dests; _ } -> dest :: extra_dests
  | SetStmt (SetIndex (id, _value)) -> [ id ]
  | SetStmt (SetCondition (id, _value)) ->
      set_condition_assigned_identifiers conditions id
  | StringStmt { target; string_pointer; _ } ->
      target :: Option.to_list string_pointer
  | UnstringStmt { targets; unstring_pointer; tallying; _ } ->
      targets @ Option.to_list unstring_pointer @ Option.to_list tallying
  | InspectStmt { tallying; _ } -> [ tallying ]
  | InspectReplacingStmt { target; _ } -> [ target ]
  | CallStmt { returning = Some id; _ } -> [ id ]
  | CallStmt { returning = None; _ } -> []
  | IfStmt { then_stmts; else_stmts; _ } ->
      List.concat_map (statement_assigned_identifiers conditions) then_stmts
      @ List.concat_map (statement_assigned_identifiers conditions)
          (Option.value else_stmts ~default:[])
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.concat_map
        (fun (_value, stmts) ->
          List.concat_map (statement_assigned_identifiers conditions) stmts)
        when_clauses
      @ List.concat_map (statement_assigned_identifiers conditions)
          (Option.value when_other ~default:[])
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.concat_map
        (fun arm ->
          List.filter (fun bind -> not (String.equal bind "_")) arm.arm_binds
          @ List.concat_map
              (statement_assigned_identifiers conditions)
              arm.arm_stmts)
        arms
      @ List.concat_map (statement_assigned_identifiers conditions)
          (Option.value when_other ~default:[])
  | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
      Option.to_list varying
      @ List.concat_map (statement_assigned_identifiers conditions) at_end
      @ List.concat_map
          (fun (_condition, stmts) ->
            List.concat_map (statement_assigned_identifiers conditions) stmts)
          when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = _condition, stmts; _ }) ->
      List.concat_map (statement_assigned_identifiers conditions) at_end
      @ List.concat_map (statement_assigned_identifiers conditions) stmts
  | MoveCorresponding _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt | DisplayStmt _
  | PerformStmt _ | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
  | ContinueStmt ->
      []

let statements_assigned_identifiers conditions stmts =
  List.concat_map (statement_assigned_identifiers conditions) stmts

let evaluate_clause_assigned_identifiers conditions clauses when_other =
  List.concat_map
    (fun (_value, stmts) -> statements_assigned_identifiers conditions stmts)
    clauses
  @ statements_assigned_identifiers conditions
      (Option.value when_other ~default:[])

let evaluate_matching_assigned_identifiers conditions arms when_other =
  List.concat_map
    (fun arm ->
      List.filter (fun bind -> not (String.equal bind "_")) arm.arm_binds
      @ statements_assigned_identifiers conditions arm.arm_stmts)
    arms
  @ statements_assigned_identifiers conditions
      (Option.value when_other ~default:[])

let mark_private_assigned_by_private_control env declarations names =
  names
  |> List.sort_uniq String.compare
  |> List.iter (fun name ->
         match find_decl declarations name with
         | Some { storage = Ledger; _ } -> ()
         | _ -> mark_private env declarations name)

let static_assignment_effect declarations loc bindings source target =
  match
    ( static_target_identifier declarations target,
      int_of_operand declarations bindings source )
  with
  | Some id, Some value -> StaticBindings (set_int_binding bindings id value)
  | None, _ ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf
               "target %s is not a simple integer identifier or qualified field"
               (Cabol_common.Ast_pp.show_operand target));
        ]
  | Some _id, None ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf "source %s is not a static integer"
               (Cabol_common.Ast_pp.show_operand source));
        ]

let static_compute_effect declarations loc bindings expr targets =
  match int_of_arithmetic declarations bindings expr.node with
  | None ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf "COMPUTE expression %s is not a static integer"
               (Cabol_common.Ast_pp.show_arithmetic_expr expr.node));
        ]
  | Some value ->
      targets
      |> List.fold_left
           (fun plan target ->
             match plan with
             | StaticDiagnostics _ -> plan
             | StaticBindings current ->
                 StaticBindings (set_int_binding current target value))
           (StaticBindings bindings)

let static_arithmetic_update_effect declarations loc bindings operator source target =
  match
    ( static_target_identifier declarations target,
      int_of_operand declarations bindings target,
      int_of_operand declarations bindings source.node )
  with
  | Some id, Some target_value, Some source_value ->
      let fold_operator = match operator with `Add -> Add | `Subtract -> Subtract in
      (match fold_int_arithmetic fold_operator target_value source_value with
       | Some value -> StaticBindings (set_int_binding bindings id value)
       | None ->
           StaticDiagnostics
             [
               perform_static_until_diagnostic loc
                 "static arithmetic overflow: folded value is outside \
                  the OCaml int range";
             ])
  | None, _, _ ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf
               "target %s is not a simple integer identifier or qualified field"
               (Cabol_common.Ast_pp.show_operand target));
        ]
  | Some _id, None, _ ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf "target %s is not a static integer"
               (Cabol_common.Ast_pp.show_operand target));
        ]
  | Some _id, _, None ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic loc
            (Printf.sprintf "source %s is not a static integer"
               (Cabol_common.Ast_pp.show_operand source.node));
        ]

let static_set_condition_effect declarations conditions loc bindings condition_name
    bool_val =
  match find_condition conditions condition_name with
  | Some condition ->
      let source =
        if bool_val then condition_value_operand condition.condition_value
        else OpLiteral ""
      in
      static_assignment_effect declarations loc bindings source
        (operand_of_grouped_name condition.field_name condition.field_group_path)
  | None ->
      static_assignment_effect declarations loc bindings (OpBool bool_val)
        (OpIdentifier condition_name)

let static_statement_effect conditions declarations bindings stmt =
  match stmt.node with
  | ContinueStmt | DisplayStmt _ -> StaticBindings bindings
  | MoveStmt (source, target) ->
      static_assignment_effect declarations stmt.loc bindings source.node target
  | MoveDisclosureStmt (source, target) ->
      static_assignment_effect declarations stmt.loc bindings source.node target
  | SetStmt (SetIndex (id, value)) ->
      static_assignment_effect declarations stmt.loc bindings value (OpIdentifier id)
  | SetStmt (SetCondition (id, bool_val)) ->
      static_set_condition_effect declarations conditions stmt.loc bindings id bool_val
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } -> (
      match (on_size_error, not_on_size_error) with
      | None, None ->
          static_compute_effect declarations stmt.loc bindings expr
            (dest :: extra_dests)
      | _ ->
          StaticDiagnostics
            [ arithmetic_size_handler_diagnostic stmt.loc "COMPUTE" ])
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ } -> (
      match (on_size_error, not_on_size_error) with
      | None, None ->
          static_arithmetic_update_effect declarations stmt.loc bindings `Add source
            dest
      | _ ->
          StaticDiagnostics [ arithmetic_size_handler_diagnostic stmt.loc "ADD" ])
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } -> (
      match (on_size_error, not_on_size_error) with
      | None, None ->
          static_arithmetic_update_effect declarations stmt.loc bindings `Subtract
            source dest
      | _ ->
          StaticDiagnostics
            [ arithmetic_size_handler_diagnostic stmt.loc "SUBTRACT" ])
  | _ ->
      StaticDiagnostics
        [
          perform_static_until_diagnostic stmt.loc
            (Printf.sprintf "%s is not statically interpretable"
               (Cabol_common.Ast_pp.show_statement stmt.node));
        ]

let rec statement_has_loop_scoped_exit_perform stmt =
  match stmt.node with
  | ExitPerformStmt -> true
  | ExitPerformCycleStmt ->
      (* Lane 44 r7 (G2): a CYCLE is a continue, not an exit; the
         CYCLE lowering refuses it loudly. *)
      false
  | IfStmt { then_stmts; else_stmts; _ } ->
      body_has_loop_scoped_exit_perform then_stmts
      ||
      (match else_stmts with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_value, stmts) -> body_has_loop_scoped_exit_perform stmts)
        when_clauses
      ||
      (match when_other with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> body_has_loop_scoped_exit_perform arm.arm_stmts)
        arms
      ||
      (match when_other with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | PerformStmt _ -> false
  | _ -> false

and body_has_loop_scoped_exit_perform body =
  List.exists statement_has_loop_scoped_exit_perform body

let rec statement_has_nested_loop_scoped_exit_perform stmt =
  match stmt.node with
  | ExitPerformStmt -> false
  | ExitPerformCycleStmt -> false
  | IfStmt { then_stmts; else_stmts; _ } ->
      body_has_loop_scoped_exit_perform then_stmts
      ||
      (match else_stmts with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_value, stmts) -> body_has_loop_scoped_exit_perform stmts)
        when_clauses
      ||
      (match when_other with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> body_has_loop_scoped_exit_perform arm.arm_stmts)
        arms
      ||
      (match when_other with
      | Some stmts -> body_has_loop_scoped_exit_perform stmts
      | None -> false)
  | PerformStmt _ -> false
  | _ -> false

and body_has_nested_loop_scoped_exit_perform body =
  List.exists statement_has_nested_loop_scoped_exit_perform body

type planned_loop_body =
  | LoopContinues of Cabol_common.Ast.statement node list * (string * int) list
  | LoopExits of Cabol_common.Ast.statement node list * (string * int) list
  | LoopBodyDiagnostics of diagnostic list

let dynamic_loop_statement_effect conditions declarations bindings stmt =
  match stmt.node with
  | MoveDisclosureStmt (_source, target) -> (
      match decl_of_operand declarations target with
      | Some decl when decl.storage = Ledger -> StaticBindings bindings
      | _ -> static_statement_effect conditions declarations bindings stmt)
  | _ -> static_statement_effect conditions declarations bindings stmt

let rec plan_loop_body ~statement_effect ~require_static_effects
    ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations conditions
    bindings body =
  let rec loop acc current_bindings = function
    | [] -> LoopContinues (acc, current_bindings)
    | stmt :: rest -> (
        let later_nested_exit = body_has_nested_loop_scoped_exit_perform rest in
        match
          plan_loop_statement ~statement_effect ~require_static_effects
            ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations
            conditions current_bindings stmt ~later_nested_exit
        with
        | LoopBodyDiagnostics diags -> LoopBodyDiagnostics diags
        | LoopExits (planned, next_bindings) ->
            LoopExits (acc @ planned, next_bindings)
        | LoopContinues (planned, next_bindings) ->
            loop (acc @ planned) next_bindings rest)
  in
  loop [] bindings body

and plan_loop_statement ~statement_effect ~require_static_effects
    ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations conditions
    bindings stmt ~later_nested_exit =
  match stmt.node with
  | ExitPerformStmt -> LoopExits ([], bindings)
  | ExitPerformCycleStmt ->
      (* Lane 44 r7 (G2): CYCLE is not supported on the Midnight
         target (mirrors the circuit-exit refusals below). *)
      LoopBodyDiagnostics [ exit_perform_cycle_diagnostic stmt.loc ]
  | AcceptStmt ->
      LoopBodyDiagnostics [ circuit_exit_inside_loop_diagnostic stmt.loc "ACCEPT" ]
  | ExitCircuitStmt ->
      LoopBodyDiagnostics
        [ circuit_exit_inside_loop_diagnostic stmt.loc "EXIT-CIRCUIT" ]
  | GobackStmt None ->
      LoopBodyDiagnostics [ circuit_exit_inside_loop_diagnostic stmt.loc "GOBACK" ]
  | GobackStmt (Some _) ->
      LoopBodyDiagnostics
        [ circuit_exit_inside_loop_diagnostic stmt.loc "GOBACK RETURNING" ]
  | IfStmt { condition; then_stmts; else_stmts } ->
      let branch_has_exit =
        body_has_loop_scoped_exit_perform then_stmts
        ||
        match else_stmts with
        | Some stmts -> body_has_loop_scoped_exit_perform stmts
        | None -> false
      in
      if branch_has_exit || require_static_effects || later_nested_exit then
        match bool_of_condition declarations conditions bindings condition with
        | Some true ->
            let require_static_effects =
              require_static_effects || later_nested_exit
            in
            plan_loop_body ~statement_effect ~require_static_effects
              ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations
              conditions bindings then_stmts
        | Some false ->
            let require_static_effects =
              require_static_effects || later_nested_exit
            in
            let branch = Option.value else_stmts ~default:[] in
            plan_loop_body ~statement_effect ~require_static_effects
              ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations
              conditions bindings branch
        | None when allow_runtime_if_exit ->
            LoopContinues
              ( [ stmt ],
                remove_int_bindings bindings
                  (statement_assigned_identifiers conditions stmt) )
        | None ->
            let diagnostic =
              if branch_has_exit || later_nested_exit then
                nested_exit_perform_diagnostic stmt.loc
              else
                perform_static_until_diagnostic stmt.loc
                  "IF condition is not a static integer comparison"
            in
            LoopBodyDiagnostics [ diagnostic ]
      else
        LoopContinues
          ( [ stmt ],
            remove_int_bindings bindings
              (statement_assigned_identifiers conditions stmt) )
  | EvaluateStmt { expr; when_clauses; when_other } ->
      let branch_has_exit =
        List.exists
          (fun (_value, stmts) -> body_has_loop_scoped_exit_perform stmts)
          when_clauses
        ||
        match when_other with
        | Some stmts -> body_has_loop_scoped_exit_perform stmts
        | None -> false
      in
      if branch_has_exit || require_static_effects || later_nested_exit then
        match
          select_static_evaluate_body declarations conditions bindings expr
            when_clauses when_other
        with
        | StaticEvaluateBody branch ->
            let require_static_effects =
              require_static_effects || later_nested_exit
            in
            plan_loop_body ~statement_effect ~require_static_effects
              ~allow_runtime_if_exit ~allow_runtime_evaluate_exit declarations
              conditions bindings branch
        | StaticEvaluateUndecidable when allow_runtime_evaluate_exit ->
            LoopContinues
              ( [ stmt ],
                remove_int_bindings bindings
                  (statement_assigned_identifiers conditions stmt) )
        | StaticEvaluateUndecidable ->
            let diagnostic =
              if branch_has_exit || later_nested_exit then
                nested_exit_perform_diagnostic stmt.loc
              else
                perform_static_until_diagnostic stmt.loc
                  "EVALUATE branch is not statically decidable"
            in
            LoopBodyDiagnostics [ diagnostic ]
      else
        LoopContinues
          ( [ stmt ],
            remove_int_bindings bindings
              (statement_assigned_identifiers conditions stmt) )
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      let branch_has_exit =
        List.exists
          (fun arm -> body_has_loop_scoped_exit_perform arm.arm_stmts)
          arms
        ||
        match when_other with
        | Some stmts -> body_has_loop_scoped_exit_perform stmts
        | None -> false
      in
      if branch_has_exit || require_static_effects || later_nested_exit then
        if allow_runtime_evaluate_exit then
          LoopContinues
            ( [ stmt ],
              remove_int_bindings bindings
                (statement_assigned_identifiers conditions stmt) )
        else
          LoopBodyDiagnostics [ nested_exit_perform_diagnostic stmt.loc ]
      else
        LoopContinues
          ( [ stmt ],
            remove_int_bindings bindings
              (statement_assigned_identifiers conditions stmt) )
  | _ when statement_has_loop_scoped_exit_perform stmt ->
      LoopBodyDiagnostics [ nested_exit_perform_diagnostic stmt.loc ]
  | _ -> (
      match statement_effect conditions declarations bindings stmt with
      | StaticBindings next_bindings ->
          LoopContinues ([ stmt ], next_bindings)
      | StaticDiagnostics diags ->
          if require_static_effects then LoopBodyDiagnostics diags
          else if later_nested_exit then
            LoopBodyDiagnostics [ nested_exit_perform_diagnostic stmt.loc ]
          else LoopContinues ([ stmt ], bindings))

let plan_static_loop_body ~require_static_effects declarations conditions bindings
    body =
  plan_loop_body ~statement_effect:static_statement_effect
    ~require_static_effects ~allow_runtime_if_exit:false
    ~allow_runtime_evaluate_exit:false declarations conditions bindings body

let plan_dynamic_loop_body declarations conditions bindings body =
  plan_loop_body ~statement_effect:dynamic_loop_statement_effect
    ~require_static_effects:false ~allow_runtime_if_exit:true
    ~allow_runtime_evaluate_exit:true declarations conditions bindings body

let perform_varying_values declarations conditions initial_bindings loc varying from by
    until =
  match
    ( int_of_operand declarations initial_bindings from.node,
      int_of_operand declarations initial_bindings by.node )
  with
  | None, _ ->
      PerformDiagnostics
        [ perform_static_varying_diagnostic loc "FROM value is not a static integer" ]
  | _, None ->
      PerformDiagnostics
        [ perform_static_varying_diagnostic loc "BY value is not a static integer" ]
  | Some _start, Some 0 ->
      PerformDiagnostics
        [ perform_static_varying_diagnostic loc "BY value must not be zero" ]
  | Some start, Some step ->
      let rec loop acc current remaining =
        let bindings = set_int_binding initial_bindings varying current in
        match bool_of_condition declarations conditions bindings until with
        | None ->
            PerformDiagnostics
              [
                perform_static_varying_diagnostic loc
                  "UNTIL condition is not a static integer comparison over the varying identifier";
              ]
        | Some true -> PerformValues (List.rev acc)
        | Some false when remaining = 0 ->
            PerformDiagnostics
              [ perform_unroll_limit_diagnostic loc max_perform_unroll ]
        | Some false -> (
            match fold_int_arithmetic Add current step with
            | Some next -> loop (current :: acc) next (remaining - 1)
            | None ->
                PerformDiagnostics
                  [
                    perform_static_varying_diagnostic loc
                      "PERFORM VARYING counter overflow: folded value is \
                       outside the OCaml int range";
                  ])
      in
      loop [] start max_perform_unroll

let perform_until_bodies declarations conditions initial_bindings loc until body =
  let rec loop bindings acc remaining =
    match bool_of_condition declarations conditions bindings until with
    | None ->
        PerformUntilDiagnostics
          [
            perform_static_until_diagnostic loc
              "UNTIL condition is not a static integer comparison";
          ]
    | Some true -> PerformUntilBodies (List.rev acc)
    | Some false when remaining = 0 ->
        PerformUntilDiagnostics
          [ perform_until_unroll_limit_diagnostic loc max_perform_unroll ]
    | Some false -> (
        match
          plan_static_loop_body ~require_static_effects:true declarations
            conditions bindings body
        with
        | LoopBodyDiagnostics diags -> PerformUntilDiagnostics diags
        | LoopExits (planned_body, _next_bindings) ->
            PerformUntilBodies (List.rev (planned_body :: acc))
        | LoopContinues (planned_body, next_bindings) ->
            loop next_bindings (planned_body :: acc) (remaining - 1))
  in
  loop initial_bindings [] max_perform_unroll

let fresh_loop_temp env prefix =
  incr env.snapshot_counter;
  Printf.sprintf "__%s_%d" prefix !(env.snapshot_counter)

(* MZK-O S2/S3: every synthetic loop/inspect temporary is registered with
   its exact Compact type so the direct-ZKIR plan can declare it as a
   synthetic value (working storage) instead of deferring with
   MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE. The Compact path
   is unaffected: it renders the Assign statements, never this registry. *)
let register_loop_temp env loc name typ =
  env.loop_temps :=
    {
      synthetic_source_name = name;
      synthetic_compact_name = name;
      synthetic_type = typ;
      synthetic_storage = Working;
      synthetic_kind = LoopTemp;
      synthetic_loc = loc;
    }
    :: !(env.loop_temps)

let fresh_loop_temp_typed env loc prefix typ =
  let name = fresh_loop_temp env prefix in
  register_loop_temp env loc name typ;
  name

let dynamic_loop_target_diagnostic loop_diagnostic loc target reason =
  loop_diagnostic loc
    (Printf.sprintf "%s cannot be conditionally updated in a bounded dynamic loop: %s"
       (Cabol_common.Ast_pp.show_operand target)
       reason)

let dynamic_loop_target_decl loop_diagnostic declarations loc target =
  match target with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      match decl_of_operand declarations target with
      | Some decl when decl.storage = Working -> (Some decl, [])
      | Some decl ->
          ( None,
            [
              dynamic_loop_target_diagnostic loop_diagnostic loc target
                (Printf.sprintf "%s is %s storage, not WORKING-STORAGE"
                   decl.source_name (storage_to_string decl.storage));
            ] )
      | None ->
          ( None,
            [
              dynamic_loop_target_diagnostic loop_diagnostic loc target
                "target is not declared";
            ]
          ))
  | OpArrayAccess _ | OpQualifiedArray _ | OpLiteral _ | OpInteger _ | OpBool _
  | OpFunctionCall _ | OpDecimal _ ->
      ( None,
        [
          dynamic_loop_target_diagnostic loop_diagnostic loc target
            "target is not a simple identifier or qualified elementary field";
        ] )

let mark_dynamic_loop_assignment env (decl : declaration) =
  Hashtbl.replace env.assigned_values decl.compact_name ();
  Hashtbl.remove env.static_values decl.compact_name;
  Hashtbl.remove env.static_int_values decl.compact_name;
  clear_static_array_values env decl.compact_name

let mark_dynamic_disclosure_assignment env target_decl =
  Option.iter
    (fun (decl : declaration) ->
      Hashtbl.replace env.assigned_values decl.compact_name ();
      Hashtbl.remove env.static_values decl.compact_name;
      Hashtbl.remove env.static_int_values decl.compact_name;
      clear_static_array_values env decl.compact_name)
    target_decl

let dynamic_loop_conditional_assign loop_diagnostic env declarations loc active
    target rhs =
  match dynamic_loop_target_decl loop_diagnostic declarations loc target with
  | None, diags -> ([], diags)
  | Some decl, _ ->
      mark_dynamic_loop_assignment env decl;
      let target_expr = expression_of_operand declarations target in
      let source =
        expression
          ~checked:
            (Printf.sprintf "(%s ? %s : %s)" active.compact_checked
               rhs.compact_checked target_expr.compact_checked)
          rhs.source
          (Printf.sprintf "(%s ? %s : %s)" active.compact rhs.compact
             target_expr.compact)
      in
      ([ Assign { target = target_expr; source; disclosure = false; loc } ], [])

let dynamic_loop_set_varying env declarations loc active varying current =
  dynamic_loop_conditional_assign perform_static_varying_diagnostic env
    declarations loc active
    (OpIdentifier varying)
    (expression (string_of_int current) (string_of_int current))

let dynamic_loop_set_varying_expr env declarations loc active varying value_expr =
  dynamic_loop_conditional_assign perform_static_varying_diagnostic env
    declarations loc active (OpIdentifier varying) value_expr

let dynamic_loop_active_assign env loc previous_active until_expr =
  let active_name = fresh_loop_temp_typed env loc "perform_active" "Boolean" in
  let active_expr = expression active_name active_name in
  let source =
    expression
      (Printf.sprintf "%s && NOT %s" previous_active.source until_expr.source)
      (Printf.sprintf "(%s && !(%s))" previous_active.compact
         until_expr.compact)
  in
  ([ Assign { target = active_expr; source; disclosure = false; loc } ], active_expr)

let dynamic_loop_and left right =
  expression
    (Printf.sprintf "%s AND %s" left.source right.source)
    (Printf.sprintf "(%s && (%s))" left.compact right.compact)

let dynamic_loop_and_not left right =
  expression
    (Printf.sprintf "%s AND NOT %s" left.source right.source)
    (Printf.sprintf "(%s && !(%s))" left.compact right.compact)

let dynamic_loop_temp_assign env loc prefix typ source =
  let temp_name = fresh_loop_temp_typed env loc prefix typ in
  let temp_expr = expression temp_name temp_name in
  ([ Assign { target = temp_expr; source; disclosure = false; loc } ], temp_expr)

let dynamic_loop_next_index env loc index_type active current step =
  let index_kind = kind_of_compact_type index_type in
  let checked_step =
    maybe_wrap_checked "+" index_kind
      (Printf.sprintf "(%s + %s)" current.compact_checked step.compact_checked)
  in
  let source =
    expression
      ~checked:
        (Printf.sprintf "(%s ? %s : %s)" active.compact_checked checked_step
           current.compact_checked)
      (Printf.sprintf "%s + %s" current.source step.source)
      (Printf.sprintf "(%s ? (%s + %s) : %s)" active.compact
         current.compact step.compact current.compact)
  in
  dynamic_loop_temp_assign env loc "perform_index" index_type source

let dynamic_loop_zero_step_check loc step =
  [
    If
      {
        condition =
          expression "PERFORM VARYING runtime BY zero check"
            (Printf.sprintf "%s == 0" step.compact);
        then_body =
          [
            Reject
              {
                code = "PERFORM-ZERO-STEP";
                reason = Some "PERFORM VARYING BY value must not be zero";
                loc;
              };
          ];
        else_body = [];
        loc;
      };
  ]

let lower_dynamic_loop_set_condition loop_diagnostic env declarations conditions
    loc active condition_name bool_val =
  let source, target =
    match find_condition conditions condition_name with
    | Some condition ->
        ( (if bool_val then condition_value_operand condition.condition_value
           else OpLiteral ""),
          operand_of_grouped_name condition.field_name condition.field_group_path
        )
    | None -> (OpBool bool_val, OpIdentifier condition_name)
  in
  let target_decl = decl_of_operand declarations target in
  let assignment_diags =
    validate_assignment_source declarations loc target_decl source
    @ disclosure_diagnostics loc target_decl false
  in
  if assignment_diags <> [] then ([], assignment_diags)
  else
    dynamic_loop_conditional_assign loop_diagnostic env declarations loc active
      target (expression_of_operand declarations source)

let dynamic_loop_occurs_binding_for_decl env (decl : declaration) =
  env.occurs_bindings
  |> List.find_opt (fun binding ->
       String.equal
         (normalized_name binding.occurs_name)
         (normalized_name decl.source_name)
       && same_group_path binding.occurs_group_path decl.group_path)

let dynamic_loop_static_array_override env (decl : declaration) index =
  match Hashtbl.find_opt env.static_array_values decl.compact_name with
  | None -> None
  | Some values -> Hashtbl.find_opt values index

let dynamic_loop_repeated_value_of_decl (decl : declaration) =
  match decl.value with
  | Some (OpInteger _ as op) -> Some op
  | Some (OpBool _ as op) -> Some op
  | Some (OpLiteral lit as op) -> (
      match bytes_width decl.value_type.compact_type with
      | Some width when String.length lit = width -> Some op
      | None -> Some op
      | _ -> None)
  | Some _ -> None
  | None -> (
      match kind_of_compact_type decl.value_type.compact_type with
      | KindUint -> Some (OpInteger 0)
      | KindBytes _ -> (
        match bytes_width decl.value_type.compact_type with
        | Some width -> (
            match zero_bytes_or_none width with
            | Some zeros -> Some (OpLiteral zeros)
            | None -> None)
        | None -> Some (OpLiteral ""))
      | KindBool -> Some (OpBool false)
      | KindField -> Some (OpInteger 0)
      | KindUnknown -> None)

let dynamic_loop_occurs_value env (decl : declaration) index =
  match dynamic_loop_static_array_override env decl index with
  | Some value -> Some value
  | None ->
      if static_array_index_unknown env decl.compact_name index then None
      else dynamic_loop_repeated_value_of_decl decl

let dynamic_loop_occurs_values env (decl : declaration) binding =
  let rec collect index acc =
    if index > binding.occurs_count then Some (List.rev acc)
    else
      match dynamic_loop_occurs_value env decl index with
      | Some value -> collect (index + 1) ((index, value) :: acc)
      | None -> None
  in
  collect 1 []

let dynamic_loop_occurs_conditional_expression declarations decl display_name
    index_expr values =
  let value_expr value =
    expression_of_operand_with_type declarations decl.value_type.compact_type
      value
  in
  let rec compact_of_values = function
    | [] -> None
    | [ (_index, value) ] -> Some (value_expr value).compact
    | (index, value) :: rest -> (
        match compact_of_values rest with
        | Some rest_compact ->
            Some
              (Printf.sprintf "(%s == %d ? %s : %s)" index_expr.compact
                 index (value_expr value).compact rest_compact)
        | None -> None)
  in
  Option.map
    (fun compact ->
      expression
        (Printf.sprintf "%s(%s)" display_name index_expr.source)
        compact)
    (compact_of_values values)

let dynamic_loop_occurs_range_guard loc active display_name index_expr occurs_count =
  let reason =
    Printf.sprintf "OCCURS index for %s must be between 1 and %d" display_name
      occurs_count
  in
  If
    {
      condition =
        expression "active OCCURS index range check"
          (Printf.sprintf "(%s && (%s < 1 || %s > %d))" active.compact
             index_expr.compact index_expr.compact occurs_count);
      then_body =
        [ Reject { code = "OCCURS-INDEX-RANGE"; reason = Some reason; loc } ];
      else_body = [];
      loc;
    }

let fixed_byte_index_access declarations = function
  | OpArrayAccess (id, [ index ]) -> (
      match find_decl declarations id with
      | Some ({ map_of = None; _ } as decl)
        when (not (declaration_is_occurs decl))
             && Option.is_some (bytes_width decl.value_type.compact_type) ->
          Option.map
            (fun width -> (decl, width, index))
            (bytes_width decl.value_type.compact_type)
      | _ -> None)
  | OpQualifiedArray (_field, _record, [ index ]) as op -> (
      match decl_of_operand declarations op with
      | Some ({ map_of = None; _ } as decl)
        when (not (declaration_is_occurs decl))
             && Option.is_some (bytes_width decl.value_type.compact_type) ->
          Option.map
            (fun width -> (decl, width, index))
            (bytes_width decl.value_type.compact_type)
      | _ -> None)
  | OpArrayAccess _ | OpQualifiedArray _ | OpIdentifier _ | OpQualified _
  | OpQualifiedMulti _ | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ | OpDecimal _
    ->
      None

let linkage_occurs_vector_index_access declarations = function
  | OpArrayAccess (id, [ index ]) -> (
      match find_decl declarations id with
      | Some ({ storage = Linkage; map_of = None; occurs = Some (count, _); _ } as decl)
        when Option.is_some (vector_element_type decl.value_type.compact_type) ->
          Some (decl, count, index)
      | _ -> None)
  | OpQualifiedArray (_field, _record, [ index ]) as op -> (
      match decl_of_operand declarations op with
      | Some ({ storage = Linkage; map_of = None; occurs = Some (count, _); _ } as decl)
        when Option.is_some (vector_element_type decl.value_type.compact_type) ->
          Some (decl, count, index)
      | _ -> None)
  | OpArrayAccess _ | OpQualifiedArray _ | OpIdentifier _ | OpQualified _
  | OpQualifiedMulti _ | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ | OpDecimal _
    ->
      None

let zero_based_byte_index_compact index index_expr =
  match index with
  | OpInteger n -> string_of_int (n - 1)
  | OpLiteral lit -> (
      match int_of_string_opt lit with
      | Some n -> string_of_int (n - 1)
      | None -> Printf.sprintf "(%s - 1)" index_expr.compact)
  | OpDecimal (v, 0) -> string_of_int (v - 1)
  | OpDecimal _ ->
      Printf.sprintf "(%s - 1)" index_expr.compact
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ | OpBool _ | OpFunctionCall _ ->
      Printf.sprintf "(%s - 1)" index_expr.compact

let fixed_byte_index_expression op (decl : declaration) index index_expr =
  expression
    (Cabol_common.Ast_pp.show_operand op)
    (Printf.sprintf "%s[%s]" decl.compact_name
       (zero_based_byte_index_compact index index_expr))

let fixed_byte_index_range_guard ?active loc (decl : declaration) width index_expr =
  let reason =
    Printf.sprintf "byte index for %s must be between 1 and %d"
      decl.source_name width
  in
  let range_check =
    Printf.sprintf "(%s < 1 || %s > %d)" index_expr.compact
      index_expr.compact width
  in
  let condition =
    match active with
    | None -> range_check
    | Some active -> Printf.sprintf "(%s && %s)" active.compact range_check
  in
  If
    {
      condition = expression "byte index range check" condition;
      then_body =
        [ Reject { code = "BYTE-INDEX-RANGE"; reason = Some reason; loc } ];
      else_body = [];
      loc;
    }

let linkage_occurs_vector_index_expression op (decl : declaration) index
    index_expr =
  expression
    (Cabol_common.Ast_pp.show_operand op)
    (Printf.sprintf "%s[%s]" decl.compact_name
       (zero_based_byte_index_compact index index_expr))

let linkage_occurs_vector_index_range_guard ?active loc (decl : declaration)
    count index_expr =
  let reason =
    Printf.sprintf "OCCURS index for %s must be between 1 and %d"
      decl.source_name count
  in
  let range_check =
    Printf.sprintf "(%s < 1 || %s > %d)" index_expr.compact
      index_expr.compact count
  in
  let condition =
    match active with
    | None -> range_check
    | Some active -> Printf.sprintf "(%s && %s)" active.compact range_check
  in
  If
    {
      condition = expression "OCCURS index range check" condition;
      then_body =
        [ Reject { code = "OCCURS-INDEX-RANGE"; reason = Some reason; loc } ];
      else_body = [];
      loc;
    }

let vector_index_is_statically_in_range index count =
  let index =
    match index with
    | OpInteger n -> Some n
    | OpLiteral text -> int_of_string_opt text
    | _ -> None
  in
  match index with Some n -> n >= 1 && n <= count | None -> false

let vector_index_range_guards loc decl count index index_expr =
  if vector_index_is_statically_in_range index count then []
  else [ linkage_occurs_vector_index_range_guard loc decl count index_expr ]

type dynamic_loop_guarded_operand = {
  dynamic_operand_expr : expression;
  dynamic_operand_guards : statement list;
  dynamic_operand_private : bool;
  dynamic_operand_diags : diagnostic list;
}

let dynamic_loop_plain_guarded_operand env declarations op =
  {
    dynamic_operand_expr = expression_of_operand declarations op;
    dynamic_operand_guards = [];
    dynamic_operand_private = operand_is_private env declarations op;
    dynamic_operand_diags = [];
  }

let dynamic_loop_occurs_guarded_operand env declarations loc active display_name
    decl binding index =
  let source_private =
    operand_decl_is_private env decl || operand_is_private env declarations index
  in
  let storage_diags =
    match decl.storage with
    | Working -> []
    | _ ->
        [
          static_occurs_array_diagnostic loc display_name
            (Printf.sprintf "%s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
  in
  let index_expr = expression_of_operand declarations index in
  match (storage_diags, dynamic_loop_occurs_values env decl binding) with
  | [], Some values -> (
      match
        dynamic_loop_occurs_conditional_expression declarations decl
          display_name index_expr values
      with
      | Some source ->
          {
            dynamic_operand_expr = source;
            dynamic_operand_guards =
              [
                dynamic_loop_occurs_range_guard loc active display_name
                  index_expr binding.occurs_count;
              ];
            dynamic_operand_private = source_private;
            dynamic_operand_diags = [];
          }
      | None ->
          {
            dynamic_operand_expr = expression_of_operand declarations (OpInteger 0);
            dynamic_operand_guards = [];
            dynamic_operand_private = source_private;
            dynamic_operand_diags =
              [
                static_occurs_array_diagnostic loc display_name
                  "the table has no materializable occurrence values";
              ];
          })
  | diags, Some _ ->
      {
        dynamic_operand_expr = expression_of_operand declarations (OpInteger 0);
        dynamic_operand_guards = [];
        dynamic_operand_private = source_private;
        dynamic_operand_diags = diags;
      }
  | diags, None ->
      {
        dynamic_operand_expr = expression_of_operand declarations (OpInteger 0);
        dynamic_operand_guards = [];
        dynamic_operand_private = source_private;
        dynamic_operand_diags =
          diags
          @ [
              static_occurs_array_diagnostic loc display_name
                "not every occurrence has a static local value";
            ];
      }

let rec dynamic_loop_guarded_operand_expression env declarations loc active op =
  match op with
  | OpFunctionCall (fname, args) ->
      let guarded_args =
        args
        |> List.map
             (dynamic_loop_guarded_operand_expression env declarations loc active)
      in
      {
        dynamic_operand_expr =
          expression
            (Cabol_common.Ast_pp.show_operand op)
            (compact_of_function_call declarations fname args
               (List.map
                  (fun arg -> arg.dynamic_operand_expr.compact)
                  guarded_args));
        dynamic_operand_guards =
          List.concat_map
            (fun arg -> arg.dynamic_operand_guards)
            guarded_args;
        dynamic_operand_private =
          List.exists
            (fun arg -> arg.dynamic_operand_private)
            guarded_args;
        dynamic_operand_diags =
          List.concat_map
            (fun arg -> arg.dynamic_operand_diags)
            guarded_args;
      }
  | OpArrayAccess (id, [ key ]) -> (
      match find_decl declarations id with
      | Some { map_of = Some map_decl; compact_name; _ } ->
          let key_read =
            dynamic_loop_guarded_operand_expression env declarations loc active
              key
          in
          let key_expr =
            match
              ( key_read.dynamic_operand_guards,
                key_read.dynamic_operand_diags )
            with
            | [], [] ->
                expression_of_operand_with_type declarations
                  (compact_type_of_map_type map_decl.key_type)
                  key
            | _ -> key_read.dynamic_operand_expr
          in
          {
            dynamic_operand_expr = map_lookup_expression compact_name key_expr;
            dynamic_operand_guards = key_read.dynamic_operand_guards;
            dynamic_operand_private = key_read.dynamic_operand_private;
            dynamic_operand_diags = key_read.dynamic_operand_diags;
          }
      | Some decl -> (
          match fixed_byte_index_access declarations op with
          | Some (decl, width, index) ->
              let index_read =
                dynamic_loop_guarded_operand_expression env declarations loc
                  active index
              in
              {
                dynamic_operand_expr =
                  fixed_byte_index_expression op decl index
                    index_read.dynamic_operand_expr;
                dynamic_operand_guards =
                  index_read.dynamic_operand_guards
                  @ [
                      fixed_byte_index_range_guard ~active loc decl width
                        index_read.dynamic_operand_expr;
                    ];
                dynamic_operand_private =
                  operand_decl_is_private env decl
                  || index_read.dynamic_operand_private;
                dynamic_operand_diags = index_read.dynamic_operand_diags;
              }
          | None -> (
              match linkage_occurs_vector_index_access declarations op with
              | Some (decl, count, index) ->
                  let index_read =
                    dynamic_loop_guarded_operand_expression env declarations loc
                      active index
                  in
                  {
                    dynamic_operand_expr =
                      linkage_occurs_vector_index_expression op decl index
                        index_read.dynamic_operand_expr;
                    dynamic_operand_guards =
                      index_read.dynamic_operand_guards
                      @ [
                          linkage_occurs_vector_index_range_guard ~active loc
                            decl count index_read.dynamic_operand_expr;
                        ];
                    dynamic_operand_private =
                      operand_decl_is_private env decl
                      || index_read.dynamic_operand_private;
                    dynamic_operand_diags = index_read.dynamic_operand_diags;
                  }
              | None -> (
                  match dynamic_loop_occurs_binding_for_decl env decl with
                  | Some binding ->
                      dynamic_loop_occurs_guarded_operand env declarations loc
                        active id decl binding key
                  | None ->
                      dynamic_loop_plain_guarded_operand env declarations op)))
      | None -> dynamic_loop_plain_guarded_operand env declarations op)
  | OpQualifiedArray (field, record, [ index ]) -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, [ index ])) with
      | Some decl -> (
          match
            fixed_byte_index_access declarations
              (OpQualifiedArray (field, record, [ index ]))
          with
          | Some (decl, width, index) ->
              let index_read =
                dynamic_loop_guarded_operand_expression env declarations loc
                  active index
              in
              {
                dynamic_operand_expr =
                  fixed_byte_index_expression op decl index
                    index_read.dynamic_operand_expr;
                dynamic_operand_guards =
                  index_read.dynamic_operand_guards
                  @ [
                      fixed_byte_index_range_guard ~active loc decl width
                        index_read.dynamic_operand_expr;
                    ];
                dynamic_operand_private =
                  operand_decl_is_private env decl
                  || index_read.dynamic_operand_private;
                dynamic_operand_diags = index_read.dynamic_operand_diags;
              }
          | None -> (
              match
                linkage_occurs_vector_index_access declarations
                  (OpQualifiedArray (field, record, [ index ]))
              with
              | Some (decl, count, index) ->
                  let index_read =
                    dynamic_loop_guarded_operand_expression env declarations loc
                      active index
                  in
                  {
                    dynamic_operand_expr =
                      linkage_occurs_vector_index_expression op decl index
                        index_read.dynamic_operand_expr;
                    dynamic_operand_guards =
                      index_read.dynamic_operand_guards
                      @ [
                          linkage_occurs_vector_index_range_guard ~active loc
                            decl count index_read.dynamic_operand_expr;
                        ];
                    dynamic_operand_private =
                      operand_decl_is_private env decl
                      || index_read.dynamic_operand_private;
                    dynamic_operand_diags = index_read.dynamic_operand_diags;
                  }
              | None -> (
                  match dynamic_loop_occurs_binding_for_decl env decl with
                  | Some binding ->
                      dynamic_loop_occurs_guarded_operand env declarations loc
                        active field decl binding index
                  | None ->
                      dynamic_loop_plain_guarded_operand env declarations op)))
      | None -> dynamic_loop_plain_guarded_operand env declarations op)
  | OpArrayAccess _ | OpQualifiedArray _ | OpIdentifier _ | OpQualified _
  | OpQualifiedMulti _ | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ ->
      dynamic_loop_plain_guarded_operand env declarations op

(* R7-FOLLOWUP-2: [?checked] carries the .compact-FILE rendering; call
   sites composing parts that can nest Uint arithmetic MUST pass the
   checked twin (composed from parts' [compact_checked]), or nested
   casts are lost and compactc rejects the file. Sites whose parts are
   operand leaves may omit it (checked defaults to compact). *)
let combine_dynamic_loop_guarded_operands source compact ?checked parts =
  {
    dynamic_operand_expr = expression ?checked source compact;
    dynamic_operand_guards =
      List.concat_map
        (fun part -> part.dynamic_operand_guards)
        parts;
    dynamic_operand_private =
      List.exists
        (fun part -> part.dynamic_operand_private)
        parts;
    dynamic_operand_diags =
      List.concat_map
        (fun part -> part.dynamic_operand_diags)
        parts;
  }

let dynamic_loop_arithmetic_op_to_compact = function
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> failwith divide_not_expressible

let rec dynamic_loop_guarded_arithmetic_expression env declarations loc active
    arith =
  match arith.node with
  | AEOperand op ->
      dynamic_loop_guarded_operand_expression env declarations loc active op
  | AEBinary (left_node, op, right_node) ->
      let result_kind =
        arithmetic_result_kind
          (kind_of_arithmetic_expr declarations left_node)
          (kind_of_arithmetic_expr declarations right_node)
      in
      let left_read =
        dynamic_loop_guarded_arithmetic_expression env declarations loc active
          left_node
      in
      let right_read =
        dynamic_loop_guarded_arithmetic_expression env declarations loc active
          right_node
      in
      let op_c = dynamic_loop_arithmetic_op_to_compact op in
      let compact =
        Printf.sprintf "(%s %s %s)" left_read.dynamic_operand_expr.compact op_c
          right_read.dynamic_operand_expr.compact
      in
      let checked =
        maybe_wrap_checked op_c result_kind
          (Printf.sprintf "(%s %s %s)"
             left_read.dynamic_operand_expr.compact_checked op_c
             right_read.dynamic_operand_expr.compact_checked)
      in
      combine_dynamic_loop_guarded_operands
        (Cabol_common.Ast_pp.show_arithmetic_expr arith.node)
        compact ~checked [ left_read; right_read ]
  | AELengthOf id ->
      let op = OpIdentifier id in
      {
        dynamic_operand_expr =
          expression
            (Cabol_common.Ast_pp.show_arithmetic_expr arith.node)
            (Printf.sprintf "%s.length" (compact_name_of_identifier id));
        dynamic_operand_guards = [];
        dynamic_operand_private = operand_is_private env declarations op;
        dynamic_operand_diags = [];
      }

let dynamic_loop_guarded_condition_expression env declarations conditions active
    (condition_node : condition node) =
  let rec lower (condition_node : condition node) =
    let condition = condition_node.node in
    let condition_source = Cabol_common.Ast_pp.show_condition condition in
    match condition with
    | CondCompare (left, op, right) ->
        let left_read =
          dynamic_loop_guarded_arithmetic_expression env declarations
            condition_node.loc active left
        in
        let right_read =
          dynamic_loop_guarded_arithmetic_expression env declarations
            condition_node.loc active right
        in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "%s %s %s" left_read.dynamic_operand_expr.compact
             (comparison_to_compact op)
             right_read.dynamic_operand_expr.compact)
          ~checked:
            (Printf.sprintf "%s %s %s"
               left_read.dynamic_operand_expr.compact_checked
               (comparison_to_compact op)
               right_read.dynamic_operand_expr.compact_checked)
          [ left_read; right_read ]
    | CondContainsOp (list, op) ->
        let op_read =
          dynamic_loop_guarded_operand_expression env declarations
            condition_node.loc active op
        in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
             op_read.dynamic_operand_expr.compact)
          [ op_read ]
    | CondIn (op, arr) ->
        let op_read =
          dynamic_loop_guarded_operand_expression env declarations
            condition_node.loc active op
        in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier arr)
             op_read.dynamic_operand_expr.compact)
          [ op_read ]
    | CondNot c ->
        let inner = lower c in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "!(%s)" inner.dynamic_operand_expr.compact)
          ~checked:(Printf.sprintf "!(%s)" inner.dynamic_operand_expr.compact_checked)
          [ inner ]
    | CondAnd (a, b) ->
        let left_read = lower a in
        let right_read = lower b in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "(%s && %s)" left_read.dynamic_operand_expr.compact
             right_read.dynamic_operand_expr.compact)
          ~checked:
            (Printf.sprintf "(%s && %s)"
               left_read.dynamic_operand_expr.compact_checked
               right_read.dynamic_operand_expr.compact_checked)
          [ left_read; right_read ]
    | CondOr (a, b) ->
        let left_read = lower a in
        let right_read = lower b in
        combine_dynamic_loop_guarded_operands condition_source
          (Printf.sprintf "(%s || %s)" left_read.dynamic_operand_expr.compact
             right_read.dynamic_operand_expr.compact)
          ~checked:
            (Printf.sprintf "(%s || %s)"
               left_read.dynamic_operand_expr.compact_checked
               right_read.dynamic_operand_expr.compact_checked)
          [ left_read; right_read ]
    | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
      ->
        {
          dynamic_operand_expr =
            expression condition_source
              (compact_of_condition declarations conditions condition);
          dynamic_operand_guards = [];
          dynamic_operand_private =
            condition_is_private env declarations conditions condition_node;
          dynamic_operand_diags = [];
        }
  in
  lower condition_node

let dynamic_loop_guarded_evaluate_value_expression env declarations conditions loc
    active (subject : identifier) (value : value_or_condition node) =
  let subject_read =
    dynamic_loop_guarded_operand_expression env declarations loc active
      (evaluate_subject_operand subject)
  in
  match value.node with
  | ValueCond op ->
      let value_read =
        dynamic_loop_guarded_operand_expression env declarations value.loc active
          op
      in
      combine_dynamic_loop_guarded_operands
        (Printf.sprintf "%s IS EQUAL TO %s"
           subject_read.dynamic_operand_expr.source
           value_read.dynamic_operand_expr.source)
        (Printf.sprintf "%s == %s" subject_read.dynamic_operand_expr.compact
           value_read.dynamic_operand_expr.compact)
        [ subject_read; value_read ]
  | RangeCond (low, high) ->
      let low_read =
        dynamic_loop_guarded_operand_expression env declarations value.loc active
          low
      in
      let high_read =
        dynamic_loop_guarded_operand_expression env declarations value.loc active
          high
      in
      combine_dynamic_loop_guarded_operands
        (Printf.sprintf "%s THRU %s" low_read.dynamic_operand_expr.source
           high_read.dynamic_operand_expr.source)
        (Printf.sprintf "(%s >= %s && %s <= %s)"
           subject_read.dynamic_operand_expr.compact
           low_read.dynamic_operand_expr.compact
           subject_read.dynamic_operand_expr.compact
           high_read.dynamic_operand_expr.compact)
        [ subject_read; low_read; high_read ]
  | Condition cond ->
      dynamic_loop_guarded_condition_expression env declarations conditions active
        cond

let mark_dynamic_loop_private_assignment env target_decl =
  Option.iter
    (fun (decl : declaration) ->
      Hashtbl.replace env.private_values decl.compact_name ())
    target_decl

let lower_dynamic_loop_move_statement loop_diagnostic env declarations loc active
    source target =
  let source_read =
    dynamic_loop_guarded_operand_expression env declarations loc active source
  in
  let target_decl = decl_of_operand declarations target in
  let diagnostics =
    source_read.dynamic_operand_diags
    @ validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
    @ validate_assignment_source declarations loc target_decl source
    @ disclosure_diagnostics loc target_decl false
  in
  if diagnostics <> [] then ([], diagnostics)
  else (
    if source_read.dynamic_operand_private then
      mark_dynamic_loop_private_assignment env target_decl;
    let assign_stmts, assign_diags =
      dynamic_loop_conditional_assign loop_diagnostic env declarations loc active
        target source_read.dynamic_operand_expr
    in
    (source_read.dynamic_operand_guards @ assign_stmts, assign_diags))

let lower_dynamic_loop_arithmetic_statement loop_diagnostic env declarations loc
    active operator source target =
  let source_read =
    dynamic_loop_guarded_operand_expression env declarations loc active
      source.node
  in
  let target_decl = decl_of_operand declarations target in
  let target_expr = expression_of_operand declarations target in
  let target_kind = kind_of_operand declarations target in
  let source_kind = kind_of_operand declarations source.node in
  let result_kind = arithmetic_result_kind target_kind source_kind in
  let source_private =
    source_read.dynamic_operand_private || operand_is_private env declarations target
  in
  let assignment_source =
    expression
      ~checked:
        (maybe_wrap_checked operator result_kind
           (Printf.sprintf "(%s %s %s)" target_expr.compact_checked operator
              source_read.dynamic_operand_expr.compact_checked))
      (Printf.sprintf "%s %s %s" target_expr.source operator
         source_read.dynamic_operand_expr.source)
      (Printf.sprintf "(%s %s %s)" target_expr.compact operator
         source_read.dynamic_operand_expr.compact)
  in
  let diagnostics =
    validate_operand_intrinsics declarations source.loc source.node
    @ validate_operand_maps declarations source.loc source.node
    @ source_read.dynamic_operand_diags
    @ validate_operand_maps declarations loc target
    @ map_arithmetic_target_diagnostics declarations loc false target
    @ validate_arithmetic_operand_kind loc target_kind
    @ validate_arithmetic_operand_kind loc source_kind
    @ validate_assignment_kind loc target_decl result_kind
    @ disclosure_diagnostics loc target_decl false
  in
  if diagnostics <> [] then ([], diagnostics)
  else (
    if source_private then mark_dynamic_loop_private_assignment env target_decl;
    let assign_stmts, assign_diags =
      dynamic_loop_conditional_assign loop_diagnostic env declarations loc active
        target assignment_source
    in
    (source_read.dynamic_operand_guards @ assign_stmts, assign_diags))

let lower_dynamic_loop_compute_statement loop_diagnostic env declarations loc
    active expr targets =
  let source_read =
    dynamic_loop_guarded_arithmetic_expression env declarations loc active expr
  in
  let target_diags =
    targets
    |> List.concat_map (fun target ->
           let target_decl =
             decl_of_operand declarations (OpIdentifier target)
           in
           validate_assignment_kind loc target_decl
             (kind_of_arithmetic_expr declarations expr)
           @ disclosure_diagnostics loc target_decl false)
  in
  let diagnostics =
    validate_arithmetic_intrinsics declarations expr
    @ validate_arithmetic_maps declarations expr
    @ source_read.dynamic_operand_diags
    @ validate_arithmetic_kinds declarations loc expr
    @ target_diags
  in
  if diagnostics <> [] then ([], diagnostics)
  else (
    if source_read.dynamic_operand_private then
      targets
      |> List.iter (fun target ->
             mark_dynamic_loop_private_assignment env
               (decl_of_operand declarations (OpIdentifier target)));
    let assign_results =
      targets
      |> List.map (fun target ->
             dynamic_loop_conditional_assign loop_diagnostic env declarations
               loc active (OpIdentifier target)
               source_read.dynamic_operand_expr)
    in
    let assign_stmts, assign_diags = List.split assign_results in
    ( source_read.dynamic_operand_guards @ List.concat assign_stmts,
      List.concat assign_diags ))

let dynamic_loop_guarded_then loc active then_body =
  [
    If
      {
        condition = active;
        then_body;
        else_body = [];
        loc;
      };
  ]

let dynamic_loop_map_value_expression declarations source_read
    (map_decl : map_decl) source =
  match source_read.dynamic_operand_guards with
  | [] ->
      expression_of_operand_with_type declarations
        (compact_type_of_map_type map_decl.value_type)
        source
  | _ -> source_read.dynamic_operand_expr

let lower_dynamic_loop_disclosure_assignment loop_diagnostic env declarations loc
    active source target =
  let source_read =
    dynamic_loop_guarded_operand_expression env declarations loc active source
  in
  let target_decl = decl_of_operand declarations target in
  let target_storage_diags =
    match target_decl with
    | Some decl when decl.storage = Ledger -> []
    | Some decl ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "MOVE ... WITH DISCLOSURE in a bounded dynamic loop may only write to LEDGER-STORAGE, but %s is %s storage"
               decl.source_name (storage_to_string decl.storage));
        ]
    | None ->
        [
          loop_diagnostic loc
            "MOVE ... WITH DISCLOSURE target is not a declared LEDGER-STORAGE item";
        ]
  in
  let diagnostics =
    target_storage_diags
    @ validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
    @ source_read.dynamic_operand_diags
    @ validate_assignment_source declarations loc target_decl source
    @ map_assignment_diagnostics declarations loc target source
    @ disclosure_diagnostics loc target_decl true
  in
  let lower_plain_assignment () =
    if diagnostics <> [] then ([], diagnostics)
    else (
      mark_dynamic_disclosure_assignment env target_decl;
      ( source_read.dynamic_operand_guards
        @ dynamic_loop_guarded_then loc active
            [
              Assign
                {
                  target = expression_of_operand declarations target;
                  source = source_read.dynamic_operand_expr;
                  disclosure = true;
                  loc;
                };
            ],
        [] ))
  in
  match target with
  | OpArrayAccess (map_name, [ key ]) -> (
      match find_decl declarations map_name with
      | Some { map_of = Some map_decl; storage = Ledger; compact_name; _ } ->
          let key_read =
            dynamic_loop_guarded_operand_expression env declarations loc active
              key
          in
          let key_expr =
            match
              ( key_read.dynamic_operand_guards,
                key_read.dynamic_operand_diags )
            with
            | [], [] ->
                expression_of_operand_with_type declarations
                  (compact_type_of_map_type map_decl.key_type)
                  key
            | _ -> key_read.dynamic_operand_expr
          in
          if diagnostics @ key_read.dynamic_operand_diags <> [] then
            ([], diagnostics @ key_read.dynamic_operand_diags)
          else (
            mark_dynamic_disclosure_assignment env target_decl;
            ( source_read.dynamic_operand_guards
              @ key_read.dynamic_operand_guards
              @ dynamic_loop_guarded_then loc active
                  [
                    MapInsert
                      {
                        map_name = compact_name;
                        key = key_expr;
                        value =
                          dynamic_loop_map_value_expression declarations
                            source_read map_decl source;
                        operation = Map_insert;
                        disclosure = true;
                        loc;
                      };
                  ],
              [] ))
      | _ -> lower_plain_assignment ())
  | _ -> lower_plain_assignment ()

let lower_dynamic_loop_arithmetic_disclosure env declarations loc active operator
    (source_operand : operand node) target =
  let source_read =
    dynamic_loop_guarded_operand_expression env declarations loc active
      source_operand.node
  in
  let target_decl = decl_of_operand declarations target in
  let target_expr = expression_of_operand declarations target in
  let target_kind = kind_of_operand declarations target in
  let source_kind = kind_of_operand declarations source_operand.node in
  let result_kind = arithmetic_result_kind target_kind source_kind in
  let assignment_source =
    expression
      ~checked:
        (maybe_wrap_checked operator result_kind
           (Printf.sprintf "(%s %s %s)" target_expr.compact_checked operator
              source_read.dynamic_operand_expr.compact_checked))
      (Printf.sprintf "%s %s %s" target_expr.source operator
         source_read.dynamic_operand_expr.source)
      (Printf.sprintf "(%s %s %s)" target_expr.compact operator
         source_read.dynamic_operand_expr.compact)
  in
  let diagnostics =
    validate_operand_intrinsics declarations source_operand.loc source_operand.node
    @ validate_operand_maps declarations source_operand.loc source_operand.node
    @ source_read.dynamic_operand_diags
    @ validate_operand_maps declarations loc target
    @ map_arithmetic_target_diagnostics declarations loc true target
    @ validate_arithmetic_operand_kind loc target_kind
    @ validate_arithmetic_operand_kind loc source_kind
    @ validate_assignment_kind loc target_decl result_kind
    @ disclosure_diagnostics loc target_decl true
  in
  let lower_plain_assignment () =
    if diagnostics <> [] then ([], diagnostics)
    else (
      mark_dynamic_disclosure_assignment env target_decl;
      ( source_read.dynamic_operand_guards
        @ dynamic_loop_guarded_then loc active
            [
              Assign
                {
                  target = target_expr;
                  source = assignment_source;
                  disclosure = true;
                  loc;
                };
            ],
        [] ))
  in
  match target with
  | OpArrayAccess (map_name, [ key ]) -> (
      match find_decl declarations map_name with
      | Some { map_of = Some map_decl; storage = Ledger; compact_name; _ } ->
          let key_read =
            dynamic_loop_guarded_operand_expression env declarations loc active
              key
          in
          let key_expr =
            match
              ( key_read.dynamic_operand_guards,
                key_read.dynamic_operand_diags )
            with
            | [], [] ->
                expression_of_operand_with_type declarations
                  (compact_type_of_map_type map_decl.key_type)
                  key
            | _ -> key_read.dynamic_operand_expr
          in
          if diagnostics @ key_read.dynamic_operand_diags <> [] then
            ([], diagnostics @ key_read.dynamic_operand_diags)
          else (
            mark_dynamic_disclosure_assignment env target_decl;
            let target_expr = map_lookup_expression compact_name key_expr in
            let assignment_source =
              expression
                (Printf.sprintf "%s %s %s" target_expr.source operator
                   source_read.dynamic_operand_expr.source)
                (Printf.sprintf "(%s %s %s)" target_expr.compact operator
                   source_read.dynamic_operand_expr.compact)
            in
            ( source_read.dynamic_operand_guards
              @ key_read.dynamic_operand_guards
              @ dynamic_loop_guarded_then loc active
                  [
                    MapInsert
                      {
                        map_name = compact_name;
                        key = key_expr;
                        value = assignment_source;
                        operation =
                          map_write_operation_of_arithmetic_operator operator;
                        disclosure = true;
                        loc;
                      };
                  ],
              [] ))
      | _ -> lower_plain_assignment ())
  | _ -> lower_plain_assignment ()

let lower_dynamic_loop_move_corresponding loop_diagnostic env declarations loc
    active src_record dest_record disclosure =
  let src_fields = declarations_under_group declarations src_record in
  let dest_fields = declarations_under_group declarations dest_record in
  let group_diags =
    (if src_fields = [] then [ move_corresponding_group_diagnostic loc src_record ]
     else [])
    @
    if dest_fields = [] then [ move_corresponding_group_diagnostic loc dest_record ]
    else []
  in
  let dest_by_name =
    dest_fields
    |> List.map (fun (d : declaration) -> (normalized_name d.source_name, d))
  in
  let matching_pairs =
    src_fields
    |> List.filter_map (fun (src : declaration) ->
         dest_by_name
         |> List.find_opt (fun (name, _dest) ->
              String.equal name (normalized_name src.source_name))
         |> Option.map (fun (_name, dest) -> (src, dest)))
  in
  let lower_pair (src, dest) =
    let source = operand_of_declaration src in
    let target = operand_of_declaration dest in
    if disclosure then
      lower_dynamic_loop_disclosure_assignment loop_diagnostic env declarations
        loc active source target
    else
      match disclosure_diagnostics loc (Some dest) false with
      | [] ->
          dynamic_loop_conditional_assign loop_diagnostic env declarations loc
            active target (expression_of_operand declarations source)
      | diags -> ([], diags)
  in
  let stmts, diags =
    matching_pairs |> List.map lower_pair |> List.split
  in
  (List.concat stmts, group_diags @ List.concat diags)

let lower_dynamic_loop_display _loop_diagnostic env declarations loc active op =
  let message =
    dynamic_loop_guarded_operand_expression env declarations loc active op
  in
  let diagnostics =
    validate_operand_intrinsics declarations loc op
    @ validate_operand_maps declarations loc op
    @ message.dynamic_operand_diags
    @
    if message.dynamic_operand_private then
      [ display_privacy_diagnostic loc op ]
    else []
  in
  if diagnostics <> [] then ([], diagnostics)
  else
    ( message.dynamic_operand_guards
      @ [
        If
          {
            condition = active;
            then_body =
              [ Display { message = message.dynamic_operand_expr; loc } ];
            else_body = [];
            loc;
          };
      ],
      [] )

let lower_dynamic_loop_data_constr_call loop_diagnostic env declarations loc active
    target using_params returning =
  let source = OpFunctionCall (target, using_params) in
  let guarded_params =
    using_params
    |> List.map
         (dynamic_loop_guarded_operand_expression env declarations loc active)
  in
  let source_expr =
    expression
      (Cabol_common.Ast_pp.show_operand source)
      (compact_of_function_call declarations target using_params
         (List.map
            (fun param -> param.dynamic_operand_expr.compact)
            guarded_params))
  in
  let source_guards =
    List.concat_map
      (fun param -> param.dynamic_operand_guards)
      guarded_params
  in
  let source_private =
    List.exists
      (fun param -> param.dynamic_operand_private)
      guarded_params
  in
  let diagnostics =
    List.concat_map (validate_operand_intrinsics declarations loc) using_params
    @ List.concat_map (validate_operand_maps declarations loc) using_params
    @ List.concat_map
        (fun param -> param.dynamic_operand_diags)
        guarded_params
    @ data_constr_call_diagnostics loc target using_params returning
    @
    match returning with
    | Some returning ->
        let target_decl =
          decl_of_operand declarations (OpIdentifier returning)
        in
        validate_assignment_source declarations loc target_decl source
        @ disclosure_diagnostics loc target_decl false
    | None -> []
  in
  match returning with
  | Some returning when diagnostics = [] ->
      (if source_private then
        mark_dynamic_loop_private_assignment env
          (decl_of_operand declarations (OpIdentifier returning)));
      let assign_stmts, assign_diags =
        dynamic_loop_conditional_assign loop_diagnostic env declarations loc active
          (OpIdentifier returning) source_expr
      in
      (source_guards @ assign_stmts, assign_diags)
  | _ -> ([], diagnostics)

let dynamic_loop_string_piece loop_diagnostic env declarations loc
    (source, delimiter) =
  let delimiter_diags =
    match delimiter with
    | None | Some DelimitedSize -> []
    | Some (DelimitedBy delimiter) ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "STRING source %s DELIMITED BY %s is not supported in a bounded dynamic loop body yet; use DELIMITED BY SIZE or move the runtime delimiter scan outside the loop"
               (Cabol_common.Ast_pp.show_operand source)
               (Cabol_common.Ast_pp.show_operand delimiter));
        ]
  in
  let source_kind = kind_of_operand declarations source in
  let source_width =
    match (source_kind, source) with
    | KindBytes (Some width), _ -> Some width
    | KindBytes None, OpLiteral lit -> Some (String.length lit)
    | _ -> None
  in
  let width_diags =
    match (source_kind, source_width) with
    | KindBytes _, Some _ -> []
    | KindBytes _, None -> [ string_unknown_width_diagnostic loc source ]
    | KindUint, _ | KindField, _ | KindBool, _ ->
        [ string_source_type_diagnostic loc source source_kind ]
    | KindUnknown, _ -> [ string_unknown_width_diagnostic loc source ]
  in
  let diagnostics =
    validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
    @ delimiter_diags @ width_diags
  in
  match source_width with
  | Some width when diagnostics = [] ->
      let expected_type = Printf.sprintf "Bytes<%d>" width in
      ( Some
          ( expression_of_operand_with_type declarations expected_type source,
            width,
            operand_is_private env declarations source ),
        [] )
  | _ -> (None, diagnostics)

let dynamic_loop_string_concat_expression source pieces =
  match pieces with
  | [ (expr, _width, _private) ] -> expr
  | _ ->
      let compact =
        pieces
        |> List.map (fun (expr, _width, _private) -> "..." ^ expr.compact)
        |> String.concat ", "
      in
      expression source (Printf.sprintf "Bytes[%s]" compact)

let dynamic_loop_show_string_source (op, delimiter) =
  let source = Cabol_common.Ast_pp.show_operand op in
  match delimiter with
  | None -> source
  | Some DelimitedSize -> source ^ " DELIMITED BY SIZE"
  | Some (DelimitedBy delimiter) ->
      Printf.sprintf "%s DELIMITED BY %s" source
        (Cabol_common.Ast_pp.show_operand delimiter)

let dynamic_loop_show_string_statement sources target =
  Printf.sprintf "STRING %s INTO %s END-STRING"
    (String.concat " " (List.map dynamic_loop_show_string_source sources))
    target

let dynamic_loop_collect_options options =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | None :: _ -> None
    | Some value :: rest -> loop (value :: acc) rest
  in
  loop [] options

type dynamic_loop_runtime_string_piece_option = {
  dynamic_runtime_piece_expr : expression;
  dynamic_runtime_piece_width : int;
  dynamic_runtime_piece_condition : string;
  dynamic_runtime_piece_private : bool;
  dynamic_runtime_piece_full_source : bool;
}

type dynamic_loop_string_pointer_context = {
  dynamic_pointer_name : string;
  dynamic_pointer_decl : declaration;
  dynamic_pointer_expr : expression;
  dynamic_pointer_static_start : int option;
}

type dynamic_loop_string_pointer_case = {
  dynamic_pointer_case_condition : string;
  dynamic_pointer_case_target_expr : expression;
  dynamic_pointer_case_width : int;
  dynamic_pointer_case_needs_target : bool;
}

let dynamic_loop_fixed_bytes_width_of_operand declarations = function
  | OpLiteral lit -> Some (String.length lit)
  | op -> (
      match kind_of_operand declarations op with
      | KindBytes (Some width) -> Some width
      | KindBytes None | KindUint | KindField | KindBool | KindUnknown -> None)

let dynamic_loop_delimiter_match_expr source_expr delimiter_expr delimiter_width
    offset =
  Printf.sprintf "(slice<%d>(%s, %d) == %s)" delimiter_width
    source_expr.compact offset delimiter_expr.compact

let rec dynamic_loop_int_range from_value to_value =
  if from_value > to_value then []
  else from_value :: dynamic_loop_int_range (from_value + 1) to_value

let dynamic_loop_or_compact tests =
  match tests with
  | [] -> "false"
  | [ test ] -> test
  | _ -> Printf.sprintf "(%s)" (String.concat " || " tests)

let dynamic_loop_not_compact = function
  | "true" -> "false"
  | "false" -> "true"
  | test -> Printf.sprintf "!(%s)" test

let dynamic_loop_and_compact tests =
  let tests = List.filter (fun test -> not (String.equal test "true")) tests in
  if List.exists (String.equal "false") tests then "false"
  else
    match tests with
    | [] -> "true"
    | [ test ] -> test
    | _ -> Printf.sprintf "(%s)" (String.concat " && " tests)

let dynamic_loop_runtime_slice_expression source_expr offset width =
  expression
    (Printf.sprintf "slice<%d>(%s, %d)" width source_expr.source offset)
    (Printf.sprintf "slice<%d>(%s, %d)" width source_expr.compact offset)

let dynamic_loop_runtime_string_empty_expr source_expr =
  expression
    (Printf.sprintf "empty prefix of %s" source_expr.source)
    "Bytes[]"

let dynamic_loop_runtime_string_prefix_expr source_expr source_width
    prefix_width =
  if prefix_width = 0 then dynamic_loop_runtime_string_empty_expr source_expr
  else if prefix_width = source_width then source_expr
  else dynamic_loop_runtime_slice_expression source_expr 0 prefix_width

let dynamic_loop_runtime_string_option_for_width source_expr delimiter_expr
    source_width delimiter_width prefix_width =
  let last_start = source_width - delimiter_width in
  let match_at offset =
    dynamic_loop_delimiter_match_expr source_expr delimiter_expr delimiter_width
      offset
  in
  let no_match_between first last =
    if first > last then "true"
    else
      dynamic_loop_int_range first last
      |> List.map match_at |> dynamic_loop_or_compact
      |> dynamic_loop_not_compact
  in
  if prefix_width = source_width then
    let condition =
      if last_start < 0 then "true" else no_match_between 0 last_start
    in
    Some
      {
        dynamic_runtime_piece_expr =
          dynamic_loop_runtime_string_prefix_expr source_expr source_width
            prefix_width;
        dynamic_runtime_piece_width = prefix_width;
        dynamic_runtime_piece_condition = condition;
        dynamic_runtime_piece_private = false;
        dynamic_runtime_piece_full_source = true;
      }
  else if prefix_width + delimiter_width > source_width then None
  else
    let earlier = no_match_between 0 (prefix_width - 1) in
    let condition = dynamic_loop_and_compact [ match_at prefix_width; earlier ] in
    Some
      {
        dynamic_runtime_piece_expr =
          dynamic_loop_runtime_string_prefix_expr source_expr source_width
            prefix_width;
        dynamic_runtime_piece_width = prefix_width;
        dynamic_runtime_piece_condition = condition;
        dynamic_runtime_piece_private = false;
        dynamic_runtime_piece_full_source = false;
      }

let dynamic_loop_runtime_string_fixed_piece_options env declarations loc source =
  match
    dynamic_loop_string_piece perform_static_varying_diagnostic env declarations
      loc (source, Some DelimitedSize)
  with
  | Some (expr, width, private_piece), diags ->
      ( Some
          [
            {
              dynamic_runtime_piece_expr = expr;
              dynamic_runtime_piece_width = width;
              dynamic_runtime_piece_condition = "true";
              dynamic_runtime_piece_private = private_piece;
              dynamic_runtime_piece_full_source = true;
            };
          ],
        diags )
  | None, diags -> (None, diags)

let dynamic_loop_runtime_string_dynamic_piece_options env declarations loc source
    delimiter =
  let source_width =
    dynamic_loop_fixed_bytes_width_of_operand declarations source
  in
  let delimiter_width =
    dynamic_loop_fixed_bytes_width_of_operand declarations delimiter
  in
  let source_kind = kind_of_operand declarations source in
  let source_diags =
    validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
  in
  let delimiter_diags =
    validate_operand_intrinsics declarations loc delimiter
    @ validate_operand_maps declarations loc delimiter
  in
  let width_diags =
    (match (source_kind, source_width) with
    | KindBytes _, Some _ -> []
    | KindBytes _, None -> [ string_unknown_width_diagnostic loc source ]
    | KindUint, _ | KindField, _ | KindBool, _ ->
        [ string_source_type_diagnostic loc source source_kind ]
    | KindUnknown, _ -> [ string_unknown_width_diagnostic loc source ])
    @
    match delimiter_width with
    | Some width when width > 0 -> []
    | Some _ | None -> [ string_delimiter_diagnostic loc delimiter ]
  in
  match (source_width, delimiter_width) with
  | Some source_width, Some delimiter_width when delimiter_width > 0 ->
      let source_expr =
        expression_of_operand_with_type declarations
          (Printf.sprintf "Bytes<%d>" source_width)
          source
      in
      let delimiter_expr =
        expression_of_operand_with_type declarations
          (Printf.sprintf "Bytes<%d>" delimiter_width)
          delimiter
      in
      let source_private =
        operand_is_private env declarations source
        || operand_is_private env declarations delimiter
      in
      let options =
        dynamic_loop_int_range 0 source_width
        |> List.filter_map (fun prefix_width ->
             dynamic_loop_runtime_string_option_for_width source_expr
               delimiter_expr source_width delimiter_width prefix_width)
        |> List.map (fun option ->
             { option with dynamic_runtime_piece_private = source_private })
      in
      (Some options, source_diags @ delimiter_diags @ width_diags)
  | _ -> (None, source_diags @ delimiter_diags @ width_diags)

let dynamic_loop_runtime_string_piece_options env declarations loc
    (source, delimiter) =
  match delimiter with
  | None | Some DelimitedSize ->
      dynamic_loop_runtime_string_fixed_piece_options env declarations loc source
  | Some (DelimitedBy delimiter) ->
      dynamic_loop_runtime_string_dynamic_piece_options env declarations loc
        source delimiter

(* DEF-E-01: the STRING delimiter combination enumeration is combinatorial
   in the number of runtime-delimiter sources and unbounded without a cap.
   The bounded variants below stop at `max_runtime_string_combinations`
   complete combinations and report truncation so the lowering sites can
   fail with a located diagnostic instead of emitting unbounded case
   analysis. *)
let max_runtime_string_combinations = 256

exception String_combination_cap_exceeded

let runtime_string_combination_cap_diagnostic loc statement =
  diagnostic Error loc "MIDNIGHT-SIZE-002"
    (Printf.sprintf
       "STRING %s requires enumerating more runtime delimiter width combinations than the bounded lowering supports (%d). MIDNIGHT-ZKIR-V1 refuses rather than emitting unbounded case analysis."
       statement max_runtime_string_combinations)

let dynamic_loop_runtime_string_width_combinations_bounded cap target_width
    options_by_source =
  let count = ref 0 in
  let rec loop remaining = function
    | [] ->
        if remaining = 0 then (
          incr count;
          if !count > cap then raise String_combination_cap_exceeded
          else [ [] ])
        else []
    | options :: rest ->
        options
        |> List.concat_map (fun option ->
             if option.dynamic_runtime_piece_width > remaining then []
             else
               loop (remaining - option.dynamic_runtime_piece_width) rest
               |> List.map (fun combo -> option :: combo))
  in
  match loop target_width options_by_source with
  | combos -> (combos, false)
  | exception String_combination_cap_exceeded -> ([], true)

let rec dynamic_loop_runtime_string_width_combinations target_width
    options_by_source =
  match options_by_source with
  | [] -> if target_width = 0 then [ [] ] else []
  | options :: rest ->
      options
      |> List.concat_map (fun option ->
           if option.dynamic_runtime_piece_width > target_width then []
           else
             dynamic_loop_runtime_string_width_combinations
               (target_width - option.dynamic_runtime_piece_width)
               rest
             |> List.map (fun combo -> option :: combo))

let dynamic_loop_runtime_string_combo_condition combo =
  combo
  |> List.map (fun option -> option.dynamic_runtime_piece_condition)
  |> dynamic_loop_and_compact

let dynamic_loop_runtime_string_combo_expression source combo =
  combo
  |> List.filter_map (fun option ->
       if option.dynamic_runtime_piece_width = 0 then None
       else
         Some
           ( option.dynamic_runtime_piece_expr,
             option.dynamic_runtime_piece_width,
             option.dynamic_runtime_piece_private ))
  |> dynamic_loop_string_concat_expression source

let dynamic_loop_runtime_string_select_expression source combos =
  let combo_expr combo =
    ( dynamic_loop_runtime_string_combo_condition combo,
      dynamic_loop_runtime_string_combo_expression source combo )
  in
  match List.map combo_expr combos with
  | [] -> expression source "Bytes[]"
  | [ (_condition, expr) ] -> expr
  | combo_exprs ->
      let rec choose = function
        | [] -> expression source "Bytes[]"
        | [ (_condition, expr) ] -> expr
        | (condition, expr) :: rest ->
            let fallback = choose rest in
            expression source
              (Printf.sprintf "(%s ? %s : %s)" condition expr.compact
                 fallback.compact)
      in
      choose combo_exprs

let dynamic_loop_runtime_string_guard_reason sources target target_width combos =
  match (sources, combos) with
  | [ (_source, Some (DelimitedBy delimiter)) ], [ [ option ] ] ->
      if option.dynamic_runtime_piece_full_source then
        Printf.sprintf
          "STRING delimiter %s must not occur in the %d-byte source"
          (Cabol_common.Ast_pp.show_operand delimiter)
          target_width
      else
        Printf.sprintf "STRING delimiter %s must first occur at byte %d"
          (Cabol_common.Ast_pp.show_operand delimiter)
          target_width
  | _ ->
      Printf.sprintf
        "STRING runtime delimiters must produce exactly %d bytes for %s"
        target_width target

let dynamic_loop_runtime_string_guard loc active sources target target_width
    combos =
  let valid =
    combos
    |> List.map dynamic_loop_runtime_string_combo_condition
    |> dynamic_loop_or_compact
  in
  if String.equal valid "true" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf
                 "active STRING runtime delimiter width check for %s"
                 target)
              (Printf.sprintf "(%s && %s)" active.compact
                 (dynamic_loop_not_compact valid));
          then_body =
            [
              Reject
                {
                  code = "STRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (dynamic_loop_runtime_string_guard_reason sources target
                         target_width combos);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let dynamic_loop_runtime_string_has_private_piece combos =
  List.exists
    (List.exists (fun option -> option.dynamic_runtime_piece_private))
    combos

let dynamic_loop_runtime_string_combo_width combo =
  combo
  |> List.fold_left
       (fun total option -> total + option.dynamic_runtime_piece_width)
       0

let dynamic_loop_runtime_string_combinations_up_to_bounded cap max_width
    options_by_source =
  let count = ref 0 in
  let rec loop remaining = function
    | [] ->
        incr count;
        if !count > cap then raise String_combination_cap_exceeded
        else [ [] ]
    | options :: rest ->
        options
        |> List.concat_map (fun option ->
             if option.dynamic_runtime_piece_width > remaining then []
             else
               loop (remaining - option.dynamic_runtime_piece_width) rest
               |> List.map (fun combo -> option :: combo))
  in
  match loop max_width options_by_source with
  | combos -> (combos, false)
  | exception String_combination_cap_exceeded -> ([], true)

let dynamic_loop_runtime_string_combinations_up_to max_width options_by_source =
  fst
    (dynamic_loop_runtime_string_combinations_up_to_bounded
       max_runtime_string_combinations max_width options_by_source)

let dynamic_loop_runtime_string_delimiter_size_diagnostic loc sources target
    target_width =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "STRING runtime delimiter result for %s requires exactly %d bytes, but the bounded delimiter combinations in %s cannot produce that width. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       target target_width (dynamic_loop_show_string_statement sources target))

let dynamic_loop_string_pointer_size_diagnostic loc pointer_name target_width
    combo_width =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "STRING POINTER %s writes %d bytes into a %d-byte target. MIDNIGHT-ZKIR-V1 does not silently truncate fixed-width values."
       pointer_name combo_width target_width)

let validate_dynamic_loop_string_pointer_context env declarations loc
    pointer_name =
  match find_decl declarations pointer_name with
  | None ->
      ( None,
        [
          string_pointer_diagnostic loc pointer_name
            "the pointer data item is not declared";
        ] )
  | Some pointer_decl ->
      let pointer_kind =
        kind_of_compact_type pointer_decl.value_type.compact_type
      in
      let kind_diags =
        match pointer_kind with
        | KindUint -> []
        | _ ->
            [
              string_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be numeric, but %s has Compact type %s"
                   pointer_decl.source_name
                   pointer_decl.value_type.compact_type);
            ]
      in
      let storage_diags =
        match pointer_decl.storage with
        | Working -> []
        | _ ->
            [
              string_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                   pointer_decl.source_name
                   (storage_to_string pointer_decl.storage));
            ]
      in
      let current_diags =
        if
          pointer_decl.storage = Working
          && Hashtbl.mem env.assigned_values pointer_decl.compact_name
        then []
        else
          [
            string_pointer_diagnostic loc pointer_name
              "the pointer needs a current local value before it can be conditionally updated in a bounded dynamic loop";
          ]
      in
      let static_start = static_integer_value_of_decl env pointer_decl in
      let static_diags =
        match static_start with
        | Some value when value < 1 ->
            [
              string_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer value must be at least 1, but is %d"
                   value);
            ]
        | _ -> []
      in
      let diags = kind_diags @ storage_diags @ current_diags @ static_diags in
      if diags <> [] then (None, diags)
      else
        ( Some
            {
              dynamic_pointer_name = pointer_name;
              dynamic_pointer_decl = pointer_decl;
              dynamic_pointer_expr =
                expression_of_operand declarations (OpIdentifier pointer_name);
              dynamic_pointer_static_start = static_start;
            },
          [] )

let dynamic_loop_string_pointer_rewrite_expression target_expr target_width
    replacement_expr replacement_width start =
  if replacement_width = target_width && start = 1 then replacement_expr
  else if replacement_width = 0 then target_expr
  else
    let offset = start - 1 in
    let slice_piece offset width =
      if width <= 0 then None
      else
        Some
          (dynamic_loop_runtime_slice_expression target_expr offset width, width)
    in
    dynamic_loop_string_concat_expression
      (Printf.sprintf "STRING POINTER %s at %d" target_expr.source start)
      (List.filter_map
         (fun x -> x)
         [
           Option.map
             (fun (expr, width) -> (expr, width, false))
             (slice_piece 0 offset);
           Some (replacement_expr, replacement_width, false);
           Option.map
             (fun (expr, width) -> (expr, width, false))
             (slice_piece (offset + replacement_width)
                (target_width - offset - replacement_width));
         ])

let dynamic_loop_string_pointer_cases pointer target_expr target_width combos =
  let case_for_start combo combo_width start =
    let condition =
      match pointer.dynamic_pointer_static_start with
      | Some _ -> dynamic_loop_runtime_string_combo_condition combo
      | None ->
          dynamic_loop_and_compact
            [
              dynamic_loop_runtime_string_combo_condition combo;
              Printf.sprintf "%s == %d" pointer.dynamic_pointer_expr.compact
                start;
            ]
    in
    let replacement =
      dynamic_loop_runtime_string_combo_expression
        (Printf.sprintf "STRING POINTER replacement for %s" target_expr.source)
        combo
    in
    {
      dynamic_pointer_case_condition = condition;
      dynamic_pointer_case_target_expr =
        dynamic_loop_string_pointer_rewrite_expression target_expr target_width
          replacement combo_width start;
      dynamic_pointer_case_width = combo_width;
      dynamic_pointer_case_needs_target =
        not (combo_width = target_width && start = 1);
    }
  in
  combos
  |> List.concat_map (fun combo ->
       let combo_width = dynamic_loop_runtime_string_combo_width combo in
       let max_start = target_width - combo_width + 1 in
       if max_start < 1 then []
       else
         match pointer.dynamic_pointer_static_start with
         | Some start ->
             if start <= max_start then [ case_for_start combo combo_width start ]
             else []
         | None ->
             dynamic_loop_int_range 1 max_start
             |> List.map (case_for_start combo combo_width))

let dynamic_loop_string_pointer_valid_combos pointer target_width combos =
  combos
  |> List.filter (fun combo ->
       let combo_width = dynamic_loop_runtime_string_combo_width combo in
       let max_start = target_width - combo_width + 1 in
       max_start >= 1
       &&
       match pointer.dynamic_pointer_static_start with
       | Some start -> start <= max_start
       | None -> true)

let dynamic_loop_string_select_pointer_target source cases =
  match cases with
  | [] -> expression source "Bytes[]"
  | [ case ] -> case.dynamic_pointer_case_target_expr
  | _ ->
      let rec choose = function
        | [] -> expression source "Bytes[]"
        | [ case ] -> case.dynamic_pointer_case_target_expr
        | case :: rest ->
            let fallback = choose rest in
            expression source
              (Printf.sprintf "(%s ? %s : %s)"
                 case.dynamic_pointer_case_condition
                 case.dynamic_pointer_case_target_expr.compact fallback.compact)
      in
      choose cases

let dynamic_loop_string_pointer_next_expression pointer combos =
  (* R7-FOLLOWUP-2: pointer is kind-validated KindUint before this builder
     runs; gate the cast on the decl kind anyway for broken-program safety. *)
  let wrap =
    match kind_of_compact_type pointer.dynamic_pointer_decl.value_type.compact_type with
    | KindUint -> maybe_wrap_checked "+" KindUint
    | _ -> fun inner -> inner
  in
  let next_for_combo combo =
    let width = dynamic_loop_runtime_string_combo_width combo in
    let next =
      match pointer.dynamic_pointer_static_start with
      | Some start -> string_of_int (start + width)
      | None ->
          if width = 0 then pointer.dynamic_pointer_expr.compact
          else
            Printf.sprintf "(%s + %d)" pointer.dynamic_pointer_expr.compact
              width
    in
    let next_checked =
      match pointer.dynamic_pointer_static_start with
      | Some start -> string_of_int (start + width)
      | None ->
          if width = 0 then pointer.dynamic_pointer_expr.compact_checked
          else
            wrap
              (Printf.sprintf "(%s + %d)"
                 pointer.dynamic_pointer_expr.compact_checked width)
    in
    (dynamic_loop_runtime_string_combo_condition combo, next, next_checked)
  in
  let rec choose_checked = function
    | [] -> pointer.dynamic_pointer_expr.compact_checked
    | [ (_condition, _next, next_checked) ] -> next_checked
    | (condition, _next, next_checked) :: rest ->
        Printf.sprintf "(%s ? %s : %s)" condition next_checked
          (choose_checked rest)
  in
  let rec choose = function
    | [] -> pointer.dynamic_pointer_expr.compact
    | [ (_condition, next, _next_checked) ] -> next
    | (condition, next, _next_checked) :: rest ->
        Printf.sprintf "(%s ? %s : %s)" condition next (choose rest)
  in
  let pairs = combos |> List.map next_for_combo in
  let compact, checked = (choose pairs, choose_checked pairs) in
  expression ~checked
    (Printf.sprintf "STRING POINTER %s next" pointer.dynamic_pointer_name)
    compact

let dynamic_loop_string_pointer_delimiter_guard loc active pointer target combos =
  let valid =
    combos
    |> List.map dynamic_loop_runtime_string_combo_condition
    |> dynamic_loop_or_compact
  in
  if String.equal valid "true" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf
                 "active STRING runtime delimiter pointer-safe check for %s"
                 target)
              (Printf.sprintf "(%s && %s)" active.compact
                 (dynamic_loop_not_compact valid));
          then_body =
            [
              Reject
                {
                  code = "STRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "STRING runtime delimiters must fit %s at POINTER %s"
                         target pointer.dynamic_pointer_name);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let dynamic_loop_string_pointer_guard loc active pointer cases =
  match pointer.dynamic_pointer_static_start with
  | Some _ -> []
  | None ->
      let valid =
        cases
        |> List.map (fun case -> case.dynamic_pointer_case_condition)
        |> dynamic_loop_or_compact
      in
      if String.equal valid "true" then []
      else
        [
          If
            {
              condition =
                expression
                  (Printf.sprintf
                     "active STRING POINTER %s runtime delimiter range check"
                     pointer.dynamic_pointer_name)
                  (Printf.sprintf "(%s && %s)" active.compact
                     (dynamic_loop_not_compact valid));
              then_body =
                [
                  Reject
                    {
                      code = "STRING-POINTER-RANGE";
                      reason =
                        Some
                          (Printf.sprintf
                             "STRING POINTER %s must fit the selected STRING width"
                             pointer.dynamic_pointer_name);
                      loc;
                    };
                ];
              else_body = [];
              loc;
            };
        ]

let lower_dynamic_loop_string_pointer_statement loop_diagnostic env declarations
    loc active sources target target_width target_type_diags current_target_diags
    disclosure_diags pointer_name =
  let pointer, pointer_diags =
    validate_dynamic_loop_string_pointer_context env declarations loc pointer_name
  in
  let option_results =
    sources
    |> List.map (dynamic_loop_runtime_string_piece_options env declarations loc)
  in
  let option_lists =
    option_results |> List.map fst |> dynamic_loop_collect_options
  in
  let diagnostics =
    target_type_diags @ current_target_diags @ pointer_diags
    @ List.concat_map snd option_results
    @ disclosure_diags
  in
  match (target_width, option_lists, pointer, diagnostics) with
  | _, _, _, _ when diagnostics <> [] -> Some ([], diagnostics)
  | Some target_width, Some option_lists, Some pointer, [] ->
      let combos, combos_truncated =
        dynamic_loop_runtime_string_combinations_up_to_bounded
          max_runtime_string_combinations target_width option_lists
      in
      if combos_truncated then
        Some
          ( [],
            [
              runtime_string_combination_cap_diagnostic loc
                (dynamic_loop_show_string_statement sources target);
            ] )
      else
      let valid_combos =
        dynamic_loop_string_pointer_valid_combos pointer target_width combos
      in
      let cases =
        dynamic_loop_string_pointer_cases pointer
          (expression_of_operand declarations (OpIdentifier target))
          target_width valid_combos
      in
      if cases = [] then
        let max_width =
          combos
          |> List.fold_left
               (fun acc combo ->
                 max acc (dynamic_loop_runtime_string_combo_width combo))
               0
        in
        Some
          ( [],
            [
              dynamic_loop_string_pointer_size_diagnostic loc pointer_name
                target_width max_width;
            ] )
      else
        let output =
          dynamic_loop_string_select_pointer_target
            (dynamic_loop_show_string_statement sources target)
            cases
        in
        let pointer_next =
          dynamic_loop_string_pointer_next_expression pointer valid_combos
        in
        let needs_target =
          List.exists
            (fun case -> case.dynamic_pointer_case_needs_target)
            cases
        in
        let source_private =
          dynamic_loop_runtime_string_has_private_piece valid_combos
          ||
          (pointer.dynamic_pointer_static_start = None
          && operand_is_private env declarations
               (OpIdentifier pointer.dynamic_pointer_name))
          ||
          (needs_target
          && operand_is_private env declarations (OpIdentifier target))
        in
        if source_private then mark_private env declarations target;
        if
          source_private
          || operand_is_private env declarations
               (OpIdentifier pointer.dynamic_pointer_name)
        then mark_private env declarations pointer.dynamic_pointer_name;
        let target_assign, target_diags =
          dynamic_loop_conditional_assign loop_diagnostic env declarations loc
            active (OpIdentifier target) output
        in
        let pointer_assign, pointer_assign_diags =
          dynamic_loop_conditional_assign loop_diagnostic env declarations loc
            active (OpIdentifier pointer.dynamic_pointer_name) pointer_next
        in
        Some
          ( dynamic_loop_string_pointer_delimiter_guard loc active pointer target
              valid_combos
            @ dynamic_loop_string_pointer_guard loc active pointer cases
            @ target_assign @ pointer_assign,
            target_diags @ pointer_assign_diags )
  | _ -> Some ([], diagnostics)

let lower_dynamic_loop_runtime_string_delimiter_statement loop_diagnostic env
    declarations loc active sources target string_pointer target_width
    target_type_diags pointer_diags current_target_diags disclosure_diags =
  if
    not
      (List.exists
         (function _, Some (DelimitedBy _) -> true | _ -> false)
         sources)
  then None
  else
    let option_results =
      sources
      |> List.map
           (dynamic_loop_runtime_string_piece_options env declarations loc)
    in
    let option_lists =
      option_results |> List.map fst |> dynamic_loop_collect_options
    in
    let diagnostics =
      target_type_diags @ pointer_diags @ current_target_diags
      @ List.concat_map snd option_results
      @ disclosure_diags
    in
    match (target_width, option_lists, string_pointer, diagnostics) with
    | _, _, _, _ when diagnostics <> [] -> Some ([], diagnostics)
    | Some target_width, Some option_lists, None, [] ->
        let combos, combos_truncated =
          dynamic_loop_runtime_string_width_combinations_bounded
            max_runtime_string_combinations target_width option_lists
        in
        if combos_truncated then
          Some
            ( [],
              [
                runtime_string_combination_cap_diagnostic loc
                  (dynamic_loop_show_string_statement sources target);
              ] )
        else if combos = [] then
          Some
            ( [],
              [
                dynamic_loop_runtime_string_delimiter_size_diagnostic loc
                  sources target target_width;
              ] )
        else
          let output =
            dynamic_loop_runtime_string_select_expression
              (dynamic_loop_show_string_statement sources target)
              combos
          in
          let source_private =
            dynamic_loop_runtime_string_has_private_piece combos
          in
          if source_private then mark_private env declarations target;
          let assign_stmts, assign_diags =
            dynamic_loop_conditional_assign loop_diagnostic env declarations loc
              active (OpIdentifier target) output
          in
          Some
            ( dynamic_loop_runtime_string_guard loc active sources target
                target_width combos
              @ assign_stmts,
              assign_diags )
    | _ -> Some ([], diagnostics)

let lower_dynamic_loop_string_statement loop_diagnostic env declarations loc
    active { sources; target; string_pointer } =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let target_width =
    match target_decl with
    | Some decl -> bytes_width decl.value_type.compact_type
    | None -> None
  in
  let target_type_diags =
    match (target_decl, target_width) with
    | Some _, Some _ -> []
    | Some decl, None ->
        [ string_target_type_diagnostic loc target decl.value_type.compact_type ]
    | None, _ ->
        [
          loop_diagnostic loc
            (Printf.sprintf "STRING target %s is not declared" target);
        ]
  in
  let pointer_diags =
    match string_pointer with
    | None -> []
    | Some _ -> []
  in
  let current_target_diags =
    match target_decl with
    | Some decl
      when decl.storage = Working
           && Hashtbl.mem env.assigned_values decl.compact_name ->
        []
    | Some decl when decl.storage = Working ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "STRING target %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
               decl.source_name);
        ]
    | _ -> []
  in
  (match string_pointer with
  | Some pointer ->
      lower_dynamic_loop_string_pointer_statement loop_diagnostic env
        declarations loc active sources target target_width target_type_diags
        current_target_diags (disclosure_diagnostics loc target_decl false)
        pointer
  | None -> None)
  |> function
  | Some result -> result
  | None -> (
  match
    lower_dynamic_loop_runtime_string_delimiter_statement loop_diagnostic env
      declarations loc active sources target string_pointer target_width
      target_type_diags pointer_diags current_target_diags
      (disclosure_diagnostics loc target_decl false)
  with
  | Some result -> result
  | None ->
  let piece_results =
    sources
    |> List.map (fun source ->
           dynamic_loop_string_piece loop_diagnostic env declarations loc source)
  in
  let pieces =
    piece_results |> List.map fst |> dynamic_loop_collect_options
  in
  let diagnostics =
    target_type_diags @ pointer_diags @ current_target_diags
    @ List.concat_map snd piece_results
    @ disclosure_diagnostics loc target_decl false
  in
  match (target_width, pieces, diagnostics) with
  | Some expected, Some pieces, [] ->
      let actual =
        pieces
        |> List.fold_left
             (fun total (_expr, width, _private) -> total + width)
             0
      in
      if actual <> expected then
        ([], [ string_width_diagnostic loc target expected actual ])
      else
        let source_private =
          pieces
          |> List.exists (fun (_expr, _width, private_piece) -> private_piece)
        in
        if source_private then mark_private env declarations target;
        let rhs =
          dynamic_loop_string_concat_expression
            (dynamic_loop_show_string_statement sources target)
            pieces
        in
        dynamic_loop_conditional_assign loop_diagnostic env declarations loc
          active target_operand rhs
  | _ -> ([], diagnostics))

type dynamic_loop_unstring_target = {
  dynamic_unstring_target_name : string;
  dynamic_unstring_target_decl : declaration option;
  dynamic_unstring_target_width : int option;
  dynamic_unstring_target_diags : diagnostic list;
}

type dynamic_loop_unstring_pointer_context = {
  dynamic_unstring_pointer_name : identifier;
  dynamic_unstring_pointer_expr : expression;
  dynamic_unstring_pointer_static_start : int option;
}

let dynamic_loop_unstring_size_diagnostic loc source_width expected_width
    target_count =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "UNSTRING fixed-width runtime split has %d source bytes, but the %d targets and delimiters require at least %d bytes. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       source_width target_count expected_width)

let dynamic_loop_unstring_target loop_diagnostic env declarations loc target =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let target_width =
    match target_decl with
    | Some decl -> bytes_width decl.value_type.compact_type
    | None -> None
  in
  let type_diags =
    match (target_decl, target_width) with
    | Some _, Some _ -> []
    | Some decl, None ->
        [ unstring_target_type_diagnostic loc target decl.value_type.compact_type ]
    | None, _ ->
        [
          loop_diagnostic loc
            (Printf.sprintf "UNSTRING target %s is not declared" target);
        ]
  in
  let current_diags =
    match target_decl with
    | Some decl
      when decl.storage = Working
           && Hashtbl.mem env.assigned_values decl.compact_name ->
        []
    | Some decl when decl.storage = Working ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "UNSTRING target %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
               decl.source_name);
        ]
    | Some decl ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "UNSTRING target %s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
    | None -> []
  in
  {
    dynamic_unstring_target_name = target;
    dynamic_unstring_target_decl = target_decl;
    dynamic_unstring_target_width = target_width;
    dynamic_unstring_target_diags =
      type_diags @ current_diags @ disclosure_diagnostics loc target_decl false;
  }

let validate_dynamic_loop_unstring_pointer_context env declarations loc source_len
    pointer_name =
  match find_decl declarations pointer_name with
  | None ->
      ( None,
        [
          unstring_pointer_diagnostic loc pointer_name
            "the pointer data item is not declared";
        ] )
  | Some pointer_decl ->
      let pointer_kind =
        kind_of_compact_type pointer_decl.value_type.compact_type
      in
      let kind_diags =
        match pointer_kind with
        | KindUint -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be numeric, but %s has Compact type %s"
                   pointer_decl.source_name
                   pointer_decl.value_type.compact_type);
            ]
      in
      let storage_diags =
        match pointer_decl.storage with
        | Working -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                   pointer_decl.source_name
                   (storage_to_string pointer_decl.storage));
            ]
      in
      let current_diags =
        if
          pointer_decl.storage = Working
          && Hashtbl.mem env.assigned_values pointer_decl.compact_name
        then []
        else if pointer_decl.storage = Working then
          [
            unstring_pointer_diagnostic loc pointer_name
              "the pointer needs a current local value before it can be conditionally updated in a bounded dynamic loop";
          ]
        else []
      in
      let static_start = static_integer_value_of_decl env pointer_decl in
      let static_diags =
        match static_start with
        | Some value when value < 1 ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer value must be at least 1, but is %d"
                   value);
            ]
        | Some value when value > source_len ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer value %d starts after the %d-byte source"
                   value source_len);
            ]
        | _ -> []
      in
      let diags =
        kind_diags @ storage_diags @ current_diags @ static_diags
      in
      if diags <> [] then (None, diags)
      else
        ( Some
            {
              dynamic_unstring_pointer_name = pointer_name;
              dynamic_unstring_pointer_expr =
                expression_of_operand declarations (OpIdentifier pointer_name);
              dynamic_unstring_pointer_static_start = static_start;
            },
          [] )

let dynamic_loop_unstring_tallying loop_diagnostic env declarations loc =
  function
  | None -> (None, [])
  | Some counter -> (
      match find_decl declarations counter with
      | None ->
          ( None,
            [
              unstring_tallying_diagnostic loc counter
                "the counter data item is not declared";
            ] )
      | Some counter_decl ->
          let counter_kind =
            kind_of_compact_type counter_decl.value_type.compact_type
          in
          let kind_diags =
            match counter_kind with
            | KindUint -> []
            | _ ->
                [
                  unstring_tallying_diagnostic loc counter
                    (Printf.sprintf
                       "the counter must be numeric, but %s has Compact type %s"
                       counter_decl.source_name
                       counter_decl.value_type.compact_type);
                ]
          in
          let storage_diags =
            match counter_decl.storage with
            | Working -> []
            | _ ->
                [
                  unstring_tallying_diagnostic loc counter
                    (Printf.sprintf
                       "the counter must be a WORKING-STORAGE item, but %s is %s storage"
                       counter_decl.source_name
                       (storage_to_string counter_decl.storage));
                ]
          in
          let current_diags =
            if
              counter_decl.storage = Working
              && Hashtbl.mem env.assigned_values counter_decl.compact_name
            then []
            else if counter_decl.storage = Working then
              [
                loop_diagnostic loc
                  (Printf.sprintf
                     "UNSTRING TALLYING counter %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
                     counter_decl.source_name);
              ]
            else []
          in
          let diags = kind_diags @ storage_diags @ current_diags in
          if diags = [] then (Some (counter, counter_decl), []) else (None, diags))

let dynamic_loop_unstring_required_delimiters source_expr delimiter_expr
    delimiter_width source_offset target_widths =
  let rec loop acc current_offset = function
    | [] | [ _ ] -> List.rev acc
    | width :: rest ->
        let delimiter_offset = current_offset + width in
        let match_expr =
          dynamic_loop_delimiter_match_expr source_expr delimiter_expr
            delimiter_width delimiter_offset
        in
        loop
          ((delimiter_offset, match_expr) :: acc)
          (delimiter_offset + delimiter_width)
          rest
  in
  loop [] source_offset target_widths

let dynamic_loop_unstring_forbidden_delimiter_tests source_expr delimiter_expr
    delimiter_width source_width source_offset target_widths =
  let match_at offset =
    dynamic_loop_delimiter_match_expr source_expr delimiter_expr delimiter_width
      offset
  in
  let valid_last_start = source_width - delimiter_width in
  let rec loop acc current_offset = function
    | [] -> List.rev acc
    | [ width ] ->
        let piece_end = current_offset + width in
        let last_start = min valid_last_start (piece_end - 1) in
        let tests =
          dynamic_loop_int_range current_offset last_start |> List.map match_at
        in
        List.rev_append tests acc |> List.rev
    | width :: rest ->
        let delimiter_offset = current_offset + width in
        let last_start = min valid_last_start (delimiter_offset - 1) in
        let tests =
          dynamic_loop_int_range current_offset last_start |> List.map match_at
        in
        loop (List.rev_append tests acc)
          (delimiter_offset + delimiter_width)
          rest
  in
  loop [] source_offset target_widths

let dynamic_loop_unstring_invalid_delimiter_condition source_expr delimiter_expr
    delimiter_width source_width source_offset target_widths =
  let required =
    dynamic_loop_unstring_required_delimiters source_expr delimiter_expr
      delimiter_width source_offset target_widths
  in
  let missing_required =
    required
    |> List.map (fun (_offset, expr) -> Printf.sprintf "!(%s)" expr)
  in
  let forbidden =
    dynamic_loop_unstring_forbidden_delimiter_tests source_expr delimiter_expr
      delimiter_width source_width source_offset target_widths
  in
  missing_required @ forbidden |> dynamic_loop_or_compact

let dynamic_loop_unstring_pointer_range_guard loc active pointer max_start =
  let pointer_expr = pointer.dynamic_unstring_pointer_expr in
  let condition =
    if max_start = 1 then Printf.sprintf "%s != 1" pointer_expr.compact
    else
      Printf.sprintf "(%s < 1 || %s > %d)" pointer_expr.compact
        pointer_expr.compact max_start
  in
  let reason =
    if max_start = 1 then
      Printf.sprintf
        "UNSTRING POINTER %s must be 1 for this fixed-width split"
        pointer.dynamic_unstring_pointer_name
    else
      Printf.sprintf
        "UNSTRING POINTER %s must be between 1 and %d for this fixed-width split"
        pointer.dynamic_unstring_pointer_name max_start
  in
  If
    {
      condition =
        expression
          (Printf.sprintf "active UNSTRING POINTER %s range check"
             pointer.dynamic_unstring_pointer_name)
          (Printf.sprintf "(%s && %s)" active.compact condition);
      then_body =
        [
          Reject
            {
              code = "UNSTRING-POINTER-RANGE";
              reason = Some reason;
              loc;
            };
        ];
      else_body = [];
      loc;
    }

let dynamic_loop_unstring_delimiter_guard loc active source_expr delimiter_expr
    delimiter delimiter_width source_width source_offset target_widths =
  let invalid =
    dynamic_loop_unstring_invalid_delimiter_condition source_expr delimiter_expr
      delimiter_width source_width source_offset target_widths
  in
  if String.equal invalid "false" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf "active UNSTRING delimiter %s check"
                 (Cabol_common.Ast_pp.show_operand delimiter))
              (Printf.sprintf "(%s && %s)" active.compact invalid);
          then_body =
            [
              Reject
                {
                  code = "UNSTRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "UNSTRING delimiter %s must split the source into the declared fixed-width targets"
                         (Cabol_common.Ast_pp.show_operand delimiter));
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let dynamic_loop_unstring_pointer_delimiter_guard loc active source_expr
    delimiter_expr delimiter delimiter_width source_width target_widths pointer
    starts =
  let selected_invalid =
    starts
    |> List.filter_map (fun start ->
         let source_offset = start - 1 in
         let invalid =
           dynamic_loop_unstring_invalid_delimiter_condition source_expr
             delimiter_expr delimiter_width source_width source_offset
             target_widths
         in
         if String.equal invalid "false" then None
         else
           Some
             (Printf.sprintf "(%s == %d && %s)"
                pointer.dynamic_unstring_pointer_expr.compact start invalid))
    |> dynamic_loop_or_compact
  in
  if String.equal selected_invalid "false" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf "active UNSTRING delimiter %s pointer check"
                 (Cabol_common.Ast_pp.show_operand delimiter))
              (Printf.sprintf "(%s && %s)" active.compact selected_invalid);
          then_body =
            [
              Reject
                {
                  code = "UNSTRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "UNSTRING delimiter %s must split the source into the declared fixed-width targets at POINTER %s"
                         (Cabol_common.Ast_pp.show_operand delimiter)
                         pointer.dynamic_unstring_pointer_name);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let dynamic_loop_unstring_target_exprs source_expr source_offset delimiter_width
    target_widths =
  let rec loop acc current_offset = function
    | [] -> List.rev acc
    | width :: rest ->
        let expr =
          dynamic_loop_runtime_slice_expression source_expr current_offset width
        in
        loop (expr :: acc) (current_offset + width + delimiter_width) rest
  in
  loop [] source_offset target_widths

let dynamic_loop_unstring_pointer_target_exprs source_expr pointer starts
    delimiter_width target_widths =
  let offsets_for_start start =
    let rec loop acc current_offset = function
      | [] -> List.rev acc
      | width :: rest ->
          loop (current_offset :: acc)
            (current_offset + width + delimiter_width)
            rest
    in
    loop [] (start - 1) target_widths
  in
  let exprs_for_start start =
    List.map2
      (fun offset width ->
        dynamic_loop_runtime_slice_expression source_expr offset width)
      (offsets_for_start start) target_widths
  in
  let target_count = List.length target_widths in
  let select_for_target target_index =
    let cases =
      starts
      |> List.map (fun start ->
           ( Printf.sprintf "%s == %d"
               pointer.dynamic_unstring_pointer_expr.compact start,
             List.nth (exprs_for_start start) target_index ))
    in
    let rec choose = function
      | [] -> expression "UNSTRING POINTER empty target" "Bytes[]"
      | [ (_condition, expr) ] -> expr
      | (condition, expr) :: rest ->
          let fallback = choose rest in
          expression
            (Printf.sprintf "UNSTRING POINTER target %d" (target_index + 1))
            (Printf.sprintf "(%s ? %s : %s)" condition expr.compact
               fallback.compact)
    in
    choose cases
  in
  dynamic_loop_int_range 0 (target_count - 1) |> List.map select_for_target

let lower_dynamic_loop_unstring_statement loop_diagnostic env declarations loc
    active { source; delimiters; targets; unstring_pointer; tallying } =
  match delimiters with
  | [ delimiter ] ->
      let source_width =
        dynamic_loop_fixed_bytes_width_of_operand declarations source
      in
      let delimiter_width =
        dynamic_loop_fixed_bytes_width_of_operand declarations delimiter
      in
      let source_diags =
        validate_operand_intrinsics declarations loc source
        @ validate_operand_maps declarations loc source
        @
        match source_width with
        | Some _ -> []
        | None -> [ unstring_static_diagnostic loc ]
      in
      let delimiter_diags =
        validate_operand_intrinsics declarations loc delimiter
        @ validate_operand_maps declarations loc delimiter
        @
        match delimiter_width with
        | Some width when width > 0 -> []
        | Some _ | None -> [ unstring_static_diagnostic loc ]
      in
      let target_diags =
        if targets = [] then
          [
            loop_diagnostic loc
              "UNSTRING in a bounded dynamic loop body requires at least one target";
          ]
        else []
      in
      let target_results =
        targets
        |> List.map
             (dynamic_loop_unstring_target loop_diagnostic env declarations loc)
      in
      let target_widths =
        target_results
        |> List.map (fun result -> result.dynamic_unstring_target_width)
        |> dynamic_loop_collect_options
      in
      let pointer_context, pointer_diags =
        match (unstring_pointer, source_width) with
        | Some pointer_name, Some source_width ->
            validate_dynamic_loop_unstring_pointer_context env declarations loc
              source_width pointer_name
        | _ -> (None, [])
      in
      let tallying_result, tallying_diags =
        dynamic_loop_unstring_tallying loop_diagnostic env declarations loc
          tallying
      in
      let diagnostics =
        source_diags @ delimiter_diags @ target_diags
        @ List.concat_map
            (fun result -> result.dynamic_unstring_target_diags)
            target_results
        @ pointer_diags @ tallying_diags
      in
      if diagnostics <> [] then ([], diagnostics)
      else (
        match (source_width, delimiter_width, target_widths) with
        | Some source_width, Some delimiter_width, Some widths ->
            let expected_width =
              List.fold_left ( + ) 0 widths
              + ((List.length widths - 1) * delimiter_width)
            in
            let max_start = source_width - expected_width + 1 in
            let pointer_starts, size_diags =
              match pointer_context with
              | None ->
                  if source_width >= expected_width then (Some [ 1 ], [])
                  else
                    ( None,
                      [
                        dynamic_loop_unstring_size_diagnostic loc source_width
                          expected_width (List.length widths);
                      ] )
              | Some pointer -> (
                  match pointer.dynamic_unstring_pointer_static_start with
                  | Some start ->
                      let source_suffix_width = source_width - (start - 1) in
                      if source_suffix_width >= expected_width then
                        (Some [ start ], [])
                      else
                        ( None,
                          [
                            dynamic_loop_unstring_size_diagnostic loc
                              source_suffix_width expected_width
                              (List.length widths);
                          ] )
                  | None ->
                      if max_start >= 1 then
                        (Some (dynamic_loop_int_range 1 max_start), [])
                      else
                        ( None,
                          [
                            dynamic_loop_unstring_size_diagnostic loc
                              source_width expected_width (List.length widths);
                          ] ))
            in
            if size_diags <> [] then ([], size_diags)
            else (
              match pointer_starts with
              | None -> ([], [])
              | Some starts ->
                  let source_expr =
                    expression_of_operand_with_type declarations
                      (Printf.sprintf "Bytes<%d>" source_width)
                      source
                  in
                  let delimiter_expr =
                    expression_of_operand_with_type declarations
                      (Printf.sprintf "Bytes<%d>" delimiter_width)
                      delimiter
                  in
                  let selected_start =
                    match starts with [ start ] -> Some start | _ -> None
                  in
                  let source_offset =
                    Option.map (fun start -> start - 1) selected_start
                  in
                  let pointer_private =
                    match pointer_context with
                    | Some pointer ->
                        operand_is_private env declarations
                          (OpIdentifier pointer.dynamic_unstring_pointer_name)
                    | None -> false
                  in
                  let source_private =
                    operand_is_private env declarations source
                    || operand_is_private env declarations delimiter
                    || pointer_private
                  in
                  if source_private then
                    target_results
                    |> List.iter (fun result ->
                           mark_private env declarations
                             result.dynamic_unstring_target_name);
                  let target_exprs =
                    match (pointer_context, source_offset) with
                    | Some pointer, None ->
                        dynamic_loop_unstring_pointer_target_exprs source_expr
                          pointer starts delimiter_width widths
                    | _, Some source_offset ->
                        dynamic_loop_unstring_target_exprs source_expr
                          source_offset delimiter_width widths
                    | None, None -> []
                  in
                  let target_assigns =
                    List.combine target_results target_exprs
                    |> List.map (fun (result, expr) ->
                         dynamic_loop_conditional_assign loop_diagnostic env
                           declarations loc active
                           (OpIdentifier result.dynamic_unstring_target_name)
                           expr)
                  in
                  let target_stmts, target_assign_diags =
                    target_assigns
                    |> List.fold_left
                         (fun (acc_stmts, acc_diags) (stmts, diags) ->
                           (acc_stmts @ stmts, acc_diags @ diags))
                         ([], [])
                  in
                  let pointer_stmts, pointer_assign_diags =
                    match pointer_context with
                    | None -> ([], [])
                    | Some pointer ->
                        if pointer_private then
                          mark_private env declarations
                            pointer.dynamic_unstring_pointer_name;
                        dynamic_loop_conditional_assign loop_diagnostic env
                          declarations loc active
                          (OpIdentifier pointer.dynamic_unstring_pointer_name)
                          (expression
                             (Printf.sprintf "UNSTRING POINTER %s next"
                                pointer.dynamic_unstring_pointer_name)
                             (string_of_int (source_width + 1)))
                  in
                  let tallying_stmts, tallying_assign_diags =
                    match tallying_result with
                    | None -> ([], [])
                    | Some (counter, _counter_decl) ->
                        if source_private then mark_private env declarations counter;
                        dynamic_loop_conditional_assign loop_diagnostic env
                          declarations loc active (OpIdentifier counter)
                          (expression_of_operand declarations
                             (OpInteger (List.length widths)))
                  in
                  let pointer_guard =
                    match pointer_context with
                    | Some pointer
                      when pointer.dynamic_unstring_pointer_static_start = None
                           && max_start >= 1 ->
                        [
                          dynamic_loop_unstring_pointer_range_guard loc active
                            pointer max_start;
                        ]
                    | _ -> []
                  in
                  let delimiter_guard =
                    match (pointer_context, source_offset) with
                    | Some pointer, None ->
                        dynamic_loop_unstring_pointer_delimiter_guard loc active
                          source_expr delimiter_expr delimiter delimiter_width
                          source_width widths pointer starts
                    | _, Some source_offset ->
                        dynamic_loop_unstring_delimiter_guard loc active
                          source_expr delimiter_expr delimiter delimiter_width
                          source_width source_offset widths
                    | None, None -> []
                  in
                  ( pointer_guard @ delimiter_guard @ target_stmts
                    @ pointer_stmts @ tallying_stmts,
                    target_assign_diags @ pointer_assign_diags
                    @ tallying_assign_diags ))
        | _ -> ([], diagnostics))
  | _ ->
      ( [],
        [
          loop_diagnostic loc
            "UNSTRING in a bounded dynamic loop body requires exactly one delimiter";
        ] )

let dynamic_loop_fixed_nonempty_bytes_operand declarations loc op role =
  match kind_of_operand declarations op with
  | KindBytes (Some width) when width > 0 ->
      ( Some
          ( width,
            expression_of_operand_with_type declarations
              (Printf.sprintf "Bytes<%d>" width)
              op ),
        [] )
  | KindBytes (Some _) ->
      (None, [ inspect_static_diagnostic loc (role ^ " must not be empty bytes") ])
  | KindBytes None | KindUnknown ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s %s is not fixed-width bytes" role
               (Cabol_common.Ast_pp.show_operand op));
        ] )
  | KindUint | KindField | KindBool ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s %s is not fixed-width bytes" role
               (Cabol_common.Ast_pp.show_operand op));
        ] )

(* DEF-E-01: dynamic-loop twin of runtime_inspect_count_statements —
   small scans keep the inline expression; wider scans bind one temporary
   per scan position (linear output). *)
(* DEF-E-01: the runtime INSPECT lowering used to inline the recursive
   partial result into BOTH ternary branches, so the emitted Compact text
   doubled per byte position (~2^width) and a runtime INSPECT over a wide
   target hung the compiler. Scan position counts within
   `max_inline_inspect_positions` keep the original inline expression (it
   stays small and keeps the direct-zkir emitter-ready shape); wider scans
   bind each position's partial result to a fresh temporary and later
   positions reference the temporaries, so the emitted source grows
   linearly with the target width. *)
let max_inline_inspect_positions = 8

let dynamic_loop_inspect_count_statements env loc target_expr target_width
    needle_expr needle_width =
  let source_desc idx =
    Printf.sprintf "INSPECT count of %s in %s at %d" needle_expr.source
      target_expr.source idx
  in
  let last_start = target_width - needle_width in
  if last_start < 0 then ([], expression (source_desc 0) "0")
  else if last_start + 1 <= max_inline_inspect_positions then
    let rec count_from idx =
      if idx + needle_width > target_width then "0"
      else
        let test =
          Printf.sprintf "(slice<%d>(%s, %d) == %s)" needle_width
            target_expr.compact idx needle_expr.compact
        in
        let on_hit =
          match count_from (idx + needle_width) with
          | "0" -> "1"
          | rest -> Printf.sprintf "(1 + %s)" rest
        in
        let on_miss = count_from (idx + 1) in
        Printf.sprintf "(%s ? %s : %s)" test on_hit on_miss
    in
    ([], expression (source_desc 0) (count_from 0))
  else
    (* MZK-O S3: memoize so every reference to position idx resolves to
       the one binding target (previously each call minted a fresh name,
       leaving dangling references); register the exact type. *)
    let temp_names = Hashtbl.create 16 in
    let temp_name idx =
      match Hashtbl.find_opt temp_names idx with
      | Some name -> name
      | None ->
          let name =
            fresh_loop_temp_typed env loc
              (Printf.sprintf "inspect_count_%d" idx)
              "Uint<64>"
          in
          Hashtbl.add temp_names idx name;
          name
    in
    let ref_at idx =
      if idx + needle_width > target_width then "0" else temp_name idx
    in
    let test_at idx =
      Printf.sprintf "(slice<%d>(%s, %d) == %s)" needle_width
        target_expr.compact idx needle_expr.compact
    in
    let binding idx =
      let on_hit =
        match ref_at (idx + needle_width) with
        | "0" -> "1"
        | rest -> Printf.sprintf "(1 + %s)" rest
      in
      let on_miss = ref_at (idx + 1) in
      Assign
        {
          target = expression (source_desc idx) (temp_name idx);
          source =
            expression (source_desc idx)
              (Printf.sprintf "(%s ? %s : %s)" (test_at idx) on_hit on_miss);
          disclosure = false;
          loc;
        }
    in
    let rec loop idx acc =
      if idx > last_start then acc
      else loop (idx + 1) (binding idx :: acc)
    in
    let prelude = loop 0 [] in
    (prelude, expression (source_desc 0) (ref_at 0))

let dynamic_loop_slice_expression source_expr offset width =
  expression
    (Printf.sprintf "slice %d:%d of %s" offset width source_expr.source)
    (Printf.sprintf "slice<%d>(%s, %d)" width source_expr.compact offset)

let dynamic_loop_bytes_concat_expression source pieces =
  let pieces = pieces |> List.filter (fun (_expr, width) -> width > 0) in
  match pieces with
  | [] -> expression source "Bytes[]"
  | [ (expr, _width) ] -> expr
  | _ ->
      let compact =
        pieces
        |> List.map (fun (expr, _width) -> "..." ^ expr.compact)
        |> String.concat ", "
      in
      expression source (Printf.sprintf "Bytes[%s]" compact)

(* DEF-E-01: dynamic-loop twin of runtime_inspect_replacement_statements —
   REPLACING ALL/FIRST bind one temporary per scan position (linear
   output); REPLACING LEADING keeps the already-linear direct expression. *)
let dynamic_loop_inspect_replacement_statements env loc replacing target_expr
    target_width search_expr search_width replacement_expr replacement_width =
  let slice_piece offset width =
    if width <= 0 then None
    else Some (dynamic_loop_slice_expression target_expr offset width, width)
  in
  let replacement_piece = (replacement_expr, replacement_width) in
  let concat_opt source pieces =
    dynamic_loop_bytes_concat_expression source
      (List.filter_map (fun x -> x) pieces)
  in
  let test_at idx =
    Printf.sprintf "(slice<%d>(%s, %d) == %s)" search_width
      target_expr.compact idx search_expr.compact
  in
  let ternary source test then_expr else_expr =
    expression source
      (Printf.sprintf "(%s ? %s : %s)" test then_expr.compact
         else_expr.compact)
  in
  let original_from idx = slice_piece idx (target_width - idx) in
  let mode_word = function `All -> "ALL" | `First -> "FIRST" in
  let source_desc mode idx =
    Printf.sprintf "INSPECT REPLACING %s from %d in %s" (mode_word mode) idx
      target_expr.source
  in
  (* MZK-O S3: memoize so every reference to position idx resolves to
     the one binding target (previously each call minted a fresh name,
     leaving dangling references); register the exact type. Widths are
     exact: callers reject search/replacement width mismatches. *)
  let temp_names = Hashtbl.create 16 in
  let temp_name idx =
    match Hashtbl.find_opt temp_names idx with
    | Some name -> name
    | None ->
        let name =
          fresh_loop_temp_typed env loc
            (Printf.sprintf "inspect_repl_%d" idx)
            (Printf.sprintf "Bytes<%d>" (target_width - idx))
        in
        Hashtbl.add temp_names idx name;
        name
  in
  let temp_ref idx =
    ( expression (source_desc `All idx) (temp_name idx),
      target_width - idx )
  in
  (* Reference to the partial replacement from position idx: a closed-form
     original suffix once no further match can start, otherwise the temp. *)
  let ref_at idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else Some (temp_ref idx)
  in
  let binding mode idx =
    let source = source_desc mode idx in
    let on_hit =
      match mode with
      | `All ->
          concat_opt source
            [ Some replacement_piece; ref_at (idx + search_width) ]
      | `First ->
          concat_opt source
            [ Some replacement_piece; original_from (idx + search_width) ]
    in
    let on_miss =
      concat_opt source [ slice_piece idx 1; ref_at (idx + 1) ]
    in
    Assign
      {
        target = expression source (temp_name idx);
        source = ternary source (test_at idx) on_hit on_miss;
        disclosure = false;
        loc;
      }
  in
  let rec bind_positions mode idx acc =
    if idx > target_width - search_width then acc
    else bind_positions mode (idx + 1) (binding mode idx :: acc)
  in
  let last_start = target_width - search_width in
  let rec replace_leading idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING LEADING from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; replace_leading (idx + search_width) ]
      in
      let on_miss =
        match original_from idx with
        | Some (expr, _width) -> expr
        | None -> expression ("empty suffix of " ^ target_expr.source) "Bytes[]"
      in
      Some
        ( ternary source (test_at idx) on_hit on_miss,
          target_width - idx )
  in
  let empty_result =
    expression
      (Printf.sprintf "empty replacement result for %s" target_expr.source)
      "Bytes[]"
  in
  (* Small scans keep the original inline expression: it stays small and
     keeps the direct-zkir emitter-ready shape. *)
  let rec inline_replace_all idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING ALL from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; inline_replace_all (idx + search_width) ]
      in
      let on_miss =
        concat_opt source [ slice_piece idx 1; inline_replace_all (idx + 1) ]
      in
      Some (ternary source (test_at idx) on_hit on_miss, target_width - idx)
  in
  let rec inline_replace_first idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING FIRST from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; original_from (idx + search_width) ]
      in
      let on_miss =
        concat_opt source [ slice_piece idx 1; inline_replace_first (idx + 1) ]
      in
      Some (ternary source (test_at idx) on_hit on_miss, target_width - idx)
  in
  match replacing with
  | ReplacingAll when last_start + 1 <= max_inline_inspect_positions ->
      let final =
        match inline_replace_all 0 with
        | Some (expr, _width) -> expr
        | None -> empty_result
      in
      ([], final)
  | ReplacingFirst when last_start + 1 <= max_inline_inspect_positions ->
      let final =
        match inline_replace_first 0 with
        | Some (expr, _width) -> expr
        | None -> empty_result
      in
      ([], final)
  | ReplacingAll ->
      let prelude =
        if last_start < 0 then [] else bind_positions `All 0 []
      in
      let final =
        match ref_at 0 with
        | Some (expr, _width) -> expr
        | None -> empty_result
      in
      (prelude, final)
  | ReplacingFirst ->
      let prelude =
        if last_start < 0 then [] else bind_positions `First 0 []
      in
      let final =
        match ref_at 0 with
        | Some (expr, _width) -> expr
        | None -> empty_result
      in
      (prelude, final)
  | ReplacingLeading ->
      let result = replace_leading 0 in
      let final = match result with Some (expr, _width) -> expr | None -> empty_result in
      ([], final)

let lower_dynamic_loop_inspect_tallying loop_diagnostic env declarations loc
    active target tallying for_what =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let occurs_binding_for_decl (decl : declaration) =
    env.occurs_bindings
    |> List.find_opt (fun binding ->
         String.equal
           (normalized_name binding.occurs_name)
           (normalized_name decl.source_name)
         && same_group_path binding.occurs_group_path decl.group_path)
  in
  let repeated_value_of_decl (decl : declaration) =
    match decl.value with
    | Some (OpInteger _ as op) -> Some op
    | Some (OpBool _ as op) -> Some op
    | Some (OpLiteral lit as op) -> (
        match bytes_width decl.value_type.compact_type with
        | Some width when String.length lit = width -> Some op
        | None -> Some op
        | _ -> None)
    | Some _ -> None
    | None -> (
        match kind_of_compact_type decl.value_type.compact_type with
        | KindUint -> Some (OpInteger 0)
        | KindBytes _ -> (
          match bytes_width decl.value_type.compact_type with
          | Some width -> (
              match zero_bytes_or_none width with
              | Some zeros -> Some (OpLiteral zeros)
              | None -> None)
          | None -> Some (OpLiteral ""))
        | KindBool -> Some (OpBool false)
        | KindField -> Some (OpInteger 0)
        | KindUnknown -> None)
  in
  let occurs_value_at (decl : declaration) index =
    match Hashtbl.find_opt env.static_array_values decl.compact_name with
    | Some values -> (
        match Hashtbl.find_opt values index with
        | Some value -> Some value
        | None ->
            if static_array_index_unknown env decl.compact_name index then
              None
            else repeated_value_of_decl decl)
    | None ->
        if static_array_index_unknown env decl.compact_name index then None
        else repeated_value_of_decl decl
  in
  let occurs_values_for_decl (decl : declaration) binding =
    let rec collect index acc =
      if index > binding.occurs_count then Some (List.rev acc)
      else
        match occurs_value_at decl index with
        | Some value -> collect (index + 1) ((index, value) :: acc)
        | None -> None
    in
    collect 1 []
  in
  let compatible_occurs_kinds target_kind needle_kind =
    match (target_kind, needle_kind) with
    | KindUint, KindUint -> true
    | KindBool, KindBool -> true
    | KindField, KindField -> true
    | KindBytes (Some target_width), KindBytes (Some needle_width) ->
        target_width = needle_width
    | _ -> false
  in
  let occurs_count_expression (decl : declaration) values needle_expr =
    let value_expr value =
      expression_of_operand_with_type declarations decl.value_type.compact_type
        value
    in
    let rec count_from = function
      | [] -> "0"
      | (_index, value) :: rest ->
          let rest_count = count_from rest in
          let current = value_expr value in
          let on_hit =
            match rest_count with
            | "0" -> "1"
            | rest -> Printf.sprintf "(1 + %s)" rest
          in
          Printf.sprintf "((%s == %s) ? %s : %s)" current.compact
            needle_expr.compact on_hit rest_count
    in
    expression
      (Printf.sprintf "INSPECT count of %s in %s" needle_expr.source target)
      (count_from values)
  in
  let lower_occurs_tallying decl binding =
    let needle_operand, unsupported_diags =
      match for_what with
      | InspectIdentifier id | InspectAll id -> (Some (OpIdentifier id), [])
      | InspectAnyAsset id ->
          (None, [ cardano_asset_inspect_diagnostic loc id ])
    in
    let values_result =
      match occurs_values_for_decl decl binding with
      | Some values -> `Values values
      | None ->
          `Diagnostics
            [
              inspect_static_diagnostic loc
                (Printf.sprintf
                   "INSPECT target %s is an OCCURS table, but not every occurrence has a materialized value"
                   target);
            ]
    in
    let storage_diags =
      match decl.storage with
      | Working -> []
      | _ ->
          [
            inspect_static_diagnostic loc
              (Printf.sprintf
                 "INSPECT target %s is %s storage, not WORKING-STORAGE"
                 decl.source_name (storage_to_string decl.storage));
          ]
    in
    let target_kind = kind_of_compact_type decl.value_type.compact_type in
    let needle_diags, needle_expr, source_private =
      match needle_operand with
      | Some op ->
          let needle_kind = kind_of_operand declarations op in
          let type_diags =
            if compatible_occurs_kinds target_kind needle_kind then []
            else
              [
                inspect_static_diagnostic loc
                  (Printf.sprintf
                     "INSPECT target %s has element type %s, but needle %s has type %s"
                     target (string_of_kind target_kind)
                     (Cabol_common.Ast_pp.show_operand op)
                     (string_of_kind needle_kind));
              ]
          in
          ( validate_operand_intrinsics declarations loc op
            @ validate_operand_maps declarations loc op
            @ type_diags,
            Some
              (expression_of_operand_with_type declarations
                 decl.value_type.compact_type op),
            operand_is_private env declarations op )
      | None -> ([], None, false)
    in
    let tallying_operand = OpIdentifier tallying in
    let tallying_decl = decl_of_operand declarations tallying_operand in
    let tallying_current_diags =
      match tallying_decl with
      | Some decl
        when decl.storage = Working
             && Hashtbl.mem env.assigned_values decl.compact_name ->
          []
      | Some decl when decl.storage = Working ->
          [
            loop_diagnostic loc
              (Printf.sprintf
                 "INSPECT TALLYING counter %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
                 decl.source_name);
          ]
      | Some decl ->
          [
            loop_diagnostic loc
              (Printf.sprintf
                 "INSPECT TALLYING counter %s is %s storage, not WORKING-STORAGE"
                 decl.source_name (storage_to_string decl.storage));
          ]
      | None ->
          [
            loop_diagnostic loc
              "INSPECT TALLYING counter is not a declared WORKING-STORAGE item";
          ]
    in
    let assignment_diags =
      validate_assignment_kind loc tallying_decl KindUint
      @ disclosure_diagnostics loc tallying_decl false
    in
    let diagnostics =
      unsupported_diags @ storage_diags @ needle_diags @ tallying_current_diags
      @ assignment_diags
    in
    match (values_result, needle_operand, needle_expr, diagnostics) with
    | `Values values, Some _needle, Some needle_expr, [] ->
        let values_private =
          values
          |> List.exists (fun (_index, value) ->
                 operand_is_private env declarations value)
        in
        let source_private = source_private || values_private in
        let count_expr = occurs_count_expression decl values needle_expr in
        if source_private then mark_private env declarations tallying;
        dynamic_loop_conditional_assign loop_diagnostic env declarations loc
          active tallying_operand count_expr
    | `Diagnostics value_diags, _, _, _ -> ([], diagnostics @ value_diags)
    | _ -> ([], diagnostics)
  in
  match
    Option.bind target_decl (fun decl ->
        Option.map (fun binding -> (decl, binding))
          (occurs_binding_for_decl decl))
  with
  | Some (decl, binding) -> lower_occurs_tallying decl binding
  | None ->
  let target_fixed, target_diags =
    match target_decl with
    | Some decl -> (
        match bytes_width decl.value_type.compact_type with
        | Some width ->
            ( Some
                ( width,
                  expression_of_operand_with_type declarations
                    (Printf.sprintf "Bytes<%d>" width)
                    target_operand ),
              [] )
        | None ->
            ( None,
              [
                inspect_static_diagnostic loc
                  (Printf.sprintf
                     "INSPECT target %s has Compact type %s, not Bytes<N>"
                     decl.source_name decl.value_type.compact_type);
              ] ))
    | None ->
        ( None,
          [
            inspect_static_diagnostic loc
              (Printf.sprintf
                 "INSPECT target %s is not declared as a fixed-width byte field"
                 target);
          ] )
  in
  let needle_operand, unsupported_diags =
    match for_what with
    | InspectIdentifier id | InspectAll id -> (Some (OpIdentifier id), [])
    | InspectAnyAsset id ->
        (None, [ cardano_asset_inspect_diagnostic loc id ])
  in
  let needle_fixed, needle_diags =
    match needle_operand with
    | Some op -> dynamic_loop_fixed_nonempty_bytes_operand declarations loc op "needle"
    | None -> (None, [])
  in
  let needle_intrinsic_diags =
    match needle_operand with
    | Some op ->
        validate_operand_intrinsics declarations loc op
        @ validate_operand_maps declarations loc op
    | None -> []
  in
  let tallying_operand = OpIdentifier tallying in
  let tallying_decl = decl_of_operand declarations tallying_operand in
  let tallying_current_diags =
    match tallying_decl with
    | Some decl
      when decl.storage = Working
           && Hashtbl.mem env.assigned_values decl.compact_name ->
        []
    | Some decl when decl.storage = Working ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "INSPECT TALLYING counter %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
               decl.source_name);
        ]
    | Some decl ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "INSPECT TALLYING counter %s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
    | None ->
        [
          loop_diagnostic loc
            "INSPECT TALLYING counter is not a declared WORKING-STORAGE item";
        ]
  in
  let assignment_diags =
    validate_assignment_kind loc tallying_decl KindUint
    @ disclosure_diagnostics loc tallying_decl false
  in
  let diagnostics =
    target_diags @ unsupported_diags @ needle_diags @ needle_intrinsic_diags
    @ tallying_current_diags @ assignment_diags
  in
  match (target_fixed, needle_fixed, diagnostics) with
  | Some (target_width, target_expr), Some (needle_width, needle_expr), [] ->
      let count_prelude, count_expr =
        dynamic_loop_inspect_count_statements env loc target_expr target_width
          needle_expr needle_width
      in
      let source_private =
        operand_is_private env declarations target_operand
        ||
        match needle_operand with
        | Some op -> operand_is_private env declarations op
        | None -> false
      in
      if source_private then mark_private env declarations tallying;
      let assign_stmts, assign_diags =
        dynamic_loop_conditional_assign loop_diagnostic env declarations loc
          active tallying_operand count_expr
      in
      (count_prelude @ assign_stmts, assign_diags)
  | _ -> ([], diagnostics)

let lower_dynamic_loop_inspect_replacing loop_diagnostic env declarations loc
    active target replacing search replacement =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let target_fixed, target_diags =
    match target_decl with
    | Some decl -> (
        match bytes_width decl.value_type.compact_type with
        | Some width ->
            ( Some
                ( width,
                  expression_of_operand_with_type declarations
                    (Printf.sprintf "Bytes<%d>" width)
                    target_operand ),
              [] )
        | None ->
            ( None,
              [
                inspect_static_diagnostic loc
                  (Printf.sprintf
                     "INSPECT REPLACING target %s has Compact type %s, not Bytes<N>"
                     decl.source_name decl.value_type.compact_type);
              ] ))
    | None ->
        ( None,
          [
            inspect_static_diagnostic loc
              (Printf.sprintf
                 "INSPECT REPLACING target %s is not declared as a fixed-width byte field"
                 target);
          ] )
  in
  let current_target_diags =
    match target_decl with
    | Some decl
      when decl.storage = Working
           && Hashtbl.mem env.assigned_values decl.compact_name ->
        []
    | Some decl when decl.storage = Working ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "INSPECT REPLACING target %s needs a current local value before it can be conditionally updated in a bounded dynamic loop"
               decl.source_name);
        ]
    | Some decl ->
        [
          loop_diagnostic loc
            (Printf.sprintf
               "INSPECT REPLACING target %s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
    | None ->
        [
          loop_diagnostic loc
            "INSPECT REPLACING target is not a declared WORKING-STORAGE item";
        ]
  in
  let search_fixed, search_diags =
    dynamic_loop_fixed_nonempty_bytes_operand declarations loc search "search"
  in
  let replacement_fixed, replacement_diags =
    dynamic_loop_fixed_nonempty_bytes_operand declarations loc replacement
      "replacement"
  in
  let intrinsic_diags =
    validate_operand_intrinsics declarations loc search
    @ validate_operand_maps declarations loc search
    @ validate_operand_intrinsics declarations loc replacement
    @ validate_operand_maps declarations loc replacement
  in
  let width_diags =
    match (search_fixed, replacement_fixed) with
    | Some (search_width, _), Some (replacement_width, _)
      when search_width = replacement_width ->
        []
    | Some (search_width, _), Some (replacement_width, _) ->
        [
          inspect_static_diagnostic loc
            (Printf.sprintf
               "search has %d bytes but replacement has %d bytes; MIDNIGHT-ZKIR-V1 does not silently resize fixed-width INSPECT targets"
               search_width replacement_width);
        ]
    | _ -> []
  in
  let assignment_diags =
    match target_fixed with
    | Some (target_width, _) ->
        validate_assignment_kind loc target_decl (KindBytes (Some target_width))
    | None -> []
  in
  let diagnostics =
    target_diags @ current_target_diags @ search_diags @ replacement_diags
    @ intrinsic_diags @ width_diags @ assignment_diags
    @ disclosure_diagnostics loc target_decl false
  in
  match (target_fixed, search_fixed, replacement_fixed, diagnostics) with
  | ( Some (target_width, target_expr),
      Some (search_width, search_expr),
      Some (replacement_width, replacement_expr),
      [] ) ->
      let replacement_prelude, source =
        dynamic_loop_inspect_replacement_statements env loc replacing
          target_expr target_width search_expr search_width replacement_expr
          replacement_width
      in
      let source_private =
        operand_is_private env declarations target_operand
        || operand_is_private env declarations search
        || operand_is_private env declarations replacement
      in
      if source_private then mark_private env declarations target;
      let assign_stmts, assign_diags =
        dynamic_loop_conditional_assign loop_diagnostic env declarations loc
          active target_operand source
      in
      (replacement_prelude @ assign_stmts, assign_diags)
  | _ -> ([], diagnostics)

let dynamic_loop_overflow_check loop_name code loc active until_expr =
  [
    If
      {
        condition =
          expression (loop_name ^ " bounded dynamic unroll check")
            (Printf.sprintf "(%s && !(%s))" active.compact until_expr.compact);
        then_body =
          [
            Reject
              {
                code;
                reason =
                  Some
                    (Printf.sprintf
                       "%s did not reach its UNTIL condition within %d unrolled iterations"
                       loop_name max_perform_unroll);
                loc;
              };
          ];
        else_body = [];
        loc;
      };
  ]

let expression_of_evaluate_value declarations conditions subject value =
  let subject_op = evaluate_subject_operand subject in
  let subject_expr = expression_of_operand declarations subject_op in
  match value.node with
  | ValueCond op ->
      let value_expr = expression_of_operand declarations op in
      expression
        (Printf.sprintf "%s IS EQUAL TO %s" subject_expr.source value_expr.source)
        (Printf.sprintf "%s == %s" subject_expr.compact value_expr.compact)
  | RangeCond (low, high) ->
      let low_expr = expression_of_operand declarations low in
      let high_expr = expression_of_operand declarations high in
      expression
        (Printf.sprintf "%s THRU %s" low_expr.source high_expr.source)
        (Printf.sprintf "(%s >= %s && %s <= %s)" subject_expr.compact
           low_expr.compact subject_expr.compact high_expr.compact)
  | Condition cond -> expression_of_condition declarations conditions cond.node

let evaluate_value_diagnostics declarations value =
  match value.node with
  | ValueCond op ->
      validate_operand_intrinsics declarations value.loc op
      @ validate_operand_maps declarations value.loc op
  | RangeCond (low, high) ->
      validate_operand_intrinsics declarations value.loc low
      @ validate_operand_intrinsics declarations value.loc high
      @ validate_operand_maps declarations value.loc low
      @ validate_operand_maps declarations value.loc high
  | Condition cond ->
      validate_condition_intrinsics declarations cond @ validate_condition_maps declarations cond

let evaluate_value_is_private env declarations conditions subject value =
  let subject_private =
    operand_is_private env declarations (evaluate_subject_operand subject)
  in
  match value.node with
  | ValueCond op -> subject_private || operand_is_private env declarations op
  | RangeCond (low, high) ->
      subject_private
      || operand_is_private env declarations low
      || operand_is_private env declarations high
  | Condition cond -> condition_is_private env declarations conditions cond

let option_exists pred = function None -> false | Some value -> pred value

let option_guarantees_terminal pred = function
  | None -> false
  | Some value -> pred value

let rec statements_have_empty_successful_exit paragraphs active stmts =
  List.exists (statement_has_empty_successful_exit paragraphs active) stmts

and statement_has_empty_successful_exit paragraphs active stmt =
  match stmt.node with
  | ExitCircuitStmt | AcceptStmt | GobackStmt None -> true
  | IfStmt { then_stmts; else_stmts; _ } ->
      statements_have_empty_successful_exit paragraphs active then_stmts
      || option_exists
           (statements_have_empty_successful_exit paragraphs active)
           else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_value, body) ->
          statements_have_empty_successful_exit paragraphs active body)
        when_clauses
      || option_exists
           (statements_have_empty_successful_exit paragraphs active)
           when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm ->
          statements_have_empty_successful_exit paragraphs active arm.arm_stmts)
        arms
      || option_exists
           (statements_have_empty_successful_exit paragraphs active)
           when_other
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      statements_have_empty_successful_exit paragraphs active at_end
      || List.exists
           (fun (_condition, body) ->
             statements_have_empty_successful_exit paragraphs active body)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = _condition, body; _ }) ->
      statements_have_empty_successful_exit paragraphs active at_end
      || statements_have_empty_successful_exit paragraphs active body
  | PerformStmt (PerformParagraph name) ->
      if paragraph_is_active active name then false
      else (
        match find_paragraph paragraphs name with
        | None -> false
        | Some body ->
            statements_have_empty_successful_exit paragraphs
              (body.paragraph_name :: active)
              body.paragraph_statements)
  | PerformStmt (PerformThru { from_para; to_para }) ->
      let bodies, diags = paragraph_range paragraphs stmt.loc from_para to_para in
      diags = []
      && paragraph_bodies_have_empty_successful_exit paragraphs active bodies
  | PerformStmt
      (PerformVarying { body; _ }
      | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ }
      | PerformTimes { body; _ }) ->
      statements_have_empty_successful_exit paragraphs active body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G2): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          statements_have_empty_successful_exit paragraphs active body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ }
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      option_exists
        (statements_have_empty_successful_exit paragraphs active)
        on_size_error
      || option_exists
           (statements_have_empty_successful_exit paragraphs active)
           not_on_size_error
  | GobackStmt (Some _) | RejectTransactionStmt _ -> false
  | MoveStmt _ | MoveDisclosureStmt _ | MoveCorresponding _ | InspectStmt _
  | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | DisplayStmt _ | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      false

and paragraph_bodies_have_empty_successful_exit paragraphs active bodies =
  List.exists
    (fun body ->
      (not (paragraph_is_active active body.paragraph_name))
      && statements_have_empty_successful_exit paragraphs
           (body.paragraph_name :: active)
           body.paragraph_statements)
    bodies

let rec source_statements_guarantee_terminal paragraphs active stmts =
  List.exists (source_statement_guarantees_terminal paragraphs active) stmts

and source_statement_guarantees_terminal paragraphs active stmt =
  match stmt.node with
  | ExitCircuitStmt | AcceptStmt | GobackStmt _ | RejectTransactionStmt _ ->
      true
  | IfStmt { then_stmts; else_stmts; _ } ->
      source_statements_guarantee_terminal paragraphs active then_stmts
      && option_guarantees_terminal
           (source_statements_guarantee_terminal paragraphs active)
           else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.for_all
        (fun (_value, body) ->
          source_statements_guarantee_terminal paragraphs active body)
        when_clauses
      && option_guarantees_terminal
           (source_statements_guarantee_terminal paragraphs active)
           when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      let unmatched_terminal =
        match when_other with
        | Some body -> source_statements_guarantee_terminal paragraphs active body
        | None -> true
      in
      List.for_all
        (fun arm ->
          source_statements_guarantee_terminal paragraphs active arm.arm_stmts)
        arms
      && unmatched_terminal
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      source_statements_guarantee_terminal paragraphs active at_end
      && List.for_all
           (fun (_condition, body) ->
             source_statements_guarantee_terminal paragraphs active body)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = _condition, body; _ }) ->
      source_statements_guarantee_terminal paragraphs active at_end
      && source_statements_guarantee_terminal paragraphs active body
  | PerformStmt (PerformParagraph name) ->
      if paragraph_is_active active name then false
      else (
        match find_paragraph paragraphs name with
        | None -> false
        | Some body ->
            source_statements_guarantee_terminal paragraphs
              (body.paragraph_name :: active)
              body.paragraph_statements)
  | PerformStmt (PerformThru { from_para; to_para }) ->
      let bodies, diags = paragraph_range paragraphs stmt.loc from_para to_para in
      diags = []
      && source_paragraph_bodies_guarantee_terminal paragraphs active bodies
  | PerformStmt _ | AddStmt _ | SubtractStmt _ | ComputeStmt _ | MoveStmt _
  | MoveDisclosureStmt _ | MoveCorresponding _ | InspectStmt _
  | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | DisplayStmt _ | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      false

and source_paragraph_bodies_guarantee_terminal paragraphs active bodies =
  List.exists
    (fun body ->
      (not (paragraph_is_active active body.paragraph_name))
      && source_statements_guarantee_terminal paragraphs
           (body.paragraph_name :: active)
           body.paragraph_statements)
    bodies

let source_statements_may_fall_through paragraphs active stmts =
  not (source_statements_guarantee_terminal paragraphs active stmts)

let source_paragraph_bodies_may_fall_through paragraphs active bodies =
  not (source_paragraph_bodies_guarantee_terminal paragraphs active bodies)

let private_empty_exit_controls_fallthrough paragraphs active selected_body
    alternative_bodies =
  let selected_has_exit =
    statements_have_empty_successful_exit paragraphs active selected_body
  in
  let selected_may_fall =
    source_statements_may_fall_through paragraphs active selected_body
  in
  let alternative_has_exit =
    List.exists
      (statements_have_empty_successful_exit paragraphs active)
      alternative_bodies
  in
  let alternative_may_fall =
    List.exists
      (source_statements_may_fall_through paragraphs active)
      alternative_bodies
  in
  (selected_has_exit && alternative_may_fall)
  || (selected_may_fall && alternative_has_exit)

let evaluate_tail_has_empty_successful_exit paragraphs active clauses when_other =
  List.exists
    (fun (_value, body) ->
      statements_have_empty_successful_exit paragraphs active body)
    clauses
  || option_exists
       (statements_have_empty_successful_exit paragraphs active)
       when_other

let evaluate_tail_may_fall_through paragraphs active clauses when_other =
  match (clauses, when_other) with
  | [], None -> true
  | [], Some body -> source_statements_may_fall_through paragraphs active body
  | _ ->
      List.exists
        (fun (_value, body) ->
          source_statements_may_fall_through paragraphs active body)
        clauses
      ||
      match when_other with
      | None -> true
      | Some body -> source_statements_may_fall_through paragraphs active body

let matching_tail_has_empty_successful_exit paragraphs active arms when_other =
  List.exists
    (fun arm ->
      statements_have_empty_successful_exit paragraphs active arm.arm_stmts)
    arms
  || option_exists
       (statements_have_empty_successful_exit paragraphs active)
       when_other

let matching_tail_may_fall_through paragraphs active arms when_other =
  List.exists
    (fun arm ->
      source_statements_may_fall_through paragraphs active arm.arm_stmts)
    arms
  ||
  match when_other with
  | Some body -> source_statements_may_fall_through paragraphs active body
  | None -> false

let search_basic_alternatives target_index when_clauses at_end =
  let other_when_bodies =
    when_clauses
    |> List.mapi (fun index (_condition, body) -> (index, body))
    |> List.filter_map (fun (index, body) ->
           if index = target_index then None else Some body)
  in
  at_end :: other_when_bodies

let search_all_alternatives at_end = [ at_end ]

let unique_locs locs =
  locs
  |> List.fold_left
       (fun acc loc -> if List.mem loc acc then acc else acc @ [ loc ])
       []

let rec source_statements_have_reachable_public_boundary declarations paragraphs
    active stmts =
  match stmts with
  | [] -> false
  | stmt :: rest ->
      source_statement_has_public_boundary declarations paragraphs active stmt
      || ((not (source_statement_guarantees_terminal paragraphs active stmt))
         && source_statements_have_reachable_public_boundary declarations
              paragraphs active rest)

and source_paragraph_bodies_have_reachable_public_boundary declarations
    paragraphs active bodies =
  match bodies with
  | [] -> false
  | body :: rest ->
      if paragraph_is_active active body.paragraph_name then
        source_paragraph_bodies_have_reachable_public_boundary declarations
          paragraphs active rest
      else
        source_statements_have_reachable_public_boundary declarations paragraphs
          (body.paragraph_name :: active)
          body.paragraph_statements
        || ((not
               (source_statements_guarantee_terminal paragraphs
                  (body.paragraph_name :: active)
                  body.paragraph_statements))
           && source_paragraph_bodies_have_reachable_public_boundary
                declarations paragraphs active rest)

and source_statement_has_public_boundary declarations paragraphs active stmt =
  match stmt.node with
  | MoveStmt (_, target)
  | MoveDisclosureStmt (_, target)
  | AddStmt { dest = target; _ }
  | SubtractStmt { dest = target; _ } -> (
      match decl_of_operand declarations target with
      | Some d -> d.storage = Ledger
      | None -> false)
  | ComputeStmt { dest; extra_dests; _ } ->
      dest :: extra_dests
      |> List.exists (fun name ->
             match find_decl declarations name with
             | Some d -> d.storage = Ledger
             | None -> false)
  | MoveCorresponding (_src, dest, _disclosure) ->
      declarations_under_group declarations dest
      |> List.exists (fun (d : declaration) -> d.storage = Ledger)
  | IfStmt { then_stmts; else_stmts; _ } ->
      source_statements_have_reachable_public_boundary declarations paragraphs
        active then_stmts
      || option_exists
           (source_statements_have_reachable_public_boundary declarations
              paragraphs active)
           else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_value, body) ->
          source_statements_have_reachable_public_boundary declarations
            paragraphs active body)
        when_clauses
      || option_exists
           (source_statements_have_reachable_public_boundary declarations
              paragraphs active)
           when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm ->
          source_statements_have_reachable_public_boundary declarations
            paragraphs active arm.arm_stmts)
        arms
      || option_exists
           (source_statements_have_reachable_public_boundary declarations
              paragraphs active)
           when_other
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      source_statements_have_reachable_public_boundary declarations paragraphs
        active at_end
      || List.exists
           (fun (_condition, body) ->
             source_statements_have_reachable_public_boundary declarations
               paragraphs active body)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = _condition, body; _ }) ->
      source_statements_have_reachable_public_boundary declarations paragraphs
        active at_end
      || source_statements_have_reachable_public_boundary declarations
           paragraphs active body
  | PerformStmt (PerformParagraph name) -> (
      if paragraph_is_active active name then false
      else
        match find_paragraph paragraphs name with
        | None -> false
        | Some body ->
            source_statements_have_reachable_public_boundary declarations
              paragraphs
              (body.paragraph_name :: active)
              body.paragraph_statements)
  | PerformStmt (PerformThru { from_para; to_para }) ->
      let bodies, diags = paragraph_range paragraphs stmt.loc from_para to_para in
      diags = []
      && source_paragraph_bodies_have_reachable_public_boundary declarations
           paragraphs active bodies
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ })
  | PerformStmt (PerformTimes { body; _ }) ->
      source_statements_have_reachable_public_boundary declarations paragraphs
        active body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G2): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          source_statements_have_reachable_public_boundary declarations
            paragraphs active body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | GobackStmt (Some _) | DisplayStmt _ -> true
  | RejectStmt _ | RejectTransactionStmt _ | GobackStmt None | AcceptStmt
  | InspectStmt _ | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _
  | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _ | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      false

let rec private_controlled_empty_exit_continuation_locs env declarations
    conditions paragraphs active stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      let condition_private =
        condition_is_private env declarations conditions condition
      in
      let alternatives =
        [ Option.value else_stmts ~default:[] ]
      in
      let then_controls =
        condition_private
        && private_empty_exit_controls_fallthrough paragraphs active then_stmts
             alternatives
      in
      let else_controls =
        match else_stmts with
        | None -> false
        | Some body ->
            condition_private
            && private_empty_exit_controls_fallthrough paragraphs active body
                 [ then_stmts ]
      in
      let direct_locs =
        if then_controls || else_controls then [ stmt.loc ] else []
      in
      let nested_locs =
        private_controlled_empty_exit_body_fallthrough_locs env declarations
          conditions paragraphs active then_stmts
        @
        match else_stmts with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body
      in
      direct_locs @ nested_locs
  | EvaluateStmt { expr; when_clauses; when_other } ->
      let rec loop clauses =
        match clauses with
        | [] -> []
        | (value, body) :: rest ->
            let condition_private =
              evaluate_value_is_private env declarations conditions expr value
            in
            let rest_has_exit =
              evaluate_tail_has_empty_successful_exit paragraphs active rest
                when_other
            in
            let rest_may_fall =
              evaluate_tail_may_fall_through paragraphs active rest when_other
            in
            let controls =
              condition_private
              && ((statements_have_empty_successful_exit paragraphs active body
                  && rest_may_fall)
                 || (source_statements_may_fall_through paragraphs active body
                    && rest_has_exit))
            in
            let locs = if controls then [ stmt.loc ] else [] in
            locs @ loop rest
      in
      let nested_locs =
        List.concat_map
          (fun (_value, body) ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body)
          when_clauses
        @
        match when_other with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body
      in
      loop when_clauses @ nested_locs
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      let direct_locs =
        if operand_is_private env declarations (OpIdentifier scrutinee) then
          let rec loop arms =
            match arms with
            | [] -> []
            | arm :: rest ->
                let rest_has_exit =
                  matching_tail_has_empty_successful_exit paragraphs active rest
                    when_other
                in
                let rest_may_fall =
                  matching_tail_may_fall_through paragraphs active rest
                    when_other
                in
                let controls =
                  (statements_have_empty_successful_exit paragraphs active
                     arm.arm_stmts
                 && rest_may_fall)
                  || (source_statements_may_fall_through paragraphs active
                        arm.arm_stmts
                     && rest_has_exit)
                in
                let locs = if controls then [ stmt.loc ] else [] in
                locs @ loop rest
          in
          loop arms
        else []
      in
      let nested_locs =
        List.concat_map
          (fun arm ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active arm.arm_stmts)
          arms
        @
        match when_other with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body
      in
      direct_locs @ nested_locs
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      let direct_locs =
        when_clauses
        |> List.mapi (fun index (condition, body) ->
               let controls =
                 condition_is_private env declarations conditions condition
                 && private_empty_exit_controls_fallthrough paragraphs active body
                      (search_basic_alternatives index when_clauses at_end)
               in
               if controls then Some stmt.loc else None)
        |> List.filter_map (fun loc -> loc)
      in
      let nested_locs =
        private_controlled_empty_exit_body_fallthrough_locs env declarations
          conditions paragraphs active at_end
        @ List.concat_map
            (fun (_condition, body) ->
              private_controlled_empty_exit_body_fallthrough_locs env
                declarations conditions paragraphs active body)
            when_clauses
      in
      direct_locs @ nested_locs
  | SearchStmt (SearchAll { at_end; when_clause = condition, body; _ }) ->
      let controls =
        condition_is_private env declarations conditions condition
        && private_empty_exit_controls_fallthrough paragraphs active body
             (search_all_alternatives at_end)
      in
      let direct_locs = if controls then [ stmt.loc ] else [] in
      let nested_locs =
        private_controlled_empty_exit_body_fallthrough_locs env declarations
          conditions paragraphs active at_end
        @ private_controlled_empty_exit_body_fallthrough_locs env declarations
            conditions paragraphs active body
      in
      direct_locs @ nested_locs
  | PerformStmt (PerformParagraph name) ->
      if paragraph_is_active active name then []
      else (
        match find_paragraph paragraphs name with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs
              (body.paragraph_name :: active)
              body.paragraph_statements)
  | PerformStmt (PerformThru { from_para; to_para }) ->
      let bodies, diags = paragraph_range paragraphs stmt.loc from_para to_para in
      if diags <> [] then []
      else
        private_controlled_empty_exit_paragraph_bodies_fallthrough_locs env
          declarations conditions paragraphs active bodies
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ }
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      let size_error_locs =
        match on_size_error with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body
      in
      let not_size_error_locs =
        match not_on_size_error with
        | None -> []
        | Some body ->
            private_controlled_empty_exit_body_fallthrough_locs env declarations
              conditions paragraphs active body
      in
      size_error_locs @ not_size_error_locs
  | _ -> []

and private_controlled_empty_exit_body_fallthrough_locs env declarations
    conditions paragraphs active stmts =
  match stmts with
  | [] -> []
  | stmt :: rest ->
      let stmt_locs =
        private_controlled_empty_exit_continuation_locs env declarations
          conditions paragraphs active stmt
      in
      let propagated_stmt_locs =
        if source_statements_may_fall_through paragraphs active rest then
          stmt_locs
        else []
      in
      let rest_locs =
        private_controlled_empty_exit_body_fallthrough_locs env declarations
          conditions paragraphs active rest
      in
      propagated_stmt_locs @ rest_locs

and private_controlled_empty_exit_paragraph_bodies_fallthrough_locs env
    declarations conditions paragraphs active bodies =
  match bodies with
  | [] -> []
  | body :: rest ->
      let body_locs =
        if paragraph_is_active active body.paragraph_name then []
        else
          private_controlled_empty_exit_body_fallthrough_locs env declarations
            conditions paragraphs
            (body.paragraph_name :: active)
            body.paragraph_statements
      in
      let propagated_body_locs =
        if source_paragraph_bodies_may_fall_through paragraphs active rest then
          body_locs
        else []
      in
      let rest_locs =
        private_controlled_empty_exit_paragraph_bodies_fallthrough_locs env
          declarations conditions paragraphs active rest
      in
      propagated_body_locs @ rest_locs

and private_controlled_empty_exit_internal_public_locs env declarations
    conditions paragraphs active stmt =
  match stmt.node with
  | PerformStmt (PerformThru { from_para; to_para }) ->
      let bodies, diags = paragraph_range paragraphs stmt.loc from_para to_para in
      if diags <> [] then []
      else
        private_controlled_empty_exit_paragraph_bodies_internal_public_locs env
          declarations conditions paragraphs active bodies
  | _ -> []

and private_controlled_empty_exit_paragraph_bodies_internal_public_locs env
    declarations conditions paragraphs active bodies =
  match bodies with
  | [] -> []
  | body :: rest ->
      let body_locs =
        if paragraph_is_active active body.paragraph_name then []
        else
          private_controlled_empty_exit_body_fallthrough_locs env declarations
            conditions paragraphs
            (body.paragraph_name :: active)
            body.paragraph_statements
      in
      let local_public_locs =
        if
          body_locs <> []
          && source_paragraph_bodies_have_reachable_public_boundary declarations
               paragraphs active rest
        then body_locs
        else []
      in
      let rest_locs =
        private_controlled_empty_exit_paragraph_bodies_internal_public_locs env
          declarations conditions paragraphs active rest
      in
      local_public_locs @ rest_locs

let evaluate_matching_field_function declarations bind_name =
  match find_decl declarations bind_name with
  | Some decl -> (
      match kind_of_compact_type decl.value_type.compact_type with
      | KindUint -> "DATA-CONSTR-FIELD-INT"
      | KindBytes _ -> "DATA-CONSTR-FIELD-BYTES"
      | KindField | KindBool | KindUnknown -> "DATA-CONSTR-FIELD-DATA")
  | None -> "DATA-CONSTR-FIELD-DATA"

type dynamic_loop_body_lowering = {
  body_stmts : statement list;
  body_diags : diagnostic list;
  active_after : expression;
  hard_exit : bool;
}

let dynamic_loop_body_result ?(hard_exit = false) body_stmts body_diags
    active_after =
  { body_stmts; body_diags; active_after; hard_exit }

let dynamic_loop_inactive = expression "PERFORM inactive" "false"

let dynamic_loop_merge_active env loc condition then_active else_active =
  dynamic_loop_temp_assign env loc "perform_active" "Boolean"
    (expression "PERFORM branch active"
       (Printf.sprintf "(%s ? %s : %s)" condition.compact
          then_active.compact else_active.compact))

let dynamic_loop_evaluate_matching_condition declarations scrutinee tag =
  expression
    (Printf.sprintf "EVALUATE MATCHING %s WHEN CONSTR %d" scrutinee tag)
    (Printf.sprintf "%s == %d"
       (compact_of_operand declarations
          (OpFunctionCall ("DATA-CONSTR-TAG", [ OpIdentifier scrutinee ])))
       tag)

let dynamic_loop_evaluate_matching_binds loop_diagnostic env declarations loc
    active scrutinee binds =
  binds
  |> List.mapi (fun index bind_name ->
         if String.equal bind_name "_" then ([], [])
         else
           let field_source =
             OpFunctionCall
               ( evaluate_matching_field_function declarations bind_name,
                 [ OpIdentifier scrutinee; OpInteger index ] )
           in
           let target = OpIdentifier bind_name in
           let target_decl = decl_of_operand declarations target in
           let source_expr = expression_of_operand declarations field_source in
           let diagnostics =
             validate_operand_intrinsics declarations loc field_source
             @ validate_assignment_source declarations loc target_decl
                 field_source
           in
           if diagnostics <> [] then ([], diagnostics)
           else
             dynamic_loop_conditional_assign loop_diagnostic env declarations loc
               active target source_expr)
  |> List.fold_left
       (fun (acc_stmts, acc_diags) (stmts, diags) ->
         (acc_stmts @ stmts, acc_diags @ diags))
       ([], [])

let dynamic_loop_no_match_result loc pending =
  dynamic_loop_body_result
    [
      If
        {
          condition = pending;
          then_body =
            [
              Reject
                {
                  code = "EM-NO-MATCH";
                  reason = Some "EVALUATE MATCHING no arm matched";
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]
    [] dynamic_loop_inactive

let rec lower_dynamic_loop_statement loop_diagnostic loop_name env declarations
    conditions active stmt =
  match stmt.node with
  | ContinueStmt -> dynamic_loop_body_result [] [] active
  | ExitPerformStmt ->
      dynamic_loop_body_result ~hard_exit:true [] [] dynamic_loop_inactive
  | ExitPerformCycleStmt ->
      (* Lane 44 r7 (G2): CYCLE is not supported on the Midnight
         target (mirrors the circuit-exit refusals below). *)
      dynamic_loop_body_result []
        [ exit_perform_cycle_diagnostic stmt.loc ]
        active
  | AcceptStmt ->
      dynamic_loop_body_result []
        [ circuit_exit_inside_loop_diagnostic stmt.loc "ACCEPT" ]
        active
  | ExitCircuitStmt ->
      dynamic_loop_body_result []
        [ circuit_exit_inside_loop_diagnostic stmt.loc "EXIT-CIRCUIT" ]
        active
  | GobackStmt None ->
      dynamic_loop_body_result []
        [ circuit_exit_inside_loop_diagnostic stmt.loc "GOBACK" ]
        active
  | GobackStmt (Some _) ->
      dynamic_loop_body_result []
        [ circuit_exit_inside_loop_diagnostic stmt.loc "GOBACK RETURNING" ]
        active
  | IfStmt { condition; then_stmts; else_stmts } ->
      let condition_read =
        dynamic_loop_guarded_condition_expression env declarations conditions
          active condition
      in
      let condition_expr = condition_read.dynamic_operand_expr in
      let condition_diags =
        validate_condition_intrinsics declarations condition
        @ validate_condition_maps declarations condition
        @ condition_read.dynamic_operand_diags
      in
      let condition_private = condition_read.dynamic_operand_private in
      if condition_private then
        mark_private_assigned_by_private_control env declarations
          (statements_assigned_identifiers conditions then_stmts
          @ statements_assigned_identifiers conditions
              (Option.value else_stmts ~default:[]));
      if condition_private && statement_has_loop_scoped_exit_perform stmt then
        dynamic_loop_body_result []
          (condition_diags @ [ nested_exit_perform_diagnostic stmt.loc ])
          active
      else
        let active_guarded_condition =
          expression condition_expr.source
            (Printf.sprintf "(%s ? (%s) : false)" active.compact
               condition_expr.compact)
        in
        let condition_setup, condition_snapshot =
          dynamic_loop_temp_assign env stmt.loc "dynamic_if_condition" "Boolean"
            active_guarded_condition
        in
        let then_active = dynamic_loop_and active condition_snapshot in
        let else_active = dynamic_loop_and_not active condition_snapshot in
        let pre_branch = snapshot_env env in
        let then_result =
          lower_dynamic_loop_body loop_diagnostic loop_name env declarations
            conditions then_active then_stmts
        in
        let then_snapshot = snapshot_env env in
        restore_env_snapshot env pre_branch;
        let else_result =
          match else_stmts with
          | None -> dynamic_loop_body_result [] [] else_active
          | Some stmts ->
              lower_dynamic_loop_body loop_diagnostic loop_name env declarations
                conditions else_active stmts
        in
        merge_env_snapshots env then_snapshot
          (match else_stmts with None -> pre_branch | Some _ -> snapshot_env env);
        let active_merge_stmts, active_after =
          dynamic_loop_merge_active env stmt.loc condition_snapshot
            then_result.active_after else_result.active_after
        in
        let lowered =
          condition_read.dynamic_operand_guards @ condition_setup
          @ then_result.body_stmts @ else_result.body_stmts
          @ active_merge_stmts
        in
        dynamic_loop_body_result lowered
          (condition_diags @ then_result.body_diags @ else_result.body_diags
         @ private_control_diagnostics declarations stmt.loc condition_private
             (then_result.body_stmts @ else_result.body_stmts))
          active_after
  | EvaluateStmt { expr; when_clauses; when_other } ->
      let has_exit = statement_has_loop_scoped_exit_perform stmt in
      let condition_diags =
        List.concat_map
          (fun (value, _body) -> evaluate_value_diagnostics declarations value)
          when_clauses
      in
      let private_exit_control =
        has_exit
        && List.exists
             (fun (value, _body) ->
               evaluate_value_is_private env declarations conditions expr value)
             when_clauses
      in
      if private_exit_control then
        dynamic_loop_body_result []
          (condition_diags @ [ nested_exit_perform_diagnostic stmt.loc ])
          active
      else
        let rec lower_clauses pending
            (clauses :
              (value_or_condition node * Cabol_common.Ast.statement node list)
              list) =
          match clauses with
          | [] -> (
              match when_other with
              | None -> dynamic_loop_body_result [] [] pending
              | Some stmts ->
                  lower_dynamic_loop_body loop_diagnostic loop_name env
                    declarations conditions pending stmts)
          | (when_value, body) :: rest ->
              let condition_read =
                dynamic_loop_guarded_evaluate_value_expression env declarations
                  conditions when_value.loc pending expr when_value
              in
              let condition_private =
                condition_read.dynamic_operand_private
              in
              if condition_private then
                mark_private_assigned_by_private_control env declarations
                  (statements_assigned_identifiers conditions body
                  @ evaluate_clause_assigned_identifiers conditions rest
                      when_other);
              let condition_expr = condition_read.dynamic_operand_expr in
              let condition_diags =
                evaluate_value_diagnostics declarations when_value
                @ condition_read.dynamic_operand_diags
              in
              let active_guarded_condition =
                expression condition_expr.source
                  (Printf.sprintf "(%s ? (%s) : false)" pending.compact
                     condition_expr.compact)
              in
              let condition_setup, condition_snapshot =
                dynamic_loop_temp_assign env stmt.loc
                  "dynamic_evaluate_condition" "Boolean" active_guarded_condition
              in
              let then_active = dynamic_loop_and pending condition_snapshot in
              let else_pending = dynamic_loop_and_not pending condition_snapshot in
              let pre_branch = snapshot_env env in
              let then_result =
                lower_dynamic_loop_body loop_diagnostic loop_name env
                  declarations conditions then_active body
              in
              let then_snapshot = snapshot_env env in
              restore_env_snapshot env pre_branch;
              let rest_result = lower_clauses else_pending rest in
              merge_env_snapshots env then_snapshot (snapshot_env env);
              let active_merge_stmts, active_after =
                dynamic_loop_merge_active env stmt.loc condition_snapshot
                  then_result.active_after rest_result.active_after
              in
              let lowered =
                condition_read.dynamic_operand_guards
                @ condition_setup @ then_result.body_stmts
                @ rest_result.body_stmts @ active_merge_stmts
              in
              dynamic_loop_body_result lowered
                ( condition_diags @ then_result.body_diags @ rest_result.body_diags
                @ private_control_diagnostics declarations stmt.loc
                    condition_private
                    (then_result.body_stmts @ rest_result.body_stmts) )
                active_after
        in
        lower_clauses active when_clauses
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      let scrutinee_private =
        operand_is_private env declarations (OpIdentifier scrutinee)
      in
      if scrutinee_private && statement_has_loop_scoped_exit_perform stmt then
        dynamic_loop_body_result []
          [ nested_exit_perform_diagnostic stmt.loc ]
          active
      else
        let rec lower_arms pending = function
          | [] -> (
              match when_other with
              | None -> dynamic_loop_no_match_result stmt.loc pending
              | Some stmts ->
                  let result =
                    lower_dynamic_loop_body loop_diagnostic loop_name env
                      declarations conditions pending stmts
                  in
                  dynamic_loop_body_result result.body_stmts result.body_diags
                    result.active_after)
          | arm :: rest ->
              if scrutinee_private then
                mark_private_assigned_by_private_control env declarations
                  (evaluate_matching_assigned_identifiers conditions
                     (arm :: rest) when_other);
              let condition_expr =
                dynamic_loop_evaluate_matching_condition declarations scrutinee
                  arm.arm_tag
              in
              let active_guarded_condition =
                expression condition_expr.source
                  (Printf.sprintf "(%s ? (%s) : false)" pending.compact
                     condition_expr.compact)
              in
              let condition_setup, condition_snapshot =
                dynamic_loop_temp_assign env stmt.loc
                  "dynamic_matching_condition" "Boolean" active_guarded_condition
              in
              let then_active = dynamic_loop_and pending condition_snapshot in
              let else_pending = dynamic_loop_and_not pending condition_snapshot in
              let pre_branch = snapshot_env env in
              let bind_stmts, bind_diags =
                dynamic_loop_evaluate_matching_binds loop_diagnostic env
                  declarations stmt.loc then_active scrutinee arm.arm_binds
              in
              let then_result =
                lower_dynamic_loop_body loop_diagnostic loop_name env
                  declarations conditions then_active arm.arm_stmts
              in
              let then_snapshot = snapshot_env env in
              restore_env_snapshot env pre_branch;
              let rest_result = lower_arms else_pending rest in
              merge_env_snapshots env then_snapshot (snapshot_env env);
              let active_merge_stmts, active_after =
                dynamic_loop_merge_active env stmt.loc condition_snapshot
                  then_result.active_after rest_result.active_after
              in
              let then_stmts = bind_stmts @ then_result.body_stmts in
              let lowered =
                condition_setup @ then_stmts @ rest_result.body_stmts
                @ active_merge_stmts
              in
              dynamic_loop_body_result lowered
                ( bind_diags @ then_result.body_diags
                @ rest_result.body_diags
                @ private_control_diagnostics declarations stmt.loc
                    scrutinee_private (then_stmts @ rest_result.body_stmts) )
                active_after
        in
        lower_arms active arms
  | MoveDisclosureStmt (source, target) ->
      let stmts, diags =
        lower_dynamic_loop_disclosure_assignment loop_diagnostic env declarations
          stmt.loc active source.node target
      in
      dynamic_loop_body_result stmts diags active
  | MoveCorresponding (src, dest, disclosure) ->
      let stmts, diags =
        lower_dynamic_loop_move_corresponding loop_diagnostic env declarations
          stmt.loc active src dest disclosure
      in
      dynamic_loop_body_result stmts diags active
  | MoveStmt (source, target) ->
      let stmts, diags =
        lower_dynamic_loop_move_statement loop_diagnostic env declarations
          stmt.loc active source.node target
      in
      dynamic_loop_body_result stmts diags active
  | SetStmt (SetIndex (id, value)) ->
      let stmts, diags =
        lower_dynamic_loop_move_statement loop_diagnostic env declarations
          stmt.loc active value (OpIdentifier id)
      in
      dynamic_loop_body_result stmts diags active
  | SetStmt (SetCondition (id, bool_val)) ->
      let stmts, diags =
        lower_dynamic_loop_set_condition loop_diagnostic env declarations
          conditions stmt.loc active id bool_val
      in
      dynamic_loop_body_result stmts diags active
  | ComputeStmt { on_size_error; not_on_size_error; _ }
    when on_size_error <> None || not_on_size_error <> None ->
      dynamic_loop_body_result []
        [ arithmetic_size_handler_diagnostic stmt.loc "COMPUTE" ]
        active
  | AddStmt { on_size_error; not_on_size_error; _ }
    when on_size_error <> None || not_on_size_error <> None ->
      dynamic_loop_body_result []
        [ arithmetic_size_handler_diagnostic stmt.loc "ADD" ]
        active
  | SubtractStmt { on_size_error; not_on_size_error; _ }
    when on_size_error <> None || not_on_size_error <> None ->
      dynamic_loop_body_result []
        [ arithmetic_size_handler_diagnostic stmt.loc "SUBTRACT" ]
        active
  | AddStmt { source; dest; disclosure = false; on_size_error = None; not_on_size_error = None; _ } ->
      let stmts, diags =
        lower_dynamic_loop_arithmetic_statement loop_diagnostic env
          declarations stmt.loc active "+" source dest
      in
      dynamic_loop_body_result stmts diags active
  | AddStmt { source; dest; disclosure = true; on_size_error = None; not_on_size_error = None; _ } ->
      let stmts, diags =
        lower_dynamic_loop_arithmetic_disclosure env declarations stmt.loc
          active "+" source dest
      in
      dynamic_loop_body_result stmts diags active
  | SubtractStmt
      { source; dest; disclosure = false; on_size_error = None; not_on_size_error = None; _ } ->
      let stmts, diags =
        lower_dynamic_loop_arithmetic_statement loop_diagnostic env
          declarations stmt.loc active "-" source dest
      in
      dynamic_loop_body_result stmts diags active
  | SubtractStmt
      { source; dest; disclosure = true; on_size_error = None; not_on_size_error = None; _ } ->
      let stmts, diags =
        lower_dynamic_loop_arithmetic_disclosure env declarations stmt.loc
          active "-" source dest
      in
      dynamic_loop_body_result stmts diags active
  | ComputeStmt { dest; extra_dests; expr; on_size_error = None; not_on_size_error = None; _ } ->
      let stmts, diags =
        lower_dynamic_loop_compute_statement loop_diagnostic env declarations
          stmt.loc active expr (dest :: extra_dests)
      in
      dynamic_loop_body_result stmts diags active
  | RejectTransactionStmt { reject_reason; reject_code } ->
      dynamic_loop_body_result
        [
          If
            {
              condition = active;
              then_body =
                [ Reject { code = reject_code; reason = reject_reason; loc = stmt.loc } ];
              else_body = [];
              loc = stmt.loc;
            };
        ]
        [] active
  | DisplayStmt op ->
      let stmts, diags =
        lower_dynamic_loop_display loop_diagnostic env declarations stmt.loc active
          op
      in
      dynamic_loop_body_result stmts diags active
  | StringStmt string_stmt ->
      let stmts, diags =
        lower_dynamic_loop_string_statement loop_diagnostic env declarations
          stmt.loc active string_stmt
      in
      dynamic_loop_body_result stmts diags active
  | UnstringStmt unstring_stmt ->
      let stmts, diags =
        lower_dynamic_loop_unstring_statement loop_diagnostic env declarations
          stmt.loc active unstring_stmt
      in
      dynamic_loop_body_result stmts diags active
  | InspectStmt { target; tallying; for_what } ->
      let stmts, diags =
        lower_dynamic_loop_inspect_tallying loop_diagnostic env declarations
          stmt.loc active target tallying for_what
      in
      dynamic_loop_body_result stmts diags active
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      let stmts, diags =
        lower_dynamic_loop_inspect_replacing loop_diagnostic env declarations
          stmt.loc active target replacing search replacement
      in
      dynamic_loop_body_result stmts diags active
  | CallStmt c ->
      let target =
        match c.call_target with CallLiteral s | CallIdentifier s -> s
      in
      if is_persistent_hash_name target then
        dynamic_loop_body_result []
          [ persistent_hash_call_diagnostic stmt.loc ]
          active
      else if data_constr_function_kind target <> None then
        let stmts, diags =
          lower_dynamic_loop_data_constr_call loop_diagnostic env declarations
            stmt.loc active target c.using_params c.returning
        in
        dynamic_loop_body_result stmts diags active
      else
        dynamic_loop_body_result []
          [
            loop_diagnostic stmt.loc
              (Printf.sprintf
                 "%s is not supported in a bounded dynamic %s body"
                 (Cabol_common.Ast_pp.show_statement stmt.node)
                 loop_name);
          ]
          active
  | _ ->
      dynamic_loop_body_result []
        [
          loop_diagnostic stmt.loc
            (Printf.sprintf
               "%s is not supported in a bounded dynamic %s body"
               (Cabol_common.Ast_pp.show_statement stmt.node)
               loop_name);
        ]
        active

and lower_dynamic_loop_body loop_diagnostic loop_name env declarations conditions active
    body =
  let rec loop acc_stmts acc_diags current_active = function
    | [] -> dynamic_loop_body_result acc_stmts acc_diags current_active
    | stmt :: rest ->
        let result =
          lower_dynamic_loop_statement loop_diagnostic loop_name env
            declarations conditions current_active stmt
        in
        let acc_stmts = acc_stmts @ result.body_stmts in
        let acc_diags = acc_diags @ result.body_diags in
        if result.hard_exit then
          dynamic_loop_body_result ~hard_exit:true acc_stmts acc_diags
            result.active_after
        else loop acc_stmts acc_diags result.active_after rest
  in
  loop [] [] active body

let runtime_varying_operand_diagnostics env declarations loc label target_kind
    operand =
  let kind = kind_of_operand declarations operand in
  let type_diags =
    match (target_kind, kind) with
    | KindUint, KindUint -> []
    | KindUint, KindUnknown ->
        [
          perform_static_varying_diagnostic loc
            (Printf.sprintf "%s value has unknown integer type" label);
        ]
    | KindUint, _ ->
        [
          perform_static_varying_diagnostic loc
            (Printf.sprintf "%s value must be an unsigned integer, but found %s"
               label (string_of_kind kind));
        ]
    | KindUnknown, _ ->
        [
          perform_static_varying_diagnostic loc
            "varying target has unknown integer type";
        ]
    | (KindBytes _ | KindField | KindBool), _ ->
        [
          perform_static_varying_diagnostic loc
            "varying target must be a WORKING-STORAGE unsigned integer item";
        ]
  in
  let privacy_diags =
    if operand_is_private env declarations operand then
      [
        perform_static_varying_diagnostic loc
          (Printf.sprintf "%s value must be public for bounded dynamic unrolling" label);
      ]
    else []
  in
  type_diags @ privacy_diags

let lower_runtime_perform_varying env declarations conditions loc varying
    (from_op : operand node) (by_op : operand node) until body static_diags =
  if condition_is_private env declarations conditions until then
    ( [],
      static_diags
      @ [
          perform_static_varying_diagnostic loc
            "UNTIL condition must be public for bounded dynamic unrolling";
        ] )
  else
    match
      dynamic_loop_target_decl perform_static_varying_diagnostic declarations loc
        (OpIdentifier varying)
    with
    | None, diags -> ([], static_diags @ diags)
    | Some varying_decl, _ ->
        let varying_kind =
          kind_of_compact_type varying_decl.value_type.compact_type
        in
        let bound_diags =
          runtime_varying_operand_diagnostics env declarations from_op.loc
            "FROM" varying_kind from_op.node
          @ runtime_varying_operand_diagnostics env declarations by_op.loc "BY"
              varying_kind by_op.node
        in
        if bound_diags <> [] then ([], static_diags @ bound_diags)
        else (
          mark_dynamic_loop_assignment env varying_decl;
          let from_setup, from_expr =
            dynamic_loop_temp_assign env loc "perform_from"
              varying_decl.value_type.compact_type
              (expression_of_operand declarations from_op.node)
          in
          let step_setup, step_expr =
            dynamic_loop_temp_assign env loc "perform_step"
              varying_decl.value_type.compact_type
              (expression_of_operand declarations by_op.node)
          in
          let rec build acc_stmts acc_diags previous_active current_expr
              remaining =
            if remaining = 0 then
              let set_stmts, set_diags =
                dynamic_loop_set_varying_expr env declarations loc previous_active
                  varying current_expr
              in
              let until_read =
                dynamic_loop_guarded_condition_expression env declarations
                  conditions previous_active until
              in
              if until_read.dynamic_operand_diags <> [] then
                ( acc_stmts @ set_stmts
                  @ until_read.dynamic_operand_guards,
                  acc_diags @ set_diags @ until_read.dynamic_operand_diags )
              else
                ( acc_stmts @ set_stmts
                  @ until_read.dynamic_operand_guards
                @ dynamic_loop_overflow_check "PERFORM VARYING"
                    "PERFORM-UNROLL-LIMIT" loc previous_active
                    until_read.dynamic_operand_expr,
                  acc_diags @ set_diags )
            else
              let set_stmts, set_diags =
                dynamic_loop_set_varying_expr env declarations loc previous_active
                  varying current_expr
              in
              let until_read =
                dynamic_loop_guarded_condition_expression env declarations
                  conditions previous_active until
              in
              if until_read.dynamic_operand_diags <> [] then
                ( acc_stmts @ set_stmts
                  @ until_read.dynamic_operand_guards,
                  acc_diags @ set_diags @ until_read.dynamic_operand_diags )
              else
                let active_stmts, active_expr =
                  dynamic_loop_active_assign env loc previous_active
                    until_read.dynamic_operand_expr
                in
                let body_result =
                  lower_dynamic_loop_body perform_static_varying_diagnostic
                    "PERFORM VARYING" env declarations conditions active_expr body
                in
                if body_result.body_diags <> [] || body_result.hard_exit then
                  ( acc_stmts @ set_stmts
                    @ until_read.dynamic_operand_guards @ active_stmts
                    @ body_result.body_stmts,
                    acc_diags @ set_diags @ body_result.body_diags )
                else
                  let next_stmts, next_expr =
                    dynamic_loop_next_index env loc
                      varying_decl.value_type.compact_type
                      body_result.active_after current_expr step_expr
                  in
                  build
                    (acc_stmts @ set_stmts
                   @ until_read.dynamic_operand_guards @ active_stmts
                   @ body_result.body_stmts
                   @ next_stmts)
                    (acc_diags @ set_diags @ body_result.body_diags)
                    body_result.active_after next_expr (remaining - 1)
          in
          let initial_active = expression "PERFORM active" "true" in
          let stmts, diags =
            build
              (from_setup @ step_setup @ dynamic_loop_zero_step_check loc step_expr)
              static_diags initial_active from_expr max_perform_unroll
          in
          (stmts, diags))

let lower_dynamic_perform_varying env declarations conditions loc varying from by
    until body initial_bindings static_diags =
  let static_from = int_of_operand declarations initial_bindings from.node in
  let static_by = int_of_operand declarations initial_bindings by.node in
  match (static_from, static_by) with
  | Some _, Some 0 ->
      ( [],
        static_diags
        @ [ perform_static_varying_diagnostic loc "BY value must not be zero" ] )
  | None, _ | _, None ->
      lower_runtime_perform_varying env declarations conditions loc varying from
        by until body static_diags
  | Some start, Some step ->
      if condition_is_private env declarations conditions until then
        ( [],
          static_diags
          @ [
              perform_static_varying_diagnostic loc
                "UNTIL condition must be public for bounded dynamic unrolling";
            ] )
      else
        match
          dynamic_loop_target_decl perform_static_varying_diagnostic
            declarations loc (OpIdentifier varying)
        with
        | None, diags -> ([], static_diags @ diags)
        | Some varying_decl, _ ->
            mark_dynamic_loop_assignment env varying_decl;
            let rec build acc_stmts acc_diags bindings previous_active current
                remaining =
              if remaining = 0 then
                let set_stmts, set_diags =
                  dynamic_loop_set_varying env declarations loc previous_active
                    varying current
                in
                let until_read =
                  dynamic_loop_guarded_condition_expression env declarations
                    conditions previous_active until
                in
                if until_read.dynamic_operand_diags <> [] then
                  ( acc_stmts @ set_stmts
                    @ until_read.dynamic_operand_guards,
                    acc_diags @ set_diags @ until_read.dynamic_operand_diags )
                else
                  ( acc_stmts @ set_stmts
                    @ until_read.dynamic_operand_guards
                  @ dynamic_loop_overflow_check "PERFORM VARYING"
                      "PERFORM-UNROLL-LIMIT" loc previous_active
                      until_read.dynamic_operand_expr,
                    acc_diags @ set_diags )
              else
                let set_stmts, set_diags =
                  dynamic_loop_set_varying env declarations loc previous_active
                    varying current
                in
                let until_read =
                  dynamic_loop_guarded_condition_expression env declarations
                    conditions previous_active until
                in
                if until_read.dynamic_operand_diags <> [] then
                  ( acc_stmts @ set_stmts
                    @ until_read.dynamic_operand_guards,
                    acc_diags @ set_diags @ until_read.dynamic_operand_diags )
                else
                  let active_stmts, active_expr =
                    dynamic_loop_active_assign env loc previous_active
                      until_read.dynamic_operand_expr
                  in
                  let iteration_bindings =
                    set_int_binding bindings varying current
                  in
                  match
                    plan_dynamic_loop_body declarations conditions
                      iteration_bindings body
                  with
                  | LoopBodyDiagnostics diags ->
                      ( acc_stmts @ set_stmts
                        @ until_read.dynamic_operand_guards @ active_stmts,
                        acc_diags @ set_diags @ diags )
                  | LoopExits (planned_body, _next_bindings) ->
                      let body_result =
                        lower_dynamic_loop_body perform_static_varying_diagnostic
                          "PERFORM VARYING" env declarations conditions
                          active_expr planned_body
                      in
                      ( acc_stmts @ set_stmts
                        @ until_read.dynamic_operand_guards @ active_stmts
                        @ body_result.body_stmts,
                        acc_diags @ set_diags @ body_result.body_diags )
                  | LoopContinues (planned_body, next_bindings) ->
                      let body_result =
                        lower_dynamic_loop_body perform_static_varying_diagnostic
                          "PERFORM VARYING" env declarations conditions
                          active_expr planned_body
                      in
                      if body_result.body_diags <> [] || body_result.hard_exit
                      then
                        ( acc_stmts @ set_stmts
                          @ until_read.dynamic_operand_guards @ active_stmts
                          @ body_result.body_stmts,
                          acc_diags @ set_diags @ body_result.body_diags )
                      else
                        (match fold_int_arithmetic Add current step with
                         | Some next_current ->
                             build
                               (acc_stmts @ set_stmts
                              @ until_read.dynamic_operand_guards @ active_stmts
                              @ body_result.body_stmts)
                               (acc_diags @ set_diags @ body_result.body_diags)
                               next_bindings body_result.active_after next_current
                               (remaining - 1)
                         | None ->
                             ( acc_stmts @ set_stmts
                               @ until_read.dynamic_operand_guards @ active_stmts
                               @ body_result.body_stmts,
                               acc_diags @ set_diags @ body_result.body_diags
                               @ [
                                   perform_static_varying_diagnostic loc
                                     "PERFORM VARYING counter overflow: \
                                      folded value is outside the OCaml \
                                      int range";
                                 ] ))
            in
            let initial_active = expression "PERFORM active" "true" in
            let stmts, diags =
              build [] static_diags initial_bindings initial_active start
                max_perform_unroll
            in
            (stmts, diags)

let lower_dynamic_perform_until env declarations conditions loc until body
    initial_bindings static_diags =
  if condition_is_private env declarations conditions until then
    ( [],
      static_diags
      @ [
          perform_static_until_diagnostic loc
            "UNTIL condition must be public for bounded dynamic unrolling";
        ] )
  else
    let rec build acc_stmts acc_diags bindings previous_active remaining =
      if remaining = 0 then
        let until_read =
          dynamic_loop_guarded_condition_expression env declarations conditions
            previous_active until
        in
        if until_read.dynamic_operand_diags <> [] then
          ( acc_stmts @ until_read.dynamic_operand_guards,
            acc_diags @ until_read.dynamic_operand_diags )
        else
          ( acc_stmts @ until_read.dynamic_operand_guards
          @ dynamic_loop_overflow_check "PERFORM UNTIL"
              "PERFORM-UNTIL-UNROLL-LIMIT" loc previous_active
              until_read.dynamic_operand_expr,
            acc_diags )
      else
        let until_read =
          dynamic_loop_guarded_condition_expression env declarations conditions
            previous_active until
        in
        if until_read.dynamic_operand_diags <> [] then
          ( acc_stmts @ until_read.dynamic_operand_guards,
            acc_diags @ until_read.dynamic_operand_diags )
        else
          let active_stmts, active_expr =
            dynamic_loop_active_assign env loc previous_active
              until_read.dynamic_operand_expr
          in
          match plan_dynamic_loop_body declarations conditions bindings body with
          | LoopBodyDiagnostics diags ->
              ( acc_stmts @ until_read.dynamic_operand_guards @ active_stmts,
                acc_diags @ diags )
          | LoopExits (planned_body, _next_bindings) ->
              let body_result =
                lower_dynamic_loop_body perform_static_until_diagnostic
                  "PERFORM UNTIL" env declarations conditions active_expr
                  planned_body
              in
              ( acc_stmts @ until_read.dynamic_operand_guards @ active_stmts
                @ body_result.body_stmts,
                acc_diags @ body_result.body_diags )
          | LoopContinues (planned_body, next_bindings) ->
              let body_result =
                lower_dynamic_loop_body perform_static_until_diagnostic
                  "PERFORM UNTIL" env declarations conditions active_expr
                  planned_body
              in
              if body_result.body_diags <> [] || body_result.hard_exit then
                ( acc_stmts @ until_read.dynamic_operand_guards @ active_stmts
                  @ body_result.body_stmts,
                  acc_diags @ body_result.body_diags )
              else
                build
                  (acc_stmts @ until_read.dynamic_operand_guards @ active_stmts
                 @ body_result.body_stmts)
                  (acc_diags @ body_result.body_diags)
                  next_bindings body_result.active_after (remaining - 1)
    in
    let initial_active = expression "PERFORM active" "true" in
    build [] static_diags initial_bindings initial_active max_perform_unroll

let mark_assignment_privacy env source_is_private target_decl =
  Option.iter
    (fun (d : declaration) ->
      Hashtbl.replace env.assigned_values d.compact_name ();
      Hashtbl.remove env.static_values d.compact_name;
      Hashtbl.remove env.static_int_values d.compact_name;
      clear_static_array_values env d.compact_name)
    target_decl;
  if source_is_private then
    match target_decl with
    | Some d when d.storage = Ledger -> ()
    | Some d -> Hashtbl.replace env.private_values d.compact_name ()
    | None -> ()

let find_occurs_binding_now env table_name =
  let key = normalized_name table_name in
  env.occurs_bindings
  |> List.find_opt (fun binding ->
       String.equal (normalized_name binding.occurs_name) key)

let find_occurs_binding_for_decl env (decl : declaration) =
  env.occurs_bindings
  |> List.find_opt (fun binding ->
       String.equal
         (normalized_name binding.occurs_name)
         (normalized_name decl.source_name)
       && same_group_path binding.occurs_group_path decl.group_path)

let static_repeated_value_of_decl (decl : declaration) =
  match decl.value with
  | Some (OpInteger _ as op) -> Some op
  | Some (OpBool _ as op) -> Some op
  | Some (OpLiteral lit as op) -> (
      match bytes_width decl.value_type.compact_type with
      | Some width when String.length lit = width -> Some op
      | None -> Some op
      | _ -> None)
  | Some _ -> None
  | None -> (
      match kind_of_compact_type decl.value_type.compact_type with
      | KindUint -> Some (OpInteger 0)
      | KindBytes _ -> (
        match bytes_width decl.value_type.compact_type with
        | Some width -> (
            match zero_bytes_or_none width with
            | Some zeros -> Some (OpLiteral zeros)
            | None -> None)
        | None -> Some (OpLiteral ""))
      | KindBool -> Some (OpBool false)
      | KindField -> Some (OpInteger 0)
      | KindUnknown -> None)

let static_array_override env (decl : declaration) index =
  match Hashtbl.find_opt env.static_array_values decl.compact_name with
  | None -> None
  | Some values -> Hashtbl.find_opt values index

let install_static_array_value env (decl : declaration) index value =
  clear_static_array_killed env decl.compact_name index;
  let values =
    match Hashtbl.find_opt env.static_array_values decl.compact_name with
    | Some values -> values
    | None ->
        let values = Hashtbl.create 8 in
        Hashtbl.replace env.static_array_values decl.compact_name values;
        values
  in
  Hashtbl.replace values index value

let rec static_occurs_value_of_decl_access env declarations (decl : declaration)
    index_operand =
  match find_occurs_binding_for_decl env decl with
  | Some binding when decl.storage = Working -> (
      match static_integer_of_operand_now env declarations index_operand with
      | Some index when index >= 1 && index <= binding.occurs_count -> (
          match static_array_override env decl index with
          | Some value -> Some value
          | None ->
              if static_array_index_unknown env decl.compact_name index then
                None
              else static_repeated_value_of_decl decl)
      | _ -> None)
  | _ -> None

and static_occurs_value_of_access env declarations table_name index_operand =
  match find_decl declarations table_name with
  | Some decl -> static_occurs_value_of_decl_access env declarations decl index_operand
  | None -> None

and static_literal_of_operand_now env declarations = function
  | OpLiteral lit -> Some lit
  | OpArrayAccess (id, [ index ]) -> (
      match static_occurs_value_of_access env declarations id index with
      | Some (OpLiteral lit) -> Some lit
      | _ -> None)
  | OpQualifiedArray (field, record, [ index ]) -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, [ index ])) with
      | Some decl -> (
          match static_occurs_value_of_decl_access env declarations decl index with
          | Some (OpLiteral lit) -> Some lit
          | _ -> None)
      | None -> None)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ as op -> (
      match decl_of_operand declarations op with
      | Some decl -> Hashtbl.find_opt env.static_values decl.compact_name
      | None -> None)
  | OpDecimal (v, s) ->
      Some (Cabol_common.Ast_pp.decimal_literal_text v s)
  | OpInteger _ | OpBool _ | OpFunctionCall _ -> None

and static_integer_of_operand_now env declarations = function
  | OpInteger n -> Some n
  | OpLiteral lit -> int_of_string_opt lit
  | OpArrayAccess (id, [ index ]) -> (
      match static_occurs_value_of_access env declarations id index with
      | Some (OpInteger n) -> Some n
      | Some (OpLiteral lit) -> int_of_string_opt lit
      | _ -> None)
  | OpQualifiedArray (field, record, [ index ]) -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, [ index ])) with
      | Some decl -> (
          match static_occurs_value_of_decl_access env declarations decl index with
          | Some (OpInteger n) -> Some n
          | Some (OpLiteral lit) -> int_of_string_opt lit
          | _ -> None)
      | None -> None)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _
  | OpQualifiedArray _ as op -> (
      match decl_of_operand declarations op with
      | Some decl -> Hashtbl.find_opt env.static_int_values decl.compact_name
      | None -> None)
  | OpDecimal (v, 0) -> Some v | OpDecimal _ -> None
  | OpBool _ | OpFunctionCall _ -> None

let rec static_integer_of_arithmetic_now env declarations expr =
  match expr.node with
  | AEOperand op -> static_integer_of_operand_now env declarations op
  | AEBinary (left, op, right) -> (
      match
        ( static_integer_of_arithmetic_now env declarations left,
          static_integer_of_arithmetic_now env declarations right )
      with
      | Some l, Some r -> fold_int_arithmetic op l r
      | _ -> None)
  | AELengthOf _ -> None

let install_static_assignment_now env target_decl source_static =
  match (target_decl, source_static) with
  | Some decl, Some lit when decl.storage = Working -> (
      match bytes_width decl.value_type.compact_type with
      | Some width when String.length lit = width ->
          Hashtbl.replace env.static_values decl.compact_name lit
      | _ -> ())
  | _ -> ()

let install_static_integer_assignment_now env target_decl source_static =
  match (target_decl, source_static) with
  | Some decl, Some n when decl.storage = Working -> (
      match kind_of_compact_type decl.value_type.compact_type with
      | KindUint -> Hashtbl.replace env.static_int_values decl.compact_name n
      | _ -> ())
  | _ -> ()

let install_static_bytes_for_decl env target_decl lit =
  match target_decl with
  | Some decl when decl.storage = Working -> (
      match bytes_width decl.value_type.compact_type with
      | Some width when String.length lit = width ->
          Hashtbl.replace env.static_values decl.compact_name lit
      | _ -> ())
  | _ -> ()

let static_operand_for_decl env declarations (decl : declaration) source =
  match kind_of_compact_type decl.value_type.compact_type with
  | KindUint ->
      Option.map
        (fun n -> OpInteger n)
        (static_integer_of_operand_now env declarations source)
  | KindBytes _ ->
      Option.map
        (fun lit -> OpLiteral lit)
        (static_literal_of_operand_now env declarations source)
  | KindBool -> (
      match source with OpBool _ as op -> Some op | _ -> None)
  | KindField | KindUnknown -> None

let materialized_occurs_value_of_operand env declarations = function
  | OpArrayAccess (id, [ index ]) ->
      static_occurs_value_of_access env declarations id index
  | OpQualifiedArray (field, record, [ index ]) -> (
      match
        decl_of_operand declarations (OpQualifiedArray (field, record, [ index ]))
      with
      | Some decl -> static_occurs_value_of_decl_access env declarations decl index
      | None -> None)
  | _ -> None

let stable_runtime_operand declarations = function
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ as op -> (
      match decl_of_operand declarations op with
      | Some decl -> decl.storage = Linkage || decl.storage = Ledger
      | None -> false)
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> true
  | OpFunctionCall _ | OpArrayAccess _ | OpQualifiedArray _ -> false

let assignable_materialized_kind target_kind source_kind =
  match (target_kind, source_kind) with
  | KindBytes _, KindBytes _ -> true
  | KindUint, KindUint -> true
  | KindField, (KindField | KindUint) -> true
  | KindBool, KindBool -> true
  | _ -> false

let rec materialized_source_operand env declarations source =
  match materialized_occurs_value_of_operand env declarations source with
  | Some value -> Some value
  | None -> (
      let static_source =
        match kind_of_operand declarations source with
        | KindUint ->
            Option.map
              (fun n -> OpInteger n)
              (static_integer_of_operand_now env declarations source)
        | KindBytes _ ->
            Option.map
              (fun lit -> OpLiteral lit)
              (static_literal_of_operand_now env declarations source)
        | KindBool -> (match source with OpBool _ as op -> Some op | _ -> None)
        | KindField | KindUnknown -> None
      in
      match static_source with
      | Some value -> Some value
      | None -> (
          match source with
          | OpFunctionCall (fname, args)
            when is_persistent_hash_name fname
                 || data_constr_function_kind fname <> None -> (
              let materialized_args =
                args |> List.map (materialized_source_operand env declarations)
              in
              if List.for_all Option.is_some materialized_args then
                Some (OpFunctionCall (fname, List.map Option.get materialized_args))
              else None)
          | _ when stable_runtime_operand declarations source -> Some source
          | _ -> None))

let materialized_operand_for_decl env declarations (decl : declaration) source =
  match static_operand_for_decl env declarations decl source with
  | Some value -> Some value
  | None ->
      let target_kind = kind_of_compact_type decl.value_type.compact_type in
      (match materialized_source_operand env declarations source with
      | Some value
        when assignable_materialized_kind target_kind
               (kind_of_operand declarations value) ->
          Some value
      | _ -> None)

let expression_of_operand_static env declarations op =
  match op with
  | OpArrayAccess _ | OpQualifiedArray _ -> (
      match materialized_occurs_value_of_operand env declarations op with
      | Some value ->
          expression_of_operand_with_type declarations
            (compact_type_of_operand declarations op)
            value
      | None -> expression_of_operand declarations op)
  | _ -> expression_of_operand declarations op

let arithmetic_op_to_compact = function
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> failwith divide_not_expressible

let rec compact_of_arithmetic_expr_static env declarations expr =
  match static_integer_of_arithmetic_now env declarations expr with
  | Some n -> string_of_int n
  | None -> (
      match expr.node with
      | AEOperand op -> (expression_of_operand_static env declarations op).compact
      | AEBinary (left, op, right) ->
          Printf.sprintf "(%s %s %s)"
            (compact_of_arithmetic_expr_static env declarations left)
            (arithmetic_op_to_compact op)
            (compact_of_arithmetic_expr_static env declarations right)
      | AELengthOf id -> Printf.sprintf "%s.length" (compact_name_of_identifier id))

let rec compact_of_condition_static env declarations conditions = function
  | CondCompare (left, op, right) ->
      Printf.sprintf "%s %s %s"
        (compact_of_arithmetic_expr_static env declarations left)
        (comparison_to_compact op)
        (compact_of_arithmetic_expr_static env declarations right)
  | CondIdentifier (id, _qualifier) -> (
      match find_condition conditions id with
      | Some c -> (
          match integer_literal_from_string c.condition_value with
          | Some n -> Printf.sprintf "%s == %d" c.field_compact_name n
          | None ->
              Printf.sprintf "%s == %s" c.field_compact_name
                (condition_value_compact declarations c))
      | None -> compact_name_of_identifier id)
  | CondQualified (cond_name, _field, _record) -> (
      match find_condition conditions cond_name with
      | Some c -> (
          match integer_literal_from_string c.condition_value with
          | Some n -> Printf.sprintf "%s == %d" c.field_compact_name n
          | None ->
              Printf.sprintf "%s == %s" c.field_compact_name
                (condition_value_compact declarations c))
      | None -> compact_name_of_identifier cond_name)
  | CondContains (list, item) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
        (compact_name_of_identifier item)
  | CondContainsOp (list, op) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
        (expression_of_operand_static env declarations op).compact
  | CondIn (op, arr) ->
      Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier arr)
        (expression_of_operand_static env declarations op).compact
  | CondNot c ->
      Printf.sprintf "!(%s)"
        (compact_of_condition_static env declarations conditions c.node)
  | CondAnd (a, b) ->
      Printf.sprintf "(%s && %s)"
        (compact_of_condition_static env declarations conditions a.node)
        (compact_of_condition_static env declarations conditions b.node)
  | CondOr (a, b) ->
      Printf.sprintf "(%s || %s)"
        (compact_of_condition_static env declarations conditions a.node)
        (compact_of_condition_static env declarations conditions b.node)
  | CondTrue -> "true"
  | CondFalse -> "false"

let expression_of_condition_static env declarations conditions cond =
  expression
    (Cabol_common.Ast_pp.show_condition cond)
    (compact_of_condition_static env declarations conditions cond)

let expression_of_evaluate_value_static env declarations conditions subject value =
  let subject_op = evaluate_subject_operand subject in
  let subject_expr = expression_of_operand_static env declarations subject_op in
  match value.node with
  | ValueCond op ->
      let value_expr = expression_of_operand_static env declarations op in
      expression
        (Printf.sprintf "%s IS EQUAL TO %s" subject_expr.source value_expr.source)
        (Printf.sprintf "%s == %s" subject_expr.compact value_expr.compact)
  | RangeCond (low, high) ->
      let low_expr = expression_of_operand_static env declarations low in
      let high_expr = expression_of_operand_static env declarations high in
      expression
        (Printf.sprintf "%s THRU %s" low_expr.source high_expr.source)
        (Printf.sprintf "(%s >= %s && %s <= %s)" subject_expr.compact
           low_expr.compact subject_expr.compact high_expr.compact)
  | Condition cond ->
      expression_of_condition_static env declarations conditions cond.node

let rec static_occurs_access_diagnostics env declarations loc display_name decl
    indices =
  let index_diags =
    List.concat_map
      (validate_operand_static_occurs_access env declarations loc)
      indices
  in
  let access_diags =
    match indices with
    | [ index ] -> (
        match static_integer_of_operand_now env declarations index with
        | Some _ -> (
            match static_occurs_value_of_decl_access env declarations decl index with
            | Some _ -> []
            | None ->
                [
                  static_occurs_array_diagnostic loc display_name
                    "the occurrence does not have a static local value";
                ])
        | None ->
            [
              static_occurs_array_diagnostic loc display_name
                "the index is not a static integer";
            ])
    | _ ->
        [
          static_occurs_array_diagnostic loc display_name
            "exactly one static index is required";
        ]
  in
  index_diags @ access_diags

and validate_operand_static_occurs_access env declarations loc = function
  | OpArrayAccess (id, indices) as op -> (
      match find_decl declarations id with
      | Some { map_of = Some _; _ } ->
          List.concat_map
            (validate_operand_static_occurs_access env declarations loc)
            indices
      | Some _ when fixed_byte_index_access declarations op <> None ->
          List.concat_map
            (validate_operand_static_occurs_access env declarations loc)
            indices
      | Some decl ->
          static_occurs_access_diagnostics env declarations loc id decl indices
      | None ->
          [
            static_occurs_array_diagnostic loc id
              "the target is not a local OCCURS table";
          ])
  | OpQualifiedArray (field, record, indices) as op -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, indices)) with
      | Some _ when fixed_byte_index_access declarations op <> None ->
          List.concat_map
            (validate_operand_static_occurs_access env declarations loc)
            indices
      | Some decl ->
          static_occurs_access_diagnostics env declarations loc field decl indices
      | None ->
          [
            static_occurs_array_diagnostic loc field
              "the qualified target is not a local OCCURS table";
          ])
  | OpFunctionCall (_fname, args) ->
      List.concat_map
        (validate_operand_static_occurs_access env declarations loc)
        args
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      []

let rec validate_arithmetic_static_occurs_access env declarations expr =
  match expr.node with
  | AEOperand op ->
      validate_operand_static_occurs_access env declarations expr.loc op
  | AEBinary (left, _op, right) ->
      validate_arithmetic_static_occurs_access env declarations left
      @ validate_arithmetic_static_occurs_access env declarations right
  | AELengthOf _ -> []

let rec validate_condition_static_occurs_access env declarations condition =
  match condition.node with
  | CondCompare (left, _op, right) ->
      validate_arithmetic_static_occurs_access env declarations left
      @ validate_arithmetic_static_occurs_access env declarations right
  | CondContainsOp (_, op) | CondIn (op, _) ->
      validate_operand_static_occurs_access env declarations condition.loc op
  | CondNot c -> validate_condition_static_occurs_access env declarations c
  | CondAnd (a, b) | CondOr (a, b) ->
      validate_condition_static_occurs_access env declarations a
      @ validate_condition_static_occurs_access env declarations b
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse ->
      []

let validate_evaluate_value_static_occurs_access env declarations value =
  match value.node with
  | ValueCond op ->
      validate_operand_static_occurs_access env declarations value.loc op
  | RangeCond (low, high) ->
      validate_operand_static_occurs_access env declarations value.loc low
      @ validate_operand_static_occurs_access env declarations value.loc high
  | Condition cond ->
      validate_condition_static_occurs_access env declarations cond

type dynamic_occurs_read =
  | Not_dynamic_occurs_read
  | Dynamic_occurs_read of {
      guards : statement list;
      source : expression option;
      source_private : bool;
      diagnostics : diagnostic list;
    }

let static_occurs_values_for_decl env declarations (decl : declaration) binding =
  let rec collect index acc =
    if index > binding.occurs_count then Some (List.rev acc)
    else
      match
        static_occurs_value_of_decl_access env declarations decl (OpInteger index)
      with
      | Some value -> collect (index + 1) ((index, value) :: acc)
      | None -> None
  in
  collect 1 []

let dynamic_occurs_conditional_expression declarations (decl : declaration)
    index_expr values display_name =
  let value_expr value =
    expression_of_operand_with_type declarations decl.value_type.compact_type value
  in
  let rec compact_of_values = function
    | [] -> None
    | [ (_index, value) ] -> Some (value_expr value).compact
    | (index, value) :: rest -> (
        match compact_of_values rest with
        | Some rest_compact ->
            Some
              (Printf.sprintf "(%s == %d ? %s : %s)" index_expr.compact index
                 (value_expr value).compact rest_compact)
        | None -> None)
  in
  Option.map
    (fun compact ->
      expression
        (Printf.sprintf "%s(%s)" display_name index_expr.source)
        compact)
    (compact_of_values values)

let dynamic_occurs_range_guard loc display_name index_expr occurs_count =
  let reason =
    Printf.sprintf "OCCURS index for %s must be between 1 and %d" display_name
      occurs_count
  in
  If
    {
      condition =
        expression "OCCURS index range check"
          (Printf.sprintf "(%s < 1 || %s > %d)" index_expr.compact
             index_expr.compact occurs_count);
      then_body =
        [ Reject { code = "OCCURS-INDEX-RANGE"; reason = Some reason; loc } ];
      else_body = [];
      loc;
    }

let dynamic_occurs_read_for_decl env declarations loc display_name
    (decl : declaration) binding index =
  let source_private =
    operand_decl_is_private env decl || operand_is_private env declarations index
  in
  let index_diags = validate_operand_static_occurs_access env declarations loc index in
  let storage_diags =
    match decl.storage with
    | Working -> []
    | _ ->
        [
          static_occurs_array_diagnostic loc display_name
            (Printf.sprintf "%s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
  in
  let value_result =
    match static_occurs_values_for_decl env declarations decl binding with
    | Some values -> `Values values
    | None ->
        `Diagnostics
          [
            static_occurs_array_diagnostic loc display_name
              "not every occurrence has a static local value";
          ]
  in
  match (index_diags @ storage_diags, value_result) with
  | [], `Values values -> (
      let index_expr = expression_of_operand declarations index in
      match
        dynamic_occurs_conditional_expression declarations decl index_expr values
          display_name
      with
      | Some source ->
          Dynamic_occurs_read
            {
              guards =
                [
                  dynamic_occurs_range_guard loc display_name index_expr
                    binding.occurs_count;
                ];
              source = Some source;
              source_private;
              diagnostics = [];
            }
      | None ->
          Dynamic_occurs_read
            {
              guards = [];
              source = None;
              source_private;
              diagnostics =
                [
                  static_occurs_array_diagnostic loc display_name
                    "the table has no materializable occurrence values";
                ];
            })
  | diags, `Values _ ->
      Dynamic_occurs_read
        { guards = []; source = None; source_private; diagnostics = diags }
  | diags, `Diagnostics value_diags ->
      Dynamic_occurs_read
        {
          guards = [];
          source = None;
          source_private;
          diagnostics = diags @ value_diags;
        }

let dynamic_occurs_read_plan env declarations loc = function
  | OpArrayAccess (id, [ index ]) -> (
      match
        ( find_decl declarations id,
          static_integer_of_operand_now env declarations index )
      with
      | Some { map_of = Some _; _ }, _ | _, Some _ -> Not_dynamic_occurs_read
      | Some { storage = (Ledger | Witness | Linkage); _ }, None ->
          Not_dynamic_occurs_read
      | Some decl, None -> (
          match find_occurs_binding_for_decl env decl with
          | Some binding ->
              dynamic_occurs_read_for_decl env declarations loc id decl binding
                index
          | None -> Not_dynamic_occurs_read)
      | None, None -> Not_dynamic_occurs_read)
  | OpQualifiedArray (field, record, [ index ]) -> (
      match
        ( decl_of_operand declarations
            (OpQualifiedArray (field, record, [ index ])),
          static_integer_of_operand_now env declarations index )
      with
      | _, Some _ -> Not_dynamic_occurs_read
      | Some { storage = (Ledger | Witness | Linkage); _ }, None ->
          Not_dynamic_occurs_read
      | Some decl, None -> (
          match find_occurs_binding_for_decl env decl with
          | Some binding ->
              dynamic_occurs_read_for_decl env declarations loc field decl binding
                index
          | None -> Not_dynamic_occurs_read)
      | None, None -> Not_dynamic_occurs_read)
  | OpArrayAccess _ | OpQualifiedArray _ | OpIdentifier _ | OpQualified _
  | OpQualifiedMulti _ | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ | OpDecimal _
    ->
      Not_dynamic_occurs_read

type guarded_expression = {
  expr : expression;
  guards : statement list;
  diagnostics : diagnostic list;
}

let guarded expr = { expr; guards = []; diagnostics = [] }

let combine_guarded expr parts =
  {
    expr;
    guards = List.concat_map (fun part -> part.guards) parts;
    diagnostics = List.concat_map (fun part -> part.diagnostics) parts;
  }

let source_needs_target_type = function
  | OpLiteral _ -> true
  | OpIdentifier id when figurative_low_values_identifier id -> true
  | _ -> false

let target_typed_source_expression declarations target_decl source source_read =
  match
    ( source_needs_target_type source,
      target_decl,
      source_read.guards,
      source_read.diagnostics )
  with
  | true, Some decl, [], [] ->
      {
        source_read with
        expr =
          expression_of_operand_with_type declarations decl.value_type.compact_type
            source;
      }
  | _ -> source_read

let rec guarded_operand_expression ?(allow_dynamic = true) env declarations loc
    op =
  match op with
  | OpFunctionCall (fname, args) ->
      let arg_exprs =
        List.map
          (guarded_operand_expression ~allow_dynamic env declarations loc)
          args
      in
      let expr =
        expression
          (Cabol_common.Ast_pp.show_operand op)
          (compact_of_function_call declarations fname args
             (List.map (fun arg -> arg.expr.compact) arg_exprs))
      in
      combine_guarded expr arg_exprs
  | OpArrayAccess (id, [ key ]) -> (
      match find_decl declarations id with
      | Some { map_of = Some map_decl; compact_name; _ } ->
          let key_read =
            guarded_map_key_expression ~allow_dynamic env declarations loc
              map_decl key
          in
          let expr = map_lookup_expression compact_name key_read.expr in
          combine_guarded expr [ key_read ]
      | _ -> (
          match fixed_byte_index_access declarations op with
          | Some (decl, width, index) ->
              let index_read =
                guarded_operand_expression ~allow_dynamic env declarations loc
                  index
              in
              {
                expr = fixed_byte_index_expression op decl index index_read.expr;
                guards =
                  index_read.guards
                  @ [
                      fixed_byte_index_range_guard loc decl width
                        index_read.expr;
                    ];
                diagnostics = index_read.diagnostics;
              }
          | None -> (
              match linkage_occurs_vector_index_access declarations op with
              | Some (decl, count, index) ->
                  let index_read =
                    guarded_operand_expression ~allow_dynamic env declarations
                      loc index
                  in
                  {
                    expr =
                      linkage_occurs_vector_index_expression op decl index
                        index_read.expr;
                    guards =
                      index_read.guards
                      @ vector_index_range_guards loc decl count index
                          index_read.expr;
                    diagnostics = index_read.diagnostics;
                  }
              | None ->
                  let dynamic_read =
                    if allow_dynamic then
                      dynamic_occurs_read_plan env declarations loc op
                    else Not_dynamic_occurs_read
                  in
                  (match dynamic_read with
                  | Dynamic_occurs_read
                      { guards; source = Some source; diagnostics = []; _ } ->
                      { expr = source; guards; diagnostics = [] }
                  | Dynamic_occurs_read { diagnostics; _ } ->
                      {
                        expr = expression_of_operand_static env declarations op;
                        guards = [];
                        diagnostics;
                      }
                  | Not_dynamic_occurs_read ->
                      {
                        expr = expression_of_operand_static env declarations op;
                        guards = [];
                        diagnostics =
                          validate_operand_static_occurs_access env declarations
                            loc op;
                      }))))
  | _ ->
      (match fixed_byte_index_access declarations op with
      | Some (decl, width, index) ->
          let index_read =
            guarded_operand_expression ~allow_dynamic env declarations loc index
          in
          {
            expr = fixed_byte_index_expression op decl index index_read.expr;
            guards =
              index_read.guards
              @ [ fixed_byte_index_range_guard loc decl width index_read.expr ];
            diagnostics = index_read.diagnostics;
          }
      | None -> (
          match linkage_occurs_vector_index_access declarations op with
          | Some (decl, count, index) ->
              let index_read =
                guarded_operand_expression ~allow_dynamic env declarations loc
                  index
              in
              {
                expr =
                  linkage_occurs_vector_index_expression op decl index
                    index_read.expr;
                guards =
                  index_read.guards
                  @ vector_index_range_guards loc decl count index
                      index_read.expr;
                diagnostics = index_read.diagnostics;
              }
          | None ->
              let dynamic_read =
                if allow_dynamic then
                  dynamic_occurs_read_plan env declarations loc op
                else Not_dynamic_occurs_read
              in
              (match dynamic_read with
              | Dynamic_occurs_read
                  { guards; source = Some source; diagnostics = []; _ } ->
                  { expr = source; guards; diagnostics = [] }
              | Dynamic_occurs_read { diagnostics; _ } ->
                  {
                    expr = expression_of_operand_static env declarations op;
                    guards = [];
                    diagnostics;
                  }
              | Not_dynamic_occurs_read ->
                  {
                    expr = expression_of_operand_static env declarations op;
                    guards = [];
                    diagnostics =
                      validate_operand_static_occurs_access env declarations loc
                        op;
                  })))

and guarded_map_key_expression ?(allow_dynamic = true) env declarations loc
    map_decl key =
  let key_read =
    guarded_operand_expression ~allow_dynamic env declarations loc key
  in
  match (key_read.guards, key_read.diagnostics) with
  | [], [] ->
      {
        key_read with
        expr =
          expression_of_operand_with_type declarations
            (compact_type_of_map_type map_decl.key_type)
            key;
      }
  | _ -> key_read

let map_value_expression declarations source_read (map_decl : map_decl) source =
  match (source_read.guards, source_read.diagnostics) with
  | [], [] ->
      expression_of_operand_with_type declarations
        (compact_type_of_map_type map_decl.value_type)
        source
  | _ -> source_read.expr

let rec guarded_arithmetic_expression env declarations arith =
  match static_integer_of_arithmetic_now env declarations arith with
  | Some n -> guarded (expression (Cabol_common.Ast_pp.show_arithmetic_expr arith.node) (string_of_int n))
  | None -> (
      match arith.node with
      | AEOperand op -> guarded_operand_expression env declarations arith.loc op
      | AEBinary (left_node, op, right_node) ->
          let result_kind =
            arithmetic_result_kind
              (kind_of_arithmetic_expr declarations left_node)
              (kind_of_arithmetic_expr declarations right_node)
          in
          let left = guarded_arithmetic_expression env declarations left_node in
          let right =
            guarded_arithmetic_expression env declarations right_node
          in
          let op_c = arithmetic_op_to_compact op in
          let compact =
            Printf.sprintf "(%s %s %s)" left.expr.compact op_c
              right.expr.compact
          in
          let checked =
            maybe_wrap_checked op_c result_kind
              (Printf.sprintf "(%s %s %s)" left.expr.compact_checked op_c
                 right.expr.compact_checked)
          in
          let expr =
            expression ~checked
              (Cabol_common.Ast_pp.show_arithmetic_expr arith.node)
              compact
          in
          combine_guarded expr [ left; right ]
      | AELengthOf id ->
          guarded
            (expression (Cabol_common.Ast_pp.show_arithmetic_expr arith.node)
               (Printf.sprintf "%s.length" (compact_name_of_identifier id))))

let rec guarded_condition_expression env declarations conditions
    (condition : condition node) =
  let condition_source = Cabol_common.Ast_pp.show_condition condition.node in
  match condition.node with
  | CondCompare (left, op, right) ->
      let left = guarded_arithmetic_expression env declarations left in
      let right = guarded_arithmetic_expression env declarations right in
      let cmp = comparison_to_compact op in
      let expr =
        expression
          ~checked:
            (Printf.sprintf "%s %s %s" left.expr.compact_checked cmp
               right.expr.compact_checked)
          condition_source
          (Printf.sprintf "%s %s %s" left.expr.compact cmp right.expr.compact)
      in
      combine_guarded expr [ left; right ]
  | CondContainsOp (list, op) ->
      let op_expr = guarded_operand_expression env declarations condition.loc op in
      let expr =
        expression condition_source
          (Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier list)
             op_expr.expr.compact)
      in
      combine_guarded expr [ op_expr ]
  | CondIn (op, arr) ->
      let op_expr = guarded_operand_expression env declarations condition.loc op in
      let expr =
        expression condition_source
          (Printf.sprintf "%s.includes(%s)" (compact_name_of_identifier arr)
             op_expr.expr.compact)
      in
      combine_guarded expr [ op_expr ]
  | CondNot c ->
      let inner = guarded_condition_expression env declarations conditions c in
      let expr =
        expression
          ~checked:(Printf.sprintf "!(%s)" inner.expr.compact_checked)
          condition_source
          (Printf.sprintf "!(%s)" inner.expr.compact)
      in
      combine_guarded expr [ inner ]
  | CondAnd (a, b) ->
      let left = guarded_condition_expression env declarations conditions a in
      let right = guarded_condition_expression env declarations conditions b in
      let expr =
        expression
          ~checked:
            (Printf.sprintf "(%s && %s)" left.expr.compact_checked
               right.expr.compact_checked)
          condition_source
          (Printf.sprintf "(%s && %s)" left.expr.compact right.expr.compact)
      in
      combine_guarded expr [ left; right ]
  | CondOr (a, b) ->
      let left = guarded_condition_expression env declarations conditions a in
      let right = guarded_condition_expression env declarations conditions b in
      let expr =
        expression
          ~checked:
            (Printf.sprintf "(%s || %s)" left.expr.compact_checked
               right.expr.compact_checked)
          condition_source
          (Printf.sprintf "(%s || %s)" left.expr.compact right.expr.compact)
      in
      combine_guarded expr [ left; right ]
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
    ->
      guarded
        (expression condition_source
           (compact_of_condition_static env declarations conditions
              condition.node))

let guarded_evaluate_value_expression env declarations conditions subject
    (value : value_or_condition node) =
  let subject_expr =
    guarded_operand_expression env declarations value.loc
      (evaluate_subject_operand subject)
  in
  match value.node with
  | ValueCond op ->
      let value_expr = guarded_operand_expression env declarations value.loc op in
      let expr =
        expression
          (Printf.sprintf "%s IS EQUAL TO %s" subject_expr.expr.source
             value_expr.expr.source)
          (Printf.sprintf "%s == %s" subject_expr.expr.compact
             value_expr.expr.compact)
      in
      combine_guarded expr [ subject_expr; value_expr ]
  | RangeCond (low, high) ->
      let low_expr = guarded_operand_expression env declarations value.loc low in
      let high_expr = guarded_operand_expression env declarations value.loc high in
      let expr =
        expression
          (Printf.sprintf "%s THRU %s" low_expr.expr.source
             high_expr.expr.source)
          (Printf.sprintf "(%s >= %s && %s <= %s)" subject_expr.expr.compact
             low_expr.expr.compact subject_expr.expr.compact
             high_expr.expr.compact)
      in
      combine_guarded expr [ subject_expr; low_expr; high_expr ]
  | Condition cond -> guarded_condition_expression env declarations conditions cond

let fresh_occurs_snapshot_name env (decl : declaration) index =
  incr env.snapshot_counter;
  Printf.sprintf "%s__occurs_%d_snapshot_%d" decl.compact_name index
    !(env.snapshot_counter)

let mutable_local_snapshot_source env declarations loc target_decl index source
    source_expr =
  match decl_of_operand declarations source with
  | Some source_decl
    when source_decl.storage = Working
         && Hashtbl.mem env.assigned_values source_decl.compact_name
         && assignable_materialized_kind
              (kind_of_compact_type target_decl.value_type.compact_type)
              (kind_of_compact_type source_decl.value_type.compact_type) ->
      let snapshot_name = fresh_occurs_snapshot_name env target_decl index in
      let snapshot_expr = expression snapshot_name snapshot_name in
      Some
        ( OpIdentifier snapshot_name,
          source_expr.guards
          @ [
              Assign
                {
                  target = snapshot_expr;
                  source = source_expr.expr;
                  disclosure = false;
                  loc;
                };
            ] )
  | _ -> None

type occurs_assignment_index =
  | StaticIndex of int
  | DynamicIndex of operand
  | InvalidIndex of string

type occurs_assignment_value =
  | AssignmentValue of operand * statement list
  | AssignmentValueSkipped
  | AssignmentValueError of string

let occurs_assignment_value env declarations loc decl snapshot_index source
    source_expr source_private =
  if source_private then
    AssignmentValueError "the source is witness-tainted or otherwise private"
  else
    match materialized_operand_for_decl env declarations decl source with
    | Some value -> AssignmentValue (value, [])
    | None -> (
        match
          mutable_local_snapshot_source env declarations loc decl snapshot_index
            source source_expr
        with
        | Some (value, stmts) -> AssignmentValue (value, stmts)
        | None ->
            AssignmentValueError
              "the assigned value is not a static/default, stable public runtime value, or snapshot-compatible local value compatible with the table element type")

let dynamic_occurs_assignment_for_decl env declarations loc display_name
    (decl : declaration) binding index source_value source_stmts =
  let value_result =
    match static_occurs_values_for_decl env declarations decl binding with
    | Some values -> `Values values
    | None ->
        `Diagnostics
          [
            static_occurs_array_diagnostic loc display_name
              "not every occurrence has a materialized value for dynamic assignment";
          ]
  in
  match value_result with
  | `Diagnostics diags -> ([], diags)
  | `Values values ->
      let index_expr = expression_of_operand declarations index in
      let guard =
        dynamic_occurs_range_guard loc display_name index_expr
          binding.occurs_count
      in
      let source_expr =
        expression_of_operand_with_type declarations decl.value_type.compact_type
          source_value
      in
      let slot_assignment (slot, old_value) =
        let old_expr =
          expression_of_operand_with_type declarations decl.value_type.compact_type
            old_value
        in
        let snapshot_name = fresh_occurs_snapshot_name env decl slot in
        let snapshot_expr = expression snapshot_name snapshot_name in
        let selected =
          expression
            (Printf.sprintf "%s(%s) dynamic assignment slot %d" display_name
               index_expr.source slot)
            (Printf.sprintf "(%s == %d ? %s : %s)" index_expr.compact slot
               source_expr.compact old_expr.compact)
        in
        install_static_array_value env decl slot (OpIdentifier snapshot_name);
        Assign
          {
            target = snapshot_expr;
            source = selected;
            disclosure = false;
            loc;
          }
      in
      (source_stmts @ [ guard ] @ List.map slot_assignment values, [])

let dynamic_occurs_arithmetic_update_for_decl env declarations loc display_name
    (decl : declaration) binding index operator source_expr =
  let value_result =
    match static_occurs_values_for_decl env declarations decl binding with
    | Some values -> `Values values
    | None ->
        `Diagnostics
          [
            static_occurs_array_diagnostic loc display_name
              "not every occurrence has a materialized value for dynamic arithmetic update";
          ]
  in
  match value_result with
  | `Diagnostics diags -> ([], diags)
  | `Values values ->
      let index_expr = expression_of_operand declarations index in
      let guard =
        dynamic_occurs_range_guard loc display_name index_expr
          binding.occurs_count
      in
      let slot_assignment (slot, old_value) =
        let old_expr =
          expression_of_operand_with_type declarations decl.value_type.compact_type
            old_value
        in
        let snapshot_name = fresh_occurs_snapshot_name env decl slot in
        let snapshot_expr = expression snapshot_name snapshot_name in
        let updated =
          Printf.sprintf "(%s %s %s)" old_expr.compact operator
            source_expr.expr.compact
        in
        let selected =
          expression
            (Printf.sprintf "%s(%s) dynamic arithmetic slot %d" display_name
               index_expr.source slot)
            (Printf.sprintf "(%s == %d ? %s : %s)" index_expr.compact slot
               updated old_expr.compact)
        in
        install_static_array_value env decl slot (OpIdentifier snapshot_name);
        Assign
          {
            target = snapshot_expr;
            source = selected;
            disclosure = false;
            loc;
          }
      in
      (source_expr.guards @ [ guard ] @ List.map slot_assignment values, [])

let lower_static_occurs_assignment_for_decl env declarations loc display_name
    (decl : declaration) binding indices source source_expr source_private
    existing_diagnostics =
      let index_result =
        match indices with
        | [ index ] -> (
            match static_integer_of_operand_now env declarations index with
            | Some n when n >= 1 && n <= binding.occurs_count -> StaticIndex n
            | Some n ->
                InvalidIndex
                  (Printf.sprintf
                     "index %d is outside the declared 1..%d range" n
                     binding.occurs_count)
            | None -> DynamicIndex index)
        | _ -> InvalidIndex "exactly one static index is required"
      in
      let storage_diags =
        match decl.storage with
        | Working -> []
        | _ ->
            [
              static_occurs_array_diagnostic loc display_name
                (Printf.sprintf "%s is %s storage, not WORKING-STORAGE"
                   decl.source_name (storage_to_string decl.storage));
            ]
      in
      let value_result =
        match index_result with
        | InvalidIndex _ -> AssignmentValueSkipped
        | StaticIndex index ->
            occurs_assignment_value env declarations loc decl index source
              source_expr source_private
        | DynamicIndex _ ->
            occurs_assignment_value env declarations loc decl 0 source
              source_expr source_private
      in
      if existing_diagnostics = [] && storage_diags = [] then
        match (index_result, value_result) with
        | StaticIndex index, AssignmentValue (value, stmts) ->
            install_static_array_value env decl index value;
            (stmts, [])
        | DynamicIndex index, AssignmentValue (value, stmts) ->
            dynamic_occurs_assignment_for_decl env declarations loc display_name
              decl binding index value stmts
        | _ ->
            let index_diags =
              match index_result with
              | StaticIndex _ | DynamicIndex _ -> []
              | InvalidIndex reason ->
                  [ static_occurs_array_diagnostic loc display_name reason ]
            in
            let value_diags =
              match value_result with
              | AssignmentValue _ | AssignmentValueSkipped -> []
              | AssignmentValueError reason ->
                  [ static_occurs_array_diagnostic loc display_name reason ]
            in
            ([], index_diags @ value_diags)
      else
        let index_diags =
          match index_result with
          | StaticIndex _ | DynamicIndex _ -> []
          | InvalidIndex reason ->
              [ static_occurs_array_diagnostic loc display_name reason ]
        in
        let value_diags =
          match value_result with
          | AssignmentValue _ | AssignmentValueSkipped -> []
          | AssignmentValueError reason ->
              [ static_occurs_array_diagnostic loc display_name reason ]
        in
        ([], existing_diagnostics @ storage_diags @ index_diags @ value_diags)

let lower_static_occurs_assignment env declarations loc table_name indices source
    source_expr source_private existing_diagnostics =
  match find_decl declarations table_name with
  | Some decl -> (
      match find_occurs_binding_for_decl env decl with
      | Some binding ->
          lower_static_occurs_assignment_for_decl env declarations loc table_name
            decl binding indices source source_expr source_private
            existing_diagnostics
      | None ->
          ( [],
            existing_diagnostics
            @ [
                static_occurs_array_diagnostic loc table_name
                  "the target is not a local OCCURS table";
              ] ))
  | _ ->
      ( [],
        existing_diagnostics
        @ [
            static_occurs_array_diagnostic loc table_name
              "the target is not a local OCCURS table";
          ] )

let lower_static_occurs_arithmetic_update_for_decl env declarations loc
    display_name (decl : declaration) binding indices operator source_operand
    source_expr source_private existing_diagnostics =
      let index_result =
        match indices with
        | [ index ] -> (
            match static_integer_of_operand_now env declarations index with
            | Some n when n >= 1 && n <= binding.occurs_count -> StaticIndex n
            | Some n ->
                InvalidIndex
                  (Printf.sprintf
                     "index %d is outside the declared 1..%d range" n
                     binding.occurs_count)
            | None -> DynamicIndex index)
        | _ -> InvalidIndex "exactly one static index is required"
      in
      let storage_diags =
        match decl.storage with
        | Working -> []
        | _ ->
            [
              static_occurs_array_diagnostic loc display_name
                (Printf.sprintf "%s is %s storage, not WORKING-STORAGE"
                   decl.source_name (storage_to_string decl.storage));
            ]
      in
      let value_result =
        if source_private then
          `Value_error "the source or target is witness-tainted or otherwise private"
        else
          match index_result with
          | InvalidIndex _ -> `Value_skipped
          | DynamicIndex _ -> `Value_dynamic
          | StaticIndex index -> (
              match
                ( (match
                     static_occurs_value_of_decl_access env declarations decl
                       (OpInteger index)
                   with
                  | Some (OpInteger n) -> Some n
                  | Some (OpLiteral lit) -> int_of_string_opt lit
                  | _ -> None),
                  static_integer_of_operand_now env declarations source_operand.node,
                  operator )
              with
              | Some target_value, Some source_value, "+" -> (
                  match fold_int_arithmetic Add target_value source_value with
                  | Some value -> `Value (OpInteger value)
                  | None -> `Value_deferred_runtime)
              (* R1-C4: static overflow defers to checked runtime
                 arithmetic, exactly like scalar ADD/COMPUTE (whose
                 [source_static_int] also goes [None] on overflow while
                 the checked runtime op is still emitted). The
                 pre-existing non-materialized policy is unchanged:
                 the runtime route below still refuses with its own
                 diagnostic when not every occurrence is materialized. *)
              | Some target_value, Some source_value, "-" -> (
                  match
                    fold_int_arithmetic Subtract target_value source_value
                  with
                  | Some value -> `Value (OpInteger value)
                  | None -> `Value_deferred_runtime)
              | None, _, _ ->
                  `Value_error
                    "the target occurrence does not have a static integer value"
              | _, None, _ ->
                  `Value_error "the source is not a static integer"
              | _ ->
                  `Value_error "only ADD and SUBTRACT static updates are supported")
      in
      if existing_diagnostics = [] && storage_diags = [] then
        match (index_result, value_result) with
        | StaticIndex index, `Value value ->
            install_static_array_value env decl index value;
            ([], [])
        | DynamicIndex index, `Value_dynamic ->
            dynamic_occurs_arithmetic_update_for_decl env declarations loc
              display_name decl binding index operator source_expr
        | StaticIndex index, `Value_deferred_runtime ->
            dynamic_occurs_arithmetic_update_for_decl env declarations loc
              display_name decl binding (OpInteger index) operator source_expr
        | _ ->
            let index_diags =
              match index_result with
              | StaticIndex _ | DynamicIndex _ -> []
              | InvalidIndex reason ->
                  [ static_occurs_array_diagnostic loc display_name reason ]
            in
            let value_diags =
              match value_result with
              | `Value _ -> []
              | `Value_skipped -> []
              | `Value_dynamic -> []
              | `Value_deferred_runtime -> []
              | `Value_error reason ->
                  [ static_occurs_array_diagnostic loc display_name reason ]
            in
            ([], index_diags @ value_diags)
      else
        let index_diags =
          match index_result with
          | StaticIndex _ | DynamicIndex _ -> []
          | InvalidIndex reason ->
              [ static_occurs_array_diagnostic loc display_name reason ]
        in
        let value_diags =
          match value_result with
          | `Value _ -> []
          | `Value_skipped -> []
          | `Value_dynamic -> []
          | `Value_deferred_runtime -> []
          | `Value_error reason ->
              [ static_occurs_array_diagnostic loc display_name reason ]
        in
        ([], existing_diagnostics @ storage_diags @ index_diags @ value_diags)

let lower_static_occurs_arithmetic_update env declarations loc table_name indices
    operator source_operand source_expr source_private existing_diagnostics =
  match find_decl declarations table_name with
  | Some decl -> (
      match find_occurs_binding_for_decl env decl with
      | Some binding ->
          lower_static_occurs_arithmetic_update_for_decl env declarations loc
            table_name decl binding indices operator source_operand source_expr
            source_private existing_diagnostics
      | None ->
          ( [],
            existing_diagnostics
            @ [
                static_occurs_array_diagnostic loc table_name
                  "the target is not a local OCCURS table";
              ] ))
  | _ ->
      ( [],
        existing_diagnostics
        @ [
            static_occurs_array_diagnostic loc table_name
              "the target is not a local OCCURS table";
          ] )

let lower_assignment env declarations loc source target disclosure =
  let target_decl = decl_of_operand declarations target in
  let allow_dynamic_source = target_allows_dynamic_source declarations target in
  let source_expr =
    guarded_operand_expression ~allow_dynamic:allow_dynamic_source env declarations
      loc source
    |> target_typed_source_expression declarations target_decl source
  in
  let source_private = operand_is_private env declarations source in
  let source_static =
    if source_private then None
    else static_literal_of_operand_now env declarations source
  in
  let source_static_int =
    if source_private then None
    else static_integer_of_operand_now env declarations source
  in
  let source_diags =
    validate_operand_intrinsics declarations loc source
    @ validate_assignment_source declarations loc target_decl source
    @ source_expr.diagnostics
  in
  let map_diags = map_assignment_diagnostics declarations loc target source in
  let disclosure_diags = disclosure_diagnostics loc target_decl disclosure in
  let diagnostics = source_diags @ map_diags @ disclosure_diags in
  match target with
  | OpArrayAccess (map_name, [ key ]) -> (
      match find_decl declarations map_name with
      | Some { map_of = Some map_decl; compact_name; _ } ->
          let key_read =
            guarded_map_key_expression env declarations loc map_decl key
          in
          if diagnostics @ key_read.diagnostics <> [] then
            ([], diagnostics @ key_read.diagnostics)
          else
            ( source_expr.guards
              @ key_read.guards
              @ [
                MapInsert
                  {
                    map_name = compact_name;
                    key = key_read.expr;
                    value =
                      map_value_expression declarations source_expr map_decl
                        source;
                    operation = Map_insert;
                    disclosure;
                    loc;
                  };
              ],
              [] )
      | Some { map_of = None; _ } ->
          lower_static_occurs_assignment env declarations loc map_name [ key ]
            source source_expr source_private diagnostics
      | _ ->
          lower_static_occurs_assignment env declarations loc map_name [ key ]
            source source_expr source_private diagnostics)
  | OpArrayAccess (array_name, indices) ->
      lower_static_occurs_assignment env declarations loc array_name indices source
        source_expr source_private diagnostics
  | OpQualifiedArray (field, record, indices) -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, indices)) with
      | Some decl -> (
          match find_occurs_binding_for_decl env decl with
          | Some binding ->
              lower_static_occurs_assignment_for_decl env declarations loc field
                decl binding indices source source_expr source_private diagnostics
          | None ->
              ( [],
                diagnostics
                @ [
                    static_occurs_array_diagnostic loc field
                      "the target is not a local OCCURS table";
                  ] ))
      | None ->
          ( [],
            diagnostics
            @ [
                static_occurs_array_diagnostic loc field
                  "the qualified target is not a local OCCURS table";
              ] ))
  | _ ->
      mark_assignment_privacy env source_private target_decl;
      if diagnostics = [] then
        install_static_assignment_now env target_decl source_static;
      if diagnostics = [] then
        install_static_integer_assignment_now env target_decl source_static_int;
      ( source_expr.guards
        @ [
            Assign
              {
                target = expression_of_operand declarations target;
                source = source_expr.expr;
                disclosure;
                loc;
              };
          ],
        diagnostics )

let lower_set_condition env declarations conditions loc condition_name bool_val =
  match find_condition conditions condition_name with
  | Some condition ->
      let source =
        if bool_val then condition_value_operand condition.condition_value
        else OpLiteral ""
      in
      lower_assignment env declarations loc source
        (operand_of_grouped_name condition.field_name condition.field_group_path)
        false
  | None ->
      lower_assignment env declarations loc (OpBool bool_val)
        (OpIdentifier condition_name) false

let lower_move_corresponding env declarations loc src_record dest_record
    disclosure =
  let src_fields = declarations_under_group declarations src_record in
  let dest_fields = declarations_under_group declarations dest_record in
  let group_diags =
    (if src_fields = [] then [ move_corresponding_group_diagnostic loc src_record ]
     else [])
    @
    if dest_fields = [] then [ move_corresponding_group_diagnostic loc dest_record ]
    else []
  in
  let dest_by_name =
    dest_fields
    |> List.map (fun (d : declaration) -> (normalized_name d.source_name, d))
  in
  let matching_pairs =
    src_fields
    |> List.filter_map (fun (src : declaration) ->
         dest_by_name
         |> List.find_opt (fun (name, _dest) ->
              String.equal name (normalized_name src.source_name))
         |> Option.map (fun (_name, dest) -> (src, dest)))
  in
  let stmts, diags =
    matching_pairs
    |> List.map (fun (src, dest) ->
         lower_assignment env declarations loc (operand_of_declaration src)
           (operand_of_declaration dest) disclosure)
    |> List.split
  in
  (List.concat stmts, group_diags @ List.concat diags)

type string_piece = {
  piece_expr : expression;
  piece_width : int;
  piece_private : bool;
  piece_literal : string option;
}

type runtime_string_piece_option = {
  runtime_piece_expr : expression;
  runtime_piece_width : int;
  runtime_piece_condition : string;
  runtime_piece_private : bool;
  runtime_piece_full_source : bool;
}

type runtime_string_pointer_context = {
  runtime_pointer_name : identifier;
  runtime_pointer_decl : declaration;
  runtime_pointer_expr : expression;
  runtime_pointer_static_start : int option;
}

type runtime_string_pointer_case = {
  runtime_case_condition : string;
  runtime_case_target_expr : expression;
  runtime_case_width : int;
  runtime_case_needs_target : bool;
}

type string_pointer_plan = {
  pointer_name : identifier;
  pointer_next : expression;
  pointer_next_static : int option;
  target_prefix : string option;
  target_suffix : string option;
  runtime_guard : statement list;
  runtime_rewrite : bool;
}

type unstring_static_plan = {
  unstring_pieces : string list;
  unstring_pointer_next : int option;
}

type runtime_unstring_pointer_context = {
  runtime_unstring_pointer_name : identifier;
  runtime_unstring_pointer_expr : expression;
  runtime_unstring_pointer_static_start : int option;
}

let find_substring_from haystack needle start =
  let hay_len = String.length haystack in
  let needle_len = String.length needle in
  if needle_len = 0 then Some 0
  else if needle_len > hay_len then None
  else
    let rec loop idx =
      if idx + needle_len > hay_len then None
      else if String.sub haystack idx needle_len = needle then Some idx
      else loop (idx + 1)
    in
    loop start

let find_substring haystack needle = find_substring_from haystack needle 0

let split_literal_string source delimiter =
  if delimiter = "" then None
  else
    let source_len = String.length source in
    let delimiter_len = String.length delimiter in
    let rec loop acc start =
      match find_substring_from source delimiter start with
      | Some idx ->
          let piece = String.sub source start (idx - start) in
          loop (piece :: acc) (idx + delimiter_len)
      | None ->
          let piece = String.sub source start (source_len - start) in
          Some (List.rev (piece :: acc))
    in
    loop [] 0

let compact_of_string_piece declarations op width lit =
  match lit with
  | Some lit ->
      literal_to_compact ~expected_type:(Printf.sprintf "Bytes<%d>" width) lit
  | None -> compact_of_operand declarations op

let string_piece_of_literal lit width =
  {
    piece_expr =
      expression
        (Cabol_common.Ast_pp.show_operand (OpLiteral lit))
        (literal_to_compact ~expected_type:(Printf.sprintf "Bytes<%d>" width) lit);
    piece_width = width;
    piece_private = false;
    piece_literal = Some lit;
  }

let string_concat_expression source pieces =
  match pieces with
  | [ piece ] -> piece.piece_expr
  | _ ->
      let compact =
        pieces
        |> List.map (fun piece -> "..." ^ piece.piece_expr.compact)
        |> String.concat ", "
      in
      expression source (Printf.sprintf "Bytes[%s]" compact)

let with_nonempty_literal_piece lit piece_width pieces =
  if piece_width <= 0 then pieces else string_piece_of_literal lit piece_width :: pieces

let collect_options options =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | None :: _ -> None
    | Some value :: rest -> loop (value :: acc) rest
  in
  loop [] options

let static_literal_of_operand = static_literal_of_operand_now

let static_string_piece env declarations source delimiter =
  match delimiter with
  | None | Some DelimitedSize -> static_literal_of_operand env declarations source
  | Some (DelimitedBy delimiter) -> (
      match
        ( static_literal_of_operand env declarations source,
          static_literal_of_operand env declarations delimiter )
      with
      | Some source_lit, Some delimiter_lit -> (
          match find_substring source_lit delimiter_lit with
          | Some idx -> Some (String.sub source_lit 0 idx)
          | None -> Some source_lit)
      | _ -> None)

let validate_unstring_pointer env declarations loc source_len pointer_name =
  match find_decl declarations pointer_name with
  | None ->
      ( None,
        [
          unstring_pointer_diagnostic loc pointer_name
            "the pointer data item is not declared";
        ] )
  | Some pointer_decl ->
      let pointer_kind =
        kind_of_compact_type pointer_decl.value_type.compact_type
      in
      let kind_diags =
        match pointer_kind with
        | KindUint -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be numeric, but %s has Compact type %s"
                   pointer_decl.source_name pointer_decl.value_type.compact_type);
            ]
      in
      let storage_diags =
        match pointer_decl.storage with
        | Working -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                   pointer_decl.source_name (storage_to_string pointer_decl.storage));
            ]
      in
      let diags = kind_diags @ storage_diags in
      if diags <> [] then (None, diags)
      else
        match static_integer_value_of_decl env pointer_decl with
        | None ->
            ( None,
              [
                unstring_pointer_diagnostic loc pointer_name
                  "the pointer must have a static integer value";
              ] )
        | Some pointer_start when pointer_start < 1 ->
            ( None,
              [
                unstring_pointer_diagnostic loc pointer_name
                  (Printf.sprintf
                     "the pointer value must be at least 1, but is %d"
                     pointer_start);
              ] )
        | Some pointer_start when pointer_start > source_len ->
            ( None,
              [
                unstring_pointer_diagnostic loc pointer_name
                  (Printf.sprintf
                     "the pointer value %d starts after the %d-byte source"
                     pointer_start source_len);
              ] )
        | Some pointer_start -> (Some pointer_start, [])

let validate_unstring_tallying declarations loc counter_name =
  match find_decl declarations counter_name with
  | None ->
      ( None,
        [
          unstring_tallying_diagnostic loc counter_name
            "the counter data item is not declared";
        ] )
  | Some counter_decl ->
      let counter_kind =
        kind_of_compact_type counter_decl.value_type.compact_type
      in
      let kind_diags =
        match counter_kind with
        | KindUint -> []
        | _ ->
            [
              unstring_tallying_diagnostic loc counter_name
                (Printf.sprintf
                   "the counter must be numeric, but %s has Compact type %s"
                   counter_decl.source_name counter_decl.value_type.compact_type);
            ]
      in
      let storage_diags =
        match counter_decl.storage with
        | Working -> []
        | _ ->
            [
              unstring_tallying_diagnostic loc counter_name
                (Printf.sprintf
                   "the counter must be a WORKING-STORAGE item, but %s is %s storage"
                   counter_decl.source_name (storage_to_string counter_decl.storage));
            ]
      in
      let diags = kind_diags @ storage_diags in
      if diags = [] then (Some counter_decl, []) else (None, diags)

let static_unstring_plan env declarations loc source delimiters unstring_pointer =
  match delimiters with
  | [ delimiter ] -> (
      match
        ( static_literal_of_operand env declarations source,
          static_literal_of_operand env declarations delimiter )
      with
      | Some source_lit, Some delimiter_lit ->
          let source_len = String.length source_lit in
          let pointer_start, pointer_diags =
            match unstring_pointer with
            | None -> (Some 1, [])
            | Some pointer_name ->
                validate_unstring_pointer env declarations loc source_len pointer_name
          in
          let pieces =
            match pointer_start with
            | None -> None
            | Some start ->
                let offset = start - 1 in
                let source_suffix =
                  String.sub source_lit offset (source_len - offset)
                in
                split_literal_string source_suffix delimiter_lit
          in
          ( Option.map
              (fun pieces ->
                {
                  unstring_pieces = pieces;
                  unstring_pointer_next =
                    Option.map (fun _ -> source_len + 1) unstring_pointer;
                })
              pieces,
            pointer_diags )
      | _ -> (None, []))
  | _ -> (None, [])

let fixed_bytes_width_of_operand declarations = function
  | OpLiteral lit -> Some (String.length lit)
  | op -> (
      match kind_of_operand declarations op with
      | KindBytes (Some width) -> Some width
      | KindBytes None | KindUint | KindField | KindBool | KindUnknown -> None)

let delimiter_match_expr source_expr delimiter_expr delimiter_width offset =
  Printf.sprintf "(slice<%d>(%s, %d) == %s)" delimiter_width
    source_expr.compact offset delimiter_expr.compact

let rec int_range from_value to_value =
  if from_value > to_value then [] else from_value :: int_range (from_value + 1) to_value

let or_compact tests =
  match tests with
  | [] -> "false"
  | [ test ] -> test
  | _ -> Printf.sprintf "(%s)" (String.concat " || " tests)

let not_compact = function
  | "true" -> "false"
  | "false" -> "true"
  | test -> Printf.sprintf "!(%s)" test

let and_compact tests =
  let tests = List.filter (fun test -> not (String.equal test "true")) tests in
  if List.exists (String.equal "false") tests then "false"
  else
    match tests with
    | [] -> "true"
    | [ test ] -> test
    | _ -> Printf.sprintf "(%s)" (String.concat " && " tests)

let runtime_slice_expression source_expr offset width =
  expression
    (Printf.sprintf "slice<%d>(%s, %d)" width source_expr.source offset)
    (Printf.sprintf "slice<%d>(%s, %d)" width source_expr.compact offset)

let runtime_unstring_size_diagnostic ?(exact = true) loc source_width
    expected_width target_count =
  let quantifier = if exact then "exactly" else "at least" in
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "UNSTRING fixed-width runtime split has %d source bytes after any pointer offset, but the %d targets and delimiters require %s %d bytes. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       source_width target_count quantifier expected_width)

let target_width_for_unstring declarations loc target =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let target_width =
    match target_decl with
    | Some decl -> bytes_width decl.value_type.compact_type
    | None -> None
  in
  let diagnostics =
    match (target_decl, target_width) with
    | Some _, Some _ -> []
    | Some decl, None ->
        [ unstring_target_type_diagnostic loc target decl.value_type.compact_type ]
    | None, _ -> [ unstring_target_undeclared_diagnostic loc target ]
  in
  let disclosure_diags = disclosure_diagnostics loc target_decl false in
  (target_decl, target_width, diagnostics @ disclosure_diags)

let runtime_unstring_pointer_range_guard loc pointer_name pointer_expr max_start =
  let condition =
    if max_start = 1 then Printf.sprintf "%s != 1" pointer_expr.compact
    else
      Printf.sprintf "(%s < 1 || %s > %d)" pointer_expr.compact
        pointer_expr.compact max_start
  in
  let reason =
    if max_start = 1 then
      Printf.sprintf
        "UNSTRING POINTER %s must be 1 for this fixed-width split"
        pointer_name
    else
      Printf.sprintf
        "UNSTRING POINTER %s must be between 1 and %d for this fixed-width split"
        pointer_name max_start
  in
  If
    {
      condition =
        expression
          (Printf.sprintf "UNSTRING POINTER %s range check" pointer_name)
          condition;
      then_body =
        [
          Reject
            {
              code = "UNSTRING-POINTER-RANGE";
              reason = Some reason;
              loc;
            };
        ];
      else_body = [];
      loc;
    }

let validate_runtime_unstring_pointer_context env declarations loc source_len
    pointer_name =
  match find_decl declarations pointer_name with
  | None ->
      ( None,
        [
          unstring_pointer_diagnostic loc pointer_name
            "the pointer data item is not declared";
        ] )
  | Some pointer_decl ->
      let pointer_kind =
        kind_of_compact_type pointer_decl.value_type.compact_type
      in
      let kind_diags =
        match pointer_kind with
        | KindUint -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be numeric, but %s has Compact type %s"
                   pointer_decl.source_name pointer_decl.value_type.compact_type);
            ]
      in
      let storage_diags =
        match pointer_decl.storage with
        | Working -> []
        | _ ->
            [
              unstring_pointer_diagnostic loc pointer_name
                (Printf.sprintf
                   "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                   pointer_decl.source_name (storage_to_string pointer_decl.storage));
            ]
      in
      let shape_diags = kind_diags @ storage_diags in
      if shape_diags <> [] then (None, shape_diags)
      else
        match static_integer_value_of_decl env pointer_decl with
        | Some pointer_start when pointer_start < 1 ->
            ( None,
              [
                unstring_pointer_diagnostic loc pointer_name
                  (Printf.sprintf
                     "the pointer value must be at least 1, but is %d"
                     pointer_start);
              ] )
        | Some pointer_start when pointer_start > source_len ->
            ( None,
              [
                unstring_pointer_diagnostic loc pointer_name
                  (Printf.sprintf
                     "the pointer value %d starts after the %d-byte source"
                     pointer_start source_len);
              ] )
        | Some pointer_start ->
            ( Some
                {
                  runtime_unstring_pointer_name = pointer_name;
                  runtime_unstring_pointer_expr =
                    expression_of_operand declarations
                      (OpIdentifier pointer_name);
                  runtime_unstring_pointer_static_start =
                    Some pointer_start;
                },
              [] )
        | None ->
            ( Some
                {
                  runtime_unstring_pointer_name = pointer_name;
                  runtime_unstring_pointer_expr =
                    expression_of_operand declarations
                      (OpIdentifier pointer_name);
                  runtime_unstring_pointer_static_start = None;
                },
              [] )

let runtime_unstring_required_delimiters source_expr delimiter_expr delimiter_width
    source_offset target_widths =
  let rec loop acc current_offset = function
    | [] | [ _ ] -> List.rev acc
    | width :: rest ->
        let delimiter_offset = current_offset + width in
        let match_expr =
          delimiter_match_expr source_expr delimiter_expr delimiter_width
            delimiter_offset
        in
        loop
          ((delimiter_offset, match_expr) :: acc)
          (delimiter_offset + delimiter_width)
          rest
  in
  loop [] source_offset target_widths

let runtime_unstring_forbidden_delimiter_tests source_expr delimiter_expr
    delimiter_width source_width source_offset target_widths =
  let match_at offset =
    delimiter_match_expr source_expr delimiter_expr delimiter_width offset
  in
  let valid_last_start = source_width - delimiter_width in
  let rec loop acc current_offset = function
    | [] -> List.rev acc
    | [ width ] ->
        let piece_end = current_offset + width in
        let last_start = min valid_last_start (piece_end - 1) in
        let tests =
          int_range current_offset last_start |> List.map match_at
        in
        List.rev_append tests acc |> List.rev
    | width :: rest ->
        let delimiter_offset = current_offset + width in
        let last_start = min valid_last_start (delimiter_offset - 1) in
        let tests =
          int_range current_offset last_start |> List.map match_at
        in
        loop (List.rev_append tests acc)
          (delimiter_offset + delimiter_width)
          rest
  in
  loop [] source_offset target_widths

let runtime_unstring_guard loc source_expr delimiter_expr delimiter delimiter_width
    source_width source_offset target_widths =
  let required =
    runtime_unstring_required_delimiters source_expr delimiter_expr
      delimiter_width source_offset target_widths
  in
  let missing_required =
    required
    |> List.map (fun (_offset, expr) -> Printf.sprintf "!(%s)" expr)
  in
  let forbidden =
    runtime_unstring_forbidden_delimiter_tests source_expr delimiter_expr
      delimiter_width source_width source_offset target_widths
  in
  let invalid = missing_required @ forbidden |> or_compact in
  if String.equal invalid "false" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf "UNSTRING delimiter %s check"
                 (Cabol_common.Ast_pp.show_operand delimiter))
              invalid;
          then_body =
            [
              Reject
                {
                  code = "UNSTRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "UNSTRING delimiter %s must split the source into the declared fixed-width targets"
                         (Cabol_common.Ast_pp.show_operand delimiter));
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let runtime_unstring_invalid_delimiter_condition source_expr delimiter_expr
    delimiter_width source_width source_offset target_widths =
  let required =
    runtime_unstring_required_delimiters source_expr delimiter_expr
      delimiter_width source_offset target_widths
  in
  let missing_required =
    required
    |> List.map (fun (_offset, expr) -> Printf.sprintf "!(%s)" expr)
  in
  let forbidden =
    runtime_unstring_forbidden_delimiter_tests source_expr delimiter_expr
      delimiter_width source_width source_offset target_widths
  in
  missing_required @ forbidden |> or_compact

let runtime_unstring_pointer_delimiter_guard loc source_expr delimiter_expr
    delimiter delimiter_width source_width target_widths pointer starts =
  let selected_invalid =
    starts
    |> List.filter_map (fun start ->
         let source_offset = start - 1 in
         let invalid =
           runtime_unstring_invalid_delimiter_condition source_expr
             delimiter_expr delimiter_width source_width source_offset
             target_widths
         in
         if String.equal invalid "false" then None
         else
           Some
             (Printf.sprintf "(%s == %d && %s)"
                pointer.runtime_unstring_pointer_expr.compact start invalid))
    |> or_compact
  in
  if String.equal selected_invalid "false" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf "UNSTRING delimiter %s pointer check"
                 (Cabol_common.Ast_pp.show_operand delimiter))
              selected_invalid;
          then_body =
            [
              Reject
                {
                  code = "UNSTRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "UNSTRING delimiter %s must split the source into the declared fixed-width targets at POINTER %s"
                         (Cabol_common.Ast_pp.show_operand delimiter)
                         pointer.runtime_unstring_pointer_name);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let runtime_unstring_target_exprs source_expr source_offset delimiter_width
    target_widths =
  let rec loop acc current_offset = function
    | [] -> List.rev acc
    | width :: rest ->
        let expr = runtime_slice_expression source_expr current_offset width in
        let next_offset = current_offset + width + delimiter_width in
        loop (expr :: acc) next_offset rest
  in
  loop [] source_offset target_widths

let runtime_unstring_pointer_target_exprs source_expr pointer starts
    delimiter_width target_widths =
  let offsets_for_start start =
    let rec loop acc current_offset = function
      | [] -> List.rev acc
      | width :: rest ->
          loop (current_offset :: acc)
            (current_offset + width + delimiter_width)
            rest
    in
    loop [] (start - 1) target_widths
  in
  let exprs_for_start start =
    List.map2
      (fun offset width -> runtime_slice_expression source_expr offset width)
      (offsets_for_start start) target_widths
  in
  let target_count = List.length target_widths in
  let select_for_target target_index =
    let cases =
      starts
      |> List.map (fun start ->
           ( Printf.sprintf "%s == %d"
               pointer.runtime_unstring_pointer_expr.compact start,
             List.nth (exprs_for_start start) target_index ))
    in
    let rec choose = function
      | [] -> expression "UNSTRING POINTER empty target" "Bytes[]"
      | [ (_condition, expr) ] -> expr
      | (condition, expr) :: rest ->
          let fallback = choose rest in
          expression
            (Printf.sprintf "UNSTRING POINTER target %d" (target_index + 1))
            (Printf.sprintf "(%s ? %s : %s)" condition expr.compact
               fallback.compact)
    in
    choose cases
  in
  int_range 0 (target_count - 1) |> List.map select_for_target

let lower_runtime_unstring_statement env declarations loc
    { source; delimiters; targets; unstring_pointer; tallying } =
  match delimiters with
  | [ delimiter ] ->
    if
      static_unstring_plan env declarations loc source delimiters
        unstring_pointer
      |> fst |> Option.is_some
    then None
    else (
      let source_width = fixed_bytes_width_of_operand declarations source in
      let delimiter_width = fixed_bytes_width_of_operand declarations delimiter in
      let intrinsic_diags =
        validate_operand_intrinsics declarations loc source
        @ validate_operand_maps declarations loc source
        @ validate_operand_static_occurs_access env declarations loc source
        @ validate_operand_intrinsics declarations loc delimiter
        @ validate_operand_maps declarations loc delimiter
        @ validate_operand_static_occurs_access env declarations loc delimiter
      in
      let width_diags =
        (match source_width with
        | Some _ -> []
        | None -> [ unstring_static_diagnostic loc ])
        @
        match delimiter_width with
        | Some width when width > 0 -> []
        | Some _ | None -> [ unstring_static_diagnostic loc ]
      in
      match (source_width, delimiter_width) with
      | Some source_width, Some delimiter_width ->
        if delimiter_width <= 0 then
          Some ([], intrinsic_diags @ width_diags)
        else
          let target_results =
            targets
            |> List.map (fun target ->
                 let decl, width, diags =
                   target_width_for_unstring declarations loc target
                 in
                 (target, decl, width, diags))
          in
          let target_diags =
            target_results
            |> List.concat_map (fun (_target, _decl, _width, diags) -> diags)
          in
          let target_widths =
            target_results
            |> List.map (fun (_target, _decl, width, _diags) -> width)
            |> collect_options
          in
          let expected_width =
            target_widths
            |> Option.map (fun widths ->
                 List.fold_left ( + ) 0 widths
                 + (List.length widths - 1) * delimiter_width)
          in
          let max_start =
            expected_width
            |> Option.map (fun expected -> source_width - expected + 1)
          in
          let pointer_context, pointer_diags =
            match unstring_pointer with
            | None -> (None, [])
            | Some pointer_name ->
                validate_runtime_unstring_pointer_context env declarations loc
                  source_width pointer_name
          in
          let pointer_starts =
            match (pointer_context, max_start) with
            | None, Some max_start when max_start >= 1 -> Some [ 1 ]
            | Some pointer, Some max_start -> (
                match pointer.runtime_unstring_pointer_static_start with
                | Some start when start <= max_start -> Some [ start ]
                | Some _ -> None
                | None when max_start >= 1 -> Some (int_range 1 max_start)
                | None -> None)
            | _ -> None
          in
          let pointer_guard =
            match (pointer_context, max_start) with
            | Some pointer, Some max_start
              when pointer.runtime_unstring_pointer_static_start = None
                   && max_start >= 1 ->
                [
                  runtime_unstring_pointer_range_guard loc
                    pointer.runtime_unstring_pointer_name
                    pointer.runtime_unstring_pointer_expr max_start;
                ]
            | _ -> []
          in
          let size_diags =
            match (pointer_context, expected_width, target_widths, max_start) with
            | None, Some expected_width, Some widths, _ ->
                if source_width >= expected_width then []
                else
                  [
                    runtime_unstring_size_diagnostic ~exact:false loc
                      source_width expected_width (List.length widths);
                  ]
            | Some pointer, Some expected_width, Some widths, Some max_start -> (
                match pointer.runtime_unstring_pointer_static_start with
                | Some start ->
                    let source_suffix_width = source_width - (start - 1) in
                    if source_suffix_width >= expected_width then []
                    else
                      [
                        runtime_unstring_size_diagnostic ~exact:false loc
                          source_suffix_width expected_width
                          (List.length widths);
                      ]
                | None ->
                    if max_start >= 1 then []
                    else
                      [
                        runtime_unstring_size_diagnostic ~exact:false loc
                          source_width expected_width (List.length widths);
                      ])
            | _ -> []
          in
          let tallying_decl, tallying_diags =
            match tallying with
            | Some counter -> validate_unstring_tallying declarations loc counter
            | None -> (None, [])
          in
          let diagnostics =
            intrinsic_diags @ width_diags @ pointer_diags @ target_diags
            @ size_diags @ tallying_diags
          in
          if diagnostics <> [] then Some ([], diagnostics)
          else (
            match (pointer_starts, target_widths) with
            | Some starts, Some widths ->
                let selected_start =
                  match starts with [ start ] -> Some start | _ -> None
                in
                let source_offset = Option.map (fun start -> start - 1) selected_start in
                let source_expr =
                  expression_of_operand_with_type declarations
                    (Printf.sprintf "Bytes<%d>" source_width)
                    source
                in
                let delimiter_expr =
                  expression_of_operand_with_type declarations
                    (Printf.sprintf "Bytes<%d>" delimiter_width)
                    delimiter
                in
                let target_exprs =
                  match (pointer_context, source_offset) with
                  | Some pointer, None ->
                      runtime_unstring_pointer_target_exprs source_expr pointer
                        starts delimiter_width widths
                  | _, Some source_offset ->
                      runtime_unstring_target_exprs source_expr source_offset
                        delimiter_width widths
                  | None, None -> []
                in
                let pointer_private =
                  match pointer_context with
                  | Some pointer
                    when pointer.runtime_unstring_pointer_static_start = None ->
                      operand_is_private env declarations
                        (OpIdentifier pointer.runtime_unstring_pointer_name)
                  | _ -> false
                in
                let source_private =
                  operand_is_private env declarations source
                  || operand_is_private env declarations delimiter
                  || pointer_private
                in
                let target_stmts =
                  List.combine target_results target_exprs
                  |> List.map
                       (fun ((target, target_decl, _width, _diags), expr) ->
                      mark_assignment_privacy env source_private target_decl;
                      Assign
                        {
                          target =
                            expression_of_operand declarations
                              (OpIdentifier target);
                          source = expr;
                          disclosure = false;
                          loc;
                        })
                in
                let pointer_stmts, pointer_diags =
                  match unstring_pointer with
                  | Some pointer_name ->
                      lower_assignment env declarations loc
                        (OpInteger (source_width + 1))
                        (OpIdentifier pointer_name) false
                  | None -> ([], [])
                in
                let tallying_stmts =
                  match tallying with
                  | Some counter ->
                      mark_assignment_privacy env source_private tallying_decl;
                      install_static_integer_assignment_now env tallying_decl
                        (Some (List.length widths));
                      [
                        Assign
                          {
                            target =
                              expression_of_operand declarations
                                (OpIdentifier counter);
                            source =
                              expression_of_operand declarations
                                (OpInteger (List.length widths));
                            disclosure = false;
                            loc;
                          };
                      ]
                  | None -> []
                in
                let delimiter_guard =
                  match (pointer_context, source_offset) with
                  | Some pointer, None ->
                      runtime_unstring_pointer_delimiter_guard loc source_expr
                        delimiter_expr delimiter delimiter_width source_width widths
                        pointer starts
                  | _, Some source_offset ->
                      runtime_unstring_guard loc source_expr delimiter_expr
                        delimiter delimiter_width source_width source_offset widths
                  | None, None -> []
                in
                let assign_diags = pointer_diags in
                if assign_diags <> [] then Some ([], assign_diags)
                else
                  Some
                    ( pointer_guard @ delimiter_guard @ target_stmts
                      @ pointer_stmts @ tallying_stmts,
                      [] )
            | _ -> Some ([], []))
      | None, _ | _, None ->
          Some ([], intrinsic_diags @ width_diags))
  | _ -> None

let static_exact_bytes_of_identifier env declarations loc name =
  match find_decl declarations name with
  | None ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s is not declared as a fixed-width byte field" name);
        ] )
  | Some decl -> (
      match bytes_width decl.value_type.compact_type with
      | None ->
          ( None,
            [
              inspect_static_diagnostic loc
                (Printf.sprintf "%s has Compact type %s, not Bytes<N>"
                   decl.source_name decl.value_type.compact_type);
            ] )
      | Some width -> (
          match Hashtbl.find_opt env.static_values decl.compact_name with
          | Some lit when String.length lit = width -> (Some (decl, lit), [])
          | Some lit ->
              ( None,
                [
                  inspect_static_diagnostic loc
                    (Printf.sprintf
                       "%s has %d static bytes, but its declared width is %d"
                       decl.source_name (String.length lit) width);
                ] )
          | None ->
              ( None,
                [
                  inspect_static_diagnostic loc
                    (Printf.sprintf "%s does not have a static byte value"
                       decl.source_name);
                ] )))

let static_nonempty_bytes_of_operand env declarations loc op role =
  match static_literal_of_operand env declarations op with
  | Some lit when lit <> "" -> (Some lit, [])
  | Some _ ->
      ( None,
        [
          inspect_static_diagnostic loc
            (role ^ " must not be an empty byte string");
        ] )
  | None ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s %s is not statically known bytes" role
               (Cabol_common.Ast_pp.show_operand op));
        ] )

let count_non_overlapping haystack needle =
  let hay_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop idx count =
    if idx + needle_len > hay_len then count
    else if String.sub haystack idx needle_len = needle then
      loop (idx + needle_len) (count + 1)
    else loop (idx + 1) count
  in
  if needle_len = 0 then 0 else loop 0 0

let fixed_bytes_decl_of_identifier declarations loc name role =
  match find_decl declarations name with
  | None ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s %s is not declared as a fixed-width byte field"
               role name);
        ] )
  | Some decl -> (
      match bytes_width decl.value_type.compact_type with
      | Some width -> (Some (decl, width), [])
      | None ->
          ( None,
            [
              inspect_static_diagnostic loc
                (Printf.sprintf "%s %s has Compact type %s, not Bytes<N>"
                   role decl.source_name decl.value_type.compact_type);
            ] ))

let fixed_nonempty_bytes_of_operand declarations loc op role =
  let width =
    match kind_of_operand declarations op with
    | KindBytes (Some width) -> Some width
    | _ -> None
  in
  match width with
  | Some width when width > 0 ->
      ( Some
          ( width,
            expression_of_operand_with_type declarations
              (Printf.sprintf "Bytes<%d>" width)
              op ),
        [] )
  | Some _ ->
      ( None,
        [
          inspect_static_diagnostic loc
            (role ^ " must not be an empty byte string");
        ] )
  | None ->
      ( None,
        [
          inspect_static_diagnostic loc
            (Printf.sprintf "%s %s is not fixed-width bytes" role
               (Cabol_common.Ast_pp.show_operand op));
        ] )

(* DEF-E-01: the runtime INSPECT lowering used to inline the recursive
   partial result into BOTH ternary branches, so the emitted Compact text
   doubled per byte position (~2^width) and a runtime INSPECT over a wide
   target hung the compiler. Wider scans bind each position's partial
   result to a fresh temporary and later positions reference the
   temporaries, so the emitted source grows linearly with the target
   width. *)
let runtime_inspect_count_statements env loc target_expr target_width
    needle_expr needle_width =
  let source_desc idx =
    Printf.sprintf "INSPECT count of %s in %s at %d" needle_expr.source
      target_expr.source idx
  in
  let last_start = target_width - needle_width in
  if last_start < 0 then ([], expression (source_desc 0) "0")
  else if last_start + 1 <= max_inline_inspect_positions then
    let rec count_from idx =
      if idx + needle_width > target_width then "0"
      else
        let test =
          Printf.sprintf "(slice<%d>(%s, %d) == %s)" needle_width
            target_expr.compact idx needle_expr.compact
        in
        let on_hit =
          match count_from (idx + needle_width) with
          | "0" -> "1"
          | rest -> Printf.sprintf "(1 + %s)" rest
        in
        let on_miss = count_from (idx + 1) in
        Printf.sprintf "(%s ? %s : %s)" test on_hit on_miss
    in
    ([], expression (source_desc 0) (count_from 0))
  else
    (* MZK-O S3: memoize so every reference to position idx resolves to
       the one binding target (previously each call minted a fresh name,
       leaving dangling references); register the exact type. *)
    let temp_names = Hashtbl.create 16 in
    let temp_name idx =
      match Hashtbl.find_opt temp_names idx with
      | Some name -> name
      | None ->
          let name =
            fresh_loop_temp_typed env loc
              (Printf.sprintf "inspect_count_%d" idx)
              "Uint<64>"
          in
          Hashtbl.add temp_names idx name;
          name
    in
    let ref_at idx =
      if idx + needle_width > target_width then "0" else temp_name idx
    in
    let test_at idx =
      Printf.sprintf "(slice<%d>(%s, %d) == %s)" needle_width
        target_expr.compact idx needle_expr.compact
    in
    let binding idx =
      let on_hit =
        match ref_at (idx + needle_width) with
        | "0" -> "1"
        | rest -> Printf.sprintf "(1 + %s)" rest
      in
      let on_miss = ref_at (idx + 1) in
      Assign
        {
          target = expression (source_desc idx) (temp_name idx);
          source =
            expression (source_desc idx)
              (Printf.sprintf "(%s ? %s : %s)" (test_at idx) on_hit on_miss);
          disclosure = false;
          loc;
        }
    in
    let rec loop idx acc =
      (* Push onto the accumulator while ascending so the statements come
         out highest-position-first: position i references position i+1. *)
      if idx > last_start then acc
      else loop (idx + 1) (binding idx :: acc)
    in
    let prelude = loop 0 [] in
    (prelude, expression (source_desc 0) (ref_at 0))

let runtime_byte_piece expr width =
  {
    piece_expr = expr;
    piece_width = width;
    piece_private = false;
    piece_literal = None;
  }

let runtime_concat_expression source pieces =
  string_concat_expression source
    (List.map (fun (expr, width) -> runtime_byte_piece expr width) pieces)

let runtime_string_pointer_expression pointer_expr target_expr target_width
    replacement_pieces actual_width =
  let max_start = target_width - actual_width + 1 in
  let replacement =
    string_concat_expression
      (Printf.sprintf "STRING POINTER replacement for %s" target_expr.source)
      replacement_pieces
  in
  let slice_piece offset width =
    if width <= 0 then None
    else Some (runtime_slice_expression target_expr offset width, width)
  in
  let concat_for_start start =
    let offset = start - 1 in
    runtime_concat_expression
      (Printf.sprintf "STRING POINTER %s at %d" target_expr.source start)
      (List.filter_map
         (fun x -> x)
         [
           slice_piece 0 offset;
           Some (replacement, actual_width);
           slice_piece (offset + actual_width)
             (target_width - offset - actual_width);
         ])
  in
  let rec choose start =
    if start >= max_start then concat_for_start max_start
    else
      let on_hit = concat_for_start start in
      let on_miss = choose (start + 1) in
      expression
        (Printf.sprintf "STRING POINTER %s dynamic write"
           target_expr.source)
        (Printf.sprintf "(%s == %d ? %s : %s)" pointer_expr.compact start
           on_hit.compact on_miss.compact)
  in
  if max_start <= 1 then replacement else choose 1

(* DEF-E-01: REPLACING ALL/FIRST used to inline the recursive partial
   replacement into BOTH ternary branches, doubling the emitted source per
   byte position. REPLACING ALL/FIRST now bind one temporary per scan
   position (linear output); REPLACING LEADING was already linear (its miss
   branch is a closed-form suffix) and keeps the direct expression. *)
let runtime_inspect_replacement_statements env loc replacing target_expr
    target_width search_expr search_width replacement_expr replacement_width =
  let slice_piece offset width =
    if width <= 0 then None
    else Some (runtime_slice_expression target_expr offset width, width)
  in
  let replacement_piece = (replacement_expr, replacement_width) in
  let concat_opt source pieces =
    let pieces = pieces |> List.filter_map (fun x -> x) in
    runtime_concat_expression source pieces
  in
  let test_at idx =
    Printf.sprintf "(slice<%d>(%s, %d) == %s)" search_width
      target_expr.compact idx search_expr.compact
  in
  let original_from idx = slice_piece idx (target_width - idx) in
  let mode_word = function `All -> "ALL" | `First -> "FIRST" in
  let source_desc mode idx =
    Printf.sprintf "INSPECT REPLACING %s from %d in %s" (mode_word mode) idx
      target_expr.source
  in
  (* MZK-O S3: memoize so every reference to position idx resolves to
     the one binding target (previously each call minted a fresh name,
     leaving dangling references); register the exact type. Widths are
     exact: callers reject search/replacement width mismatches. *)
  let temp_names = Hashtbl.create 16 in
  let temp_name idx =
    match Hashtbl.find_opt temp_names idx with
    | Some name -> name
    | None ->
        let name =
          fresh_loop_temp_typed env loc
            (Printf.sprintf "inspect_repl_%d" idx)
            (Printf.sprintf "Bytes<%d>" (target_width - idx))
        in
        Hashtbl.add temp_names idx name;
        name
  in
  let temp_ref idx =
    ( expression (source_desc `All idx) (temp_name idx),
      target_width - idx )
  in
  (* Reference to the partial replacement from position idx: a closed-form
     original suffix once no further match can start, otherwise the temp. *)
  let ref_at idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else Some (temp_ref idx)
  in
  let ternary source test then_expr else_expr =
    expression source
      (Printf.sprintf "(%s ? %s : %s)" test then_expr.compact
         else_expr.compact)
  in
  let binding mode idx =
    let source = source_desc mode idx in
    let on_hit =
      match mode with
      | `All ->
          concat_opt source
            [ Some replacement_piece; ref_at (idx + search_width) ]
      | `First ->
          concat_opt source
            [ Some replacement_piece; original_from (idx + search_width) ]
    in
    let on_miss =
      concat_opt source [ slice_piece idx 1; ref_at (idx + 1) ]
    in
    Assign
      {
        target = expression source (temp_name idx);
        source = ternary source (test_at idx) on_hit on_miss;
        disclosure = false;
        loc;
      }
  in
  let rec bind_positions mode idx acc =
    if idx > target_width - search_width then acc
    else bind_positions mode (idx + 1) (binding mode idx :: acc)
  in
  (* Pushing while ascending yields [pos 0 pushed first], i.e. the
     statements come out highest-position-first: position i's statement
     references the temporaries of positions i+1 and i+search_width. *)
  let last_start = target_width - search_width in
  let rec replace_leading_runtime idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING LEADING from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; replace_leading_runtime (idx + search_width) ]
      in
      let on_miss =
        match original_from idx with
        | Some (expr, _width) -> expr
        | None ->
            expression
              (Printf.sprintf "empty suffix of %s" target_expr.source)
              "Bytes[]"
      in
      Some
        ( ternary source (test_at idx) on_hit on_miss,
          target_width - idx )
  in
  (* Small scans keep the original inline expression: it stays small and
     keeps the direct-zkir emitter-ready shape. *)
  let rec inline_replace_all idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING ALL from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; inline_replace_all (idx + search_width) ]
      in
      let on_miss =
        concat_opt source [ slice_piece idx 1; inline_replace_all (idx + 1) ]
      in
      Some
        ( ternary source (test_at idx) on_hit on_miss,
          target_width - idx )
  in
  let rec inline_replace_first idx =
    if idx >= target_width then None
    else if idx + search_width > target_width then original_from idx
    else
      let source =
        Printf.sprintf "INSPECT REPLACING FIRST from %d in %s" idx
          target_expr.source
      in
      let on_hit =
        concat_opt source
          [ Some replacement_piece; original_from (idx + search_width) ]
      in
      let on_miss =
        concat_opt source [ slice_piece idx 1; inline_replace_first (idx + 1) ]
      in
      Some
        ( ternary source (test_at idx) on_hit on_miss,
          target_width - idx )
  in
  let inline_empty_result =
    expression
      (Printf.sprintf "empty replacement result for %s" target_expr.source)
      "Bytes[]"
  in
  match replacing with
  | ReplacingAll when last_start + 1 <= max_inline_inspect_positions ->
      let final =
        match inline_replace_all 0 with
        | Some (expr, _width) -> expr
        | None -> inline_empty_result
      in
      ([], final)
  | ReplacingFirst when last_start + 1 <= max_inline_inspect_positions ->
      let final =
        match inline_replace_first 0 with
        | Some (expr, _width) -> expr
        | None -> inline_empty_result
      in
      ([], final)
  | ReplacingAll ->
      let prelude =
        if last_start < 0 then [] else bind_positions `All 0 []
      in
      let final =
        match ref_at 0 with
        | Some (expr, _width) -> expr
        | None ->
            expression
              (Printf.sprintf "empty replacement result for %s" target_expr.source)
              "Bytes[]"
      in
      (prelude, final)
  | ReplacingFirst ->
      let prelude =
        if last_start < 0 then [] else bind_positions `First 0 []
      in
      let final =
        match ref_at 0 with
        | Some (expr, _width) -> expr
        | None ->
            expression
              (Printf.sprintf "empty replacement result for %s" target_expr.source)
              "Bytes[]"
      in
      (prelude, final)
  | ReplacingLeading ->
      let result = replace_leading_runtime 0 in
      let final =
        match result with
        | Some (expr, _width) -> expr
        | None ->
            expression
              (Printf.sprintf "empty replacement result for %s" target_expr.source)
              "Bytes[]"
      in
      ([], final)

let lower_tallying_assignment env declarations loc tallying source_expr
    source_private source_static_int =
  let target_operand = OpIdentifier tallying in
  let target_decl = decl_of_operand declarations target_operand in
  let diagnostics =
    validate_assignment_kind loc target_decl KindUint
    @ disclosure_diagnostics loc target_decl false
  in
  mark_assignment_privacy env source_private target_decl;
  if diagnostics = [] then
    install_static_integer_assignment_now env target_decl source_static_int;
  ( [
      Assign
        {
          target = expression_of_operand declarations target_operand;
          source = source_expr;
          disclosure = false;
          loc;
        };
    ],
    diagnostics )

let inspect_occurs_kind_compatible target_kind needle_kind =
  match (target_kind, needle_kind) with
  | KindUint, KindUint -> true
  | KindBool, KindBool -> true
  | KindField, KindField -> true
  | KindBytes (Some target_width), KindBytes (Some needle_width) ->
      target_width = needle_width
  | _ -> false

let static_bool_of_operand_now env declarations = function
  | OpBool b -> Some b
  | OpArrayAccess _ | OpQualifiedArray _ as op -> (
      match materialized_occurs_value_of_operand env declarations op with
      | Some (OpBool b) -> Some b
      | _ -> None)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ as op -> (
      match decl_of_operand declarations op with
      | Some decl -> (match decl.value with Some (OpBool b) -> Some b | _ -> None)
      | None -> None)
  | OpLiteral _ | OpInteger _ | OpFunctionCall _ | OpDecimal _ -> None

let static_inspect_occurs_equal env declarations kind left right =
  match kind with
  | KindUint -> (
      match
        ( static_integer_of_operand_now env declarations left,
          static_integer_of_operand_now env declarations right )
      with
      | Some l, Some r -> Some (l = r)
      | _ -> None)
  | KindBytes _ -> (
      match
        ( static_literal_of_operand_now env declarations left,
          static_literal_of_operand_now env declarations right )
      with
      | Some l, Some r -> Some (String.equal l r)
      | _ -> None)
  | KindBool -> (
      match
        ( static_bool_of_operand_now env declarations left,
          static_bool_of_operand_now env declarations right )
      with
      | Some l, Some r -> Some (l = r)
      | _ -> None)
  | KindField | KindUnknown -> None

let static_inspect_occurs_count env declarations kind values needle =
  let equalities =
    values
    |> List.map (fun (_index, value) ->
         static_inspect_occurs_equal env declarations kind value needle)
  in
  if List.for_all Option.is_some equalities then
    Some
      (List.fold_left
         (fun count equality ->
           if Option.value equality ~default:false then count + 1 else count)
         0 equalities)
  else None

let runtime_inspect_occurs_count_expression declarations decl target values
    needle_expr =
  let value_expr value =
    expression_of_operand_with_type declarations decl.value_type.compact_type
      value
  in
  let rec count_from = function
    | [] -> "0"
    | (_index, value) :: rest ->
        let rest_count = count_from rest in
        let current = value_expr value in
        let on_hit =
          match rest_count with
          | "0" -> "1"
          | rest -> Printf.sprintf "(1 + %s)" rest
        in
        Printf.sprintf "((%s == %s) ? %s : %s)" current.compact
          needle_expr.compact on_hit rest_count
  in
  expression
    (Printf.sprintf "INSPECT count of %s in %s" needle_expr.source target)
    (count_from values)

let lower_inspect_occurs_tallying env declarations loc target tallying for_what
    decl binding =
  let needle_operand, unsupported_diags =
    match for_what with
    | InspectIdentifier id | InspectAll id -> (Some (OpIdentifier id), [])
    | InspectAnyAsset id ->
        (None, [ cardano_asset_inspect_diagnostic loc id ])
  in
  let values_result =
    match static_occurs_values_for_decl env declarations decl binding with
    | Some values -> `Values values
    | None ->
        `Diagnostics
          [
            inspect_static_diagnostic loc
              (Printf.sprintf
                 "INSPECT target %s is an OCCURS table, but not every occurrence has a materialized value"
                 target);
          ]
  in
  let storage_diags =
    match decl.storage with
    | Working -> []
    | _ ->
        [
          inspect_static_diagnostic loc
            (Printf.sprintf
               "INSPECT target %s is %s storage, not WORKING-STORAGE"
               decl.source_name (storage_to_string decl.storage));
        ]
  in
  let target_kind = kind_of_compact_type decl.value_type.compact_type in
  let needle_diags, needle_expr, source_private =
    match needle_operand with
    | Some op ->
        let needle_kind = kind_of_operand declarations op in
        let type_diags =
          if inspect_occurs_kind_compatible target_kind needle_kind then []
          else
            [
              inspect_static_diagnostic loc
                (Printf.sprintf
                   "INSPECT target %s has element type %s, but needle %s has type %s"
                   target (string_of_kind target_kind)
                   (Cabol_common.Ast_pp.show_operand op)
                   (string_of_kind needle_kind));
            ]
        in
        ( validate_operand_intrinsics declarations loc op
          @ validate_operand_maps declarations loc op
          @ type_diags,
          Some
            (expression_of_operand_with_type declarations
               decl.value_type.compact_type op),
          operand_is_private env declarations op )
    | None -> ([], None, false)
  in
  let diagnostics = unsupported_diags @ storage_diags @ needle_diags in
  match (values_result, needle_operand, needle_expr, diagnostics) with
  | `Values values, Some needle, Some needle_expr, [] ->
      let values_private =
        values
        |> List.exists (fun (_index, value) ->
             operand_is_private env declarations value)
      in
      let source_private = source_private || values_private in
      let static_count =
        if source_private then None
        else static_inspect_occurs_count env declarations target_kind values needle
      in
      let count_expr =
        match static_count with
        | Some count -> expression_of_operand declarations (OpInteger count)
        | None ->
            runtime_inspect_occurs_count_expression declarations decl target
              values needle_expr
      in
      lower_tallying_assignment env declarations loc tallying count_expr
        source_private static_count
  | `Diagnostics value_diags, _, _, _ -> ([], diagnostics @ value_diags)
  | _ -> ([], diagnostics)

let replace_non_overlapping ?(first_only = false) haystack search replacement =
  let hay_len = String.length haystack in
  let search_len = String.length search in
  let buf = Buffer.create hay_len in
  let rec loop idx replaced =
    if idx >= hay_len then ()
    else if
      (not (first_only && replaced))
      && idx + search_len <= hay_len
      && String.sub haystack idx search_len = search
    then (
      Buffer.add_string buf replacement;
      loop (idx + search_len) true)
    else (
      Buffer.add_char buf haystack.[idx];
      loop (idx + 1) replaced)
  in
  loop 0 false;
  Buffer.contents buf

let replace_leading haystack search replacement =
  let hay_len = String.length haystack in
  let search_len = String.length search in
  let buf = Buffer.create hay_len in
  let rec loop idx =
    if idx + search_len <= hay_len && String.sub haystack idx search_len = search
    then (
      Buffer.add_string buf replacement;
      loop (idx + search_len))
    else Buffer.add_string buf (String.sub haystack idx (hay_len - idx))
  in
  loop 0;
  Buffer.contents buf

let show_string_source (op, delimiter) =
  let source = Cabol_common.Ast_pp.show_operand op in
  match delimiter with
  | None -> source
  | Some DelimitedSize -> source ^ " DELIMITED BY SIZE"
  | Some (DelimitedBy delimiter) ->
      Printf.sprintf "%s DELIMITED BY %s" source
        (Cabol_common.Ast_pp.show_operand delimiter)

let show_string_statement sources target =
  Printf.sprintf "STRING %s INTO %s END-STRING"
    (String.concat " " (List.map show_string_source sources))
    target

let lower_string_piece env declarations loc (op, delimiter) =
  let literal_piece = static_string_piece env declarations op delimiter in
  let static_delimiter_is_empty =
    match delimiter with
    | Some (DelimitedBy delimiter) -> (
        match static_literal_of_operand env declarations delimiter with
        | Some lit -> String.length lit = 0
        | None -> false)
    | None | Some DelimitedSize -> false
  in
  let delimiter_diags =
    match (delimiter, literal_piece) with
    | None, _ | Some DelimitedSize, _ -> []
    | Some (DelimitedBy _), Some _ when static_delimiter_is_empty ->
        (* DEF-E-08: the raw scanner treats an empty delimiter as a match at
           position 0 and silently accepts; reject it exactly as the runtime
           path rejects zero-width delimiters. *)
        (match delimiter with
        | Some (DelimitedBy d) -> [ string_delimiter_diagnostic loc d ]
        | _ -> [])
    | Some (DelimitedBy _), Some _ -> []
    | Some (DelimitedBy delimiter), None -> [ string_delimiter_diagnostic loc delimiter ]
  in
  let delimiter_intrinsics =
    match delimiter with
    | Some (DelimitedBy delimiter) ->
        validate_operand_intrinsics declarations loc delimiter
        @ validate_operand_maps declarations loc delimiter
    | None | Some DelimitedSize -> []
  in
  let intrinsic_diags =
    validate_operand_intrinsics declarations loc op
    @ validate_operand_maps declarations loc op
    @ delimiter_intrinsics
  in
  let source_kind = kind_of_operand declarations op in
  let width =
    match (literal_piece, source_kind, op) with
    | Some lit, _, _ -> Some (String.length lit)
    | None, KindBytes (Some n), _ -> Some n
    | None, KindBytes None, OpLiteral lit -> Some (String.length lit)
    | None, KindBytes None, _ -> None
    | None, (KindUint | KindField | KindBool | KindUnknown), _ -> None
  in
  let width_diags =
    match (source_kind, width) with
    | KindBytes _, Some _ -> []
    | KindBytes _, None -> [ string_unknown_width_diagnostic loc op ]
    | KindUint, _ | KindField, _ | KindBool, _ ->
        [ string_source_type_diagnostic loc op source_kind ]
    | KindUnknown, _ -> [ string_unknown_width_diagnostic loc op ]
  in
  let piece =
    Option.map
      (fun width ->
        {
          piece_expr =
            expression
              (Cabol_common.Ast_pp.show_operand op)
              (compact_of_string_piece declarations op width literal_piece);
          piece_width = width;
          piece_private = operand_is_private env declarations op;
          piece_literal = literal_piece;
        })
      width
  in
  (piece, intrinsic_diags @ delimiter_diags @ width_diags)

let runtime_string_delimiter_size_diagnostic loc sources target target_width =
  diagnostic Error loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "STRING runtime delimiter result for %s requires exactly %d bytes, but the bounded delimiter combinations in %s cannot produce that width. MIDNIGHT-ZKIR-V1 does not silently pad or truncate fixed-width values."
       target target_width (show_string_statement sources target))

let runtime_string_empty_expr source_expr =
  expression
    (Printf.sprintf "empty prefix of %s" source_expr.source)
    "Bytes[]"

let runtime_string_prefix_expr source_expr source_width prefix_width =
  if prefix_width = 0 then runtime_string_empty_expr source_expr
  else if prefix_width = source_width then source_expr
  else runtime_slice_expression source_expr 0 prefix_width

let runtime_string_option_for_width source_expr delimiter_expr source_width
    delimiter_width prefix_width =
  let last_start = source_width - delimiter_width in
  let match_at offset =
    delimiter_match_expr source_expr delimiter_expr delimiter_width offset
  in
  let no_match_between first last =
    if first > last then "true"
    else int_range first last |> List.map match_at |> or_compact |> not_compact
  in
  if prefix_width = source_width then
    let condition =
      if last_start < 0 then "true" else no_match_between 0 last_start
    in
    Some
      {
        runtime_piece_expr =
          runtime_string_prefix_expr source_expr source_width prefix_width;
        runtime_piece_width = prefix_width;
        runtime_piece_condition = condition;
        runtime_piece_private = false;
        runtime_piece_full_source = true;
      }
  else if prefix_width + delimiter_width > source_width then None
  else
    let earlier = no_match_between 0 (prefix_width - 1) in
    let condition = and_compact [ match_at prefix_width; earlier ] in
    Some
      {
        runtime_piece_expr =
          runtime_string_prefix_expr source_expr source_width prefix_width;
        runtime_piece_width = prefix_width;
        runtime_piece_condition = condition;
        runtime_piece_private = false;
        runtime_piece_full_source = false;
      }

let runtime_string_is_dynamic_delimiter env declarations (source, delimiter) =
  match delimiter with
  | Some (DelimitedBy delimiter) ->
      static_string_piece env declarations source (Some (DelimitedBy delimiter))
      = None
  | None | Some DelimitedSize -> false

let runtime_string_fixed_piece_options env declarations loc source delimiter =
  let piece, diags = lower_string_piece env declarations loc (source, delimiter) in
  let occurs_diags =
    validate_operand_static_occurs_access env declarations loc source
    @
    match delimiter with
    | Some (DelimitedBy delimiter) ->
        validate_operand_static_occurs_access env declarations loc delimiter
    | None | Some DelimitedSize -> []
  in
  ( Option.map
      (fun piece ->
        [
          {
            runtime_piece_expr = piece.piece_expr;
            runtime_piece_width = piece.piece_width;
            runtime_piece_condition = "true";
            runtime_piece_private = piece.piece_private;
            runtime_piece_full_source = true;
          };
        ])
      piece,
    diags @ occurs_diags )

let runtime_string_dynamic_piece_options env declarations loc source delimiter =
  let source_width = fixed_bytes_width_of_operand declarations source in
  let delimiter_width = fixed_bytes_width_of_operand declarations delimiter in
  let source_kind = kind_of_operand declarations source in
  let source_diags =
    validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
    @ validate_operand_static_occurs_access env declarations loc source
  in
  let delimiter_diags =
    validate_operand_intrinsics declarations loc delimiter
    @ validate_operand_maps declarations loc delimiter
    @ validate_operand_static_occurs_access env declarations loc delimiter
  in
  let width_diags =
    (match (source_kind, source_width) with
    | KindBytes _, Some _ -> []
    | KindBytes _, None -> [ string_unknown_width_diagnostic loc source ]
    | KindUint, _ | KindField, _ | KindBool, _ ->
        [ string_source_type_diagnostic loc source source_kind ]
    | KindUnknown, _ -> [ string_unknown_width_diagnostic loc source ])
    @
    match delimiter_width with
    | Some width when width > 0 -> []
    | Some _ | None -> [ string_delimiter_diagnostic loc delimiter ]
  in
  match (source_width, delimiter_width) with
  | Some source_width, Some delimiter_width when delimiter_width > 0 ->
      let source_expr =
        expression_of_operand_with_type declarations
          (Printf.sprintf "Bytes<%d>" source_width)
          source
      in
      let delimiter_expr =
        expression_of_operand_with_type declarations
          (Printf.sprintf "Bytes<%d>" delimiter_width)
          delimiter
      in
      let source_private =
        operand_is_private env declarations source
        || operand_is_private env declarations delimiter
      in
      let options =
        int_range 0 source_width
        |> List.filter_map (fun prefix_width ->
             runtime_string_option_for_width source_expr delimiter_expr source_width
               delimiter_width prefix_width)
        |> List.map (fun option ->
             { option with runtime_piece_private = source_private })
      in
      (Some options, source_diags @ delimiter_diags @ width_diags)
  | _ -> (None, source_diags @ delimiter_diags @ width_diags)

let runtime_string_piece_options env declarations loc (source, delimiter) =
  match delimiter with
  | Some (DelimitedBy delimiter)
    when runtime_string_is_dynamic_delimiter env declarations
           (source, Some (DelimitedBy delimiter)) ->
      runtime_string_dynamic_piece_options env declarations loc source delimiter
  | None | Some DelimitedSize | Some (DelimitedBy _) ->
      runtime_string_fixed_piece_options env declarations loc source delimiter

let runtime_string_width_combinations_bounded cap target_width options_by_source =
  let count = ref 0 in
  let rec loop remaining = function
    | [] ->
        if remaining = 0 then (
          incr count;
          if !count > cap then raise String_combination_cap_exceeded
          else [ [] ])
        else []
    | options :: rest ->
        options
        |> List.concat_map (fun option ->
             if option.runtime_piece_width > remaining then []
             else
               loop (remaining - option.runtime_piece_width) rest
               |> List.map (fun combo -> option :: combo))
  in
  match loop target_width options_by_source with
  | combos -> (combos, false)
  | exception String_combination_cap_exceeded -> ([], true)

let rec runtime_string_width_combinations target_width options_by_source =
  match options_by_source with
  | [] -> if target_width = 0 then [ [] ] else []
  | options :: rest ->
      options
      |> List.concat_map (fun option ->
           if option.runtime_piece_width > target_width then []
           else
             runtime_string_width_combinations
               (target_width - option.runtime_piece_width)
               rest
             |> List.map (fun combo -> option :: combo))

let runtime_string_combo_condition combo =
  combo
  |> List.map (fun option -> option.runtime_piece_condition)
  |> and_compact

let runtime_string_combo_expression source combo =
  combo
  |> List.filter_map (fun option ->
       if option.runtime_piece_width = 0 then None
       else Some (option.runtime_piece_expr, option.runtime_piece_width))
  |> runtime_concat_expression source

let runtime_string_select_expression source combos =
  let combo_expr combo =
    (runtime_string_combo_condition combo, runtime_string_combo_expression source combo)
  in
  match List.map combo_expr combos with
  | [] -> expression source "Bytes[]"
  | [ (_condition, expr) ] -> expr
  | combo_exprs ->
      let rec choose = function
        | [] -> expression source "Bytes[]"
        | [ (_condition, expr) ] -> expr
        | (condition, expr) :: rest ->
            let fallback = choose rest in
            expression source
              (Printf.sprintf "(%s ? %s : %s)" condition expr.compact
                 fallback.compact)
      in
      choose combo_exprs

let runtime_string_guard_reason sources target target_width combos =
  match (sources, combos) with
  | [ (_source, Some (DelimitedBy delimiter)) ], [ [ option ] ] ->
      if option.runtime_piece_full_source then
        Printf.sprintf
          "STRING delimiter %s must not occur in the %d-byte source"
          (Cabol_common.Ast_pp.show_operand delimiter)
          target_width
      else
        Printf.sprintf "STRING delimiter %s must first occur at byte %d"
          (Cabol_common.Ast_pp.show_operand delimiter)
          target_width
  | _ ->
      Printf.sprintf
        "STRING runtime delimiters must produce exactly %d bytes for %s"
        target_width target

let runtime_string_guard loc sources target target_width combos =
  let valid =
    combos |> List.map runtime_string_combo_condition |> or_compact
  in
  if String.equal valid "true" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf "STRING runtime delimiter width check for %s"
                 target)
              (not_compact valid);
          then_body =
            [
              Reject
                {
                  code = "STRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (runtime_string_guard_reason sources target target_width
                         combos);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let runtime_string_pointer_delimiter_guard loc pointer target combos =
  let valid =
    combos |> List.map runtime_string_combo_condition |> or_compact
  in
  if String.equal valid "true" then []
  else
    [
      If
        {
          condition =
            expression
              (Printf.sprintf
                 "STRING runtime delimiter pointer-safe check for %s"
                 target)
              (not_compact valid);
          then_body =
            [
              Reject
                {
                  code = "STRING-DELIMITER-RANGE";
                  reason =
                    Some
                      (Printf.sprintf
                         "STRING runtime delimiters must fit %s at POINTER %s"
                         target pointer.runtime_pointer_name);
                  loc;
                };
            ];
          else_body = [];
          loc;
        };
    ]

let runtime_string_has_private_piece combos =
  List.exists
    (List.exists (fun option -> option.runtime_piece_private))
    combos

let target_has_current_runtime_value env = function
  | Some decl when decl.storage = Working ->
      Hashtbl.mem env.assigned_values decl.compact_name
  | _ -> false

let validate_runtime_string_pointer_context env declarations loc = function
  | None -> (None, [])
  | Some pointer_name -> (
      match find_decl declarations pointer_name with
      | None ->
          ( None,
            [
              string_pointer_diagnostic loc pointer_name
                "the pointer data item is not declared";
            ] )
      | Some pointer_decl ->
          let pointer_kind =
            kind_of_compact_type pointer_decl.value_type.compact_type
          in
          let kind_diags =
            match pointer_kind with
            | KindUint -> []
            | _ ->
                [
                  string_pointer_diagnostic loc pointer_name
                    (Printf.sprintf
                       "the pointer must be numeric, but %s has Compact type %s"
                       pointer_decl.source_name
                       pointer_decl.value_type.compact_type);
                ]
          in
          let storage_diags =
            match pointer_decl.storage with
            | Working -> []
            | _ ->
                [
                  string_pointer_diagnostic loc pointer_name
                    (Printf.sprintf
                       "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                       pointer_decl.source_name
                       (storage_to_string pointer_decl.storage));
                ]
          in
          let static_start = static_integer_value_of_decl env pointer_decl in
          let static_diags =
            match static_start with
            | Some value when value < 1 ->
                [
                  string_pointer_diagnostic loc pointer_name
                    (Printf.sprintf
                       "the pointer value must be at least 1, but is %d"
                       value);
                ]
            | _ -> []
          in
          let diags = kind_diags @ storage_diags @ static_diags in
          if diags <> [] then (None, diags)
          else
            ( Some
                {
                  runtime_pointer_name = pointer_name;
                  runtime_pointer_decl = pointer_decl;
                  runtime_pointer_expr =
                    expression_of_operand declarations
                      (OpIdentifier pointer_name);
                  runtime_pointer_static_start = static_start;
                },
              [] ))

let runtime_string_combo_width combo =
  combo
  |> List.fold_left
       (fun total option -> total + option.runtime_piece_width)
       0

let runtime_string_combinations_up_to_bounded cap max_width options_by_source =
  let count = ref 0 in
  let rec loop remaining = function
    | [] ->
        incr count;
        if !count > cap then raise String_combination_cap_exceeded
        else [ [] ]
    | options :: rest ->
        options
        |> List.concat_map (fun option ->
             if option.runtime_piece_width > remaining then []
             else
               loop (remaining - option.runtime_piece_width) rest
               |> List.map (fun combo -> option :: combo))
  in
  match loop max_width options_by_source with
  | combos -> (combos, false)
  | exception String_combination_cap_exceeded -> ([], true)

let runtime_string_combinations_up_to max_width options_by_source =
  fst
    (runtime_string_combinations_up_to_bounded max_runtime_string_combinations
       max_width options_by_source)

let runtime_string_pointer_rewrite_expression target_expr target_width
    replacement_expr replacement_width start =
  if replacement_width = target_width && start = 1 then replacement_expr
  else if replacement_width = 0 then target_expr
  else
    let offset = start - 1 in
    let slice_piece offset width =
      if width <= 0 then None
      else Some (runtime_slice_expression target_expr offset width, width)
    in
    runtime_concat_expression
      (Printf.sprintf "STRING POINTER %s runtime delimiter at %d"
         target_expr.source start)
      (List.filter_map
         (fun x -> x)
         [
           slice_piece 0 offset;
           Some (replacement_expr, replacement_width);
           slice_piece (offset + replacement_width)
             (target_width - offset - replacement_width);
         ])

let runtime_string_pointer_cases pointer target_expr target_width combos =
  let case_for_start combo combo_width start =
    let condition =
      match pointer.runtime_pointer_static_start with
      | Some _ -> runtime_string_combo_condition combo
      | None ->
          and_compact
            [
              runtime_string_combo_condition combo;
              Printf.sprintf "%s == %d" pointer.runtime_pointer_expr.compact
                start;
            ]
    in
    let replacement =
      runtime_string_combo_expression
        (Printf.sprintf "STRING POINTER replacement for %s"
           target_expr.source)
        combo
    in
    {
      runtime_case_condition = condition;
      runtime_case_target_expr =
        runtime_string_pointer_rewrite_expression target_expr target_width
          replacement combo_width start;
      runtime_case_width = combo_width;
      runtime_case_needs_target =
        not (combo_width = target_width && start = 1);
    }
  in
  combos
  |> List.concat_map (fun combo ->
       let combo_width = runtime_string_combo_width combo in
       let max_start = target_width - combo_width + 1 in
       if max_start < 1 then []
       else
         match pointer.runtime_pointer_static_start with
         | Some start ->
             if start <= max_start then [ case_for_start combo combo_width start ]
             else []
         | None ->
             int_range 1 max_start
             |> List.map (case_for_start combo combo_width))

let runtime_string_pointer_valid_combos pointer target_width combos =
  combos
  |> List.filter (fun combo ->
       let combo_width = runtime_string_combo_width combo in
       let max_start = target_width - combo_width + 1 in
       max_start >= 1
       &&
       match pointer.runtime_pointer_static_start with
       | Some start -> start <= max_start
       | None -> true)

let runtime_string_pointer_guard loc pointer cases =
  match pointer.runtime_pointer_static_start with
  | Some _ -> []
  | None ->
      let valid =
        cases
        |> List.map (fun case -> case.runtime_case_condition)
        |> or_compact
      in
      if String.equal valid "true" then []
      else
        [
          If
            {
              condition =
                expression
                  (Printf.sprintf "STRING POINTER %s runtime delimiter range check"
                     pointer.runtime_pointer_name)
                  (not_compact valid);
              then_body =
                [
                  Reject
                    {
                      code = "STRING-POINTER-RANGE";
                      reason =
                        Some
                          (Printf.sprintf
                             "STRING POINTER %s must fit the selected runtime delimiter width"
                             pointer.runtime_pointer_name);
                      loc;
                    };
                ];
              else_body = [];
              loc;
            };
        ]

let runtime_string_select_pointer_target source cases =
  match cases with
  | [] -> expression source "Bytes[]"
  | [ case ] -> case.runtime_case_target_expr
  | _ ->
      let rec choose = function
        | [] -> expression source "Bytes[]"
        | [ case ] -> case.runtime_case_target_expr
        | case :: rest ->
            let fallback = choose rest in
            expression source
              (Printf.sprintf "(%s ? %s : %s)"
                 case.runtime_case_condition
                 case.runtime_case_target_expr.compact fallback.compact)
      in
      choose cases

let runtime_string_pointer_next_expression pointer combos =
  (* R7-FOLLOWUP-2: same checked-cast threading as the dynamic-loop twin. *)
  let wrap =
    match
      kind_of_compact_type pointer.runtime_pointer_decl.value_type.compact_type
    with
    | KindUint -> maybe_wrap_checked "+" KindUint
    | _ -> fun inner -> inner
  in
  let next_for_combo combo =
    let width = runtime_string_combo_width combo in
    let next =
      match pointer.runtime_pointer_static_start with
      | Some start -> string_of_int (start + width)
      | None ->
          if width = 0 then pointer.runtime_pointer_expr.compact
          else
            Printf.sprintf "(%s + %d)"
              pointer.runtime_pointer_expr.compact width
    in
    let next_checked =
      match pointer.runtime_pointer_static_start with
      | Some start -> string_of_int (start + width)
      | None ->
          if width = 0 then pointer.runtime_pointer_expr.compact_checked
          else
            wrap
              (Printf.sprintf "(%s + %d)"
                 pointer.runtime_pointer_expr.compact_checked width)
    in
    (runtime_string_combo_condition combo, next, next_checked)
  in
  let rec choose_checked = function
    | [] -> pointer.runtime_pointer_expr.compact_checked
    | [ (_condition, _next, next_checked) ] -> next_checked
    | (condition, _next, next_checked) :: rest ->
        Printf.sprintf "(%s ? %s : %s)" condition next_checked
          (choose_checked rest)
  in
  let rec choose = function
    | [] -> pointer.runtime_pointer_expr.compact
    | [ (_condition, next, _next_checked) ] -> next
    | (condition, next, _next_checked) :: rest ->
        Printf.sprintf "(%s ? %s : %s)" condition next (choose rest)
  in
  let pairs = combos |> List.map next_for_combo in
  let compact, checked = (choose pairs, choose_checked pairs) in
  expression ~checked
    (Printf.sprintf "STRING POINTER %s next"
       pointer.runtime_pointer_name)
    compact

let lower_runtime_string_delimiter_statement env declarations loc sources target
    string_pointer target_decl target_width target_type_diags disclosure_diags =
  if
    not (List.exists (runtime_string_is_dynamic_delimiter env declarations) sources)
  then None
  else
    let option_results =
      sources |> List.map (runtime_string_piece_options env declarations loc)
    in
    let option_lists =
      option_results |> List.map fst |> collect_options
    in
    let pointer_context, pointer_diags =
      validate_runtime_string_pointer_context env declarations loc string_pointer
    in
    let diagnostics =
      target_type_diags
      @ List.concat_map snd option_results
      @ pointer_diags
      @ disclosure_diags
    in
    match (target_width, option_lists, pointer_context) with
    | _, _, _ when diagnostics <> [] -> Some ([], diagnostics)
    | Some target_width, Some option_lists, None ->
        let combos, combos_truncated =
          runtime_string_width_combinations_bounded
            max_runtime_string_combinations target_width option_lists
        in
        if combos_truncated then
          Some
            ( [],
              [
                runtime_string_combination_cap_diagnostic loc
                  (show_string_statement sources target);
              ] )
        else if combos = [] then
          Some
            ( [],
              [
                runtime_string_delimiter_size_diagnostic loc sources target
                  target_width;
              ] )
        else
          let output =
            runtime_string_select_expression
              (show_string_statement sources target)
              combos
          in
          let source_private =
            runtime_string_has_private_piece combos
          in
          mark_assignment_privacy env source_private target_decl;
          Some
            ( runtime_string_guard loc sources target target_width combos
              @ [
                  Assign
                    {
                      target =
                        expression_of_operand declarations (OpIdentifier target);
                      source = output;
                      disclosure = false;
                      loc;
                    };
                ],
              [] )
    | Some target_width, Some option_lists, Some pointer ->
        let combos, combos_truncated =
          runtime_string_combinations_up_to_bounded
            max_runtime_string_combinations target_width option_lists
        in
        if combos_truncated then
          Some
            ( [],
              [
                runtime_string_combination_cap_diagnostic loc
                  (show_string_statement sources target);
              ] )
        else
        let valid_combos =
          runtime_string_pointer_valid_combos pointer target_width combos
        in
        let cases =
          runtime_string_pointer_cases pointer
            (expression_of_operand declarations (OpIdentifier target))
            target_width valid_combos
        in
        if cases = [] then
          Some
            ( [],
              [
                runtime_string_delimiter_size_diagnostic loc sources target
                  target_width;
              ] )
        else
          let needs_target =
            List.exists (fun case -> case.runtime_case_needs_target) cases
          in
          let target_current_diags =
            if (not needs_target) || target_has_current_runtime_value env target_decl
            then []
            else
              [
                string_pointer_diagnostic loc
                  pointer.runtime_pointer_name
                  "partial runtime delimiter pointer writes require the target to have a current local byte value";
              ]
          in
          if target_current_diags <> [] then Some ([], target_current_diags)
          else
            let output =
              runtime_string_select_pointer_target
                (show_string_statement sources target)
                cases
            in
            let pointer_next =
              runtime_string_pointer_next_expression pointer valid_combos
            in
            let source_private =
              runtime_string_has_private_piece valid_combos
              ||
              (pointer.runtime_pointer_static_start = None
              && operand_is_private env declarations
                   (OpIdentifier pointer.runtime_pointer_name))
              ||
              (needs_target
              && operand_is_private env declarations
                   (OpIdentifier target))
            in
            mark_assignment_privacy env source_private target_decl;
            let pointer_private =
              operand_is_private env declarations
                (OpIdentifier pointer.runtime_pointer_name)
            in
            mark_assignment_privacy env pointer_private
              (Some pointer.runtime_pointer_decl);
            Some
              ( runtime_string_pointer_delimiter_guard loc pointer target
                  valid_combos
                @ runtime_string_pointer_guard loc pointer cases
                @ [
                    Assign
                      {
                        target =
                          expression_of_operand declarations
                            (OpIdentifier target);
                        source = output;
                        disclosure = false;
                        loc;
                      };
                    Assign
                      {
                        target =
                          expression_of_operand declarations
                            (OpIdentifier pointer.runtime_pointer_name);
                        source = pointer_next;
                        disclosure = false;
                        loc;
                      };
                  ],
                [] )
    | _ -> Some ([], diagnostics)

let string_pointer_range_guard loc pointer_name pointer_expr actual_width
    max_start =
  let condition =
    if max_start = 1 then
      Printf.sprintf "%s != 1" pointer_expr.compact
    else
      Printf.sprintf "(%s < 1 || %s > %d)" pointer_expr.compact
        pointer_expr.compact max_start
  in
  let reason =
    if max_start = 1 then
      Printf.sprintf "STRING POINTER %s must be 1 for a full-width write"
        pointer_name
    else
      Printf.sprintf
        "STRING POINTER %s must be between 1 and %d for a %d-byte write"
        pointer_name max_start actual_width
  in
  If
    {
      condition =
        expression
          (Printf.sprintf "STRING POINTER %s range check" pointer_name)
          condition;
      then_body =
        [ Reject { code = "STRING-POINTER-RANGE"; reason = Some reason; loc } ];
      else_body = [];
      loc;
    }

let lower_string_pointer_plan env declarations loc (target_decl : declaration option) target_width
    pointer actual_width =
  match pointer with
  | None -> (None, [])
  | Some pointer_name -> (
      match find_decl declarations pointer_name with
      | None ->
          ( None,
            [
              string_pointer_diagnostic loc pointer_name
                "the pointer data item is not declared";
            ] )
      | Some pointer_decl -> (
          let pointer_kind =
            kind_of_compact_type pointer_decl.value_type.compact_type
          in
          let kind_diags =
            match pointer_kind with
            | KindUint -> []
            | _ ->
                [
                  string_pointer_diagnostic loc pointer_name
                    (Printf.sprintf
                       "the pointer must be numeric, but %s has Compact type %s"
                       pointer_decl.source_name
                       pointer_decl.value_type.compact_type);
                ]
          in
          let storage_diags =
            match pointer_decl.storage with
            | Working -> []
            | _ ->
                [
                  string_pointer_diagnostic loc pointer_name
                    (Printf.sprintf
                       "the pointer must be a WORKING-STORAGE item, but %s is %s storage"
                       pointer_decl.source_name
                       (storage_to_string pointer_decl.storage));
                ]
          in
          let diags = kind_diags @ storage_diags in
          if diags <> [] then (None, diags)
          else
            match static_integer_value_of_decl env pointer_decl with
            | None ->
                if actual_width > target_width then
                  ( None,
                    [
                      diagnostic Error loc "MIDNIGHT-SIZE-001"
                        (Printf.sprintf
                           "STRING POINTER %s writes %d bytes into a %d-byte target. MIDNIGHT-ZKIR-V1 does not silently truncate fixed-width values."
                           pointer_name actual_width target_width);
                    ] )
                else if
                  actual_width = target_width
                  || target_has_current_runtime_value env target_decl
                then
                  let pointer_expr =
                    expression_of_operand declarations (OpIdentifier pointer_name)
                  in
                  let pointer_kind =
                    kind_of_operand declarations (OpIdentifier pointer_name)
                  in
                  let max_start = target_width - actual_width + 1 in
                  ( Some
                      {
                        pointer_name;
                        pointer_next =
                          expression
                            ~checked:
                              (maybe_wrap_checked "+" pointer_kind
                                 (Printf.sprintf "(%s + %d)"
                                    pointer_expr.compact_checked actual_width))
                            (Printf.sprintf "%s + %d" pointer_name actual_width)
                            (Printf.sprintf "(%s + %d)" pointer_expr.compact
                               actual_width);
                        pointer_next_static = None;
                        target_prefix = None;
                        target_suffix = None;
                        runtime_guard =
                          [
                            string_pointer_range_guard loc pointer_name
                              pointer_expr actual_width max_start;
                          ];
                        runtime_rewrite = actual_width < target_width;
                      },
                    [] )
                else
                  ( None,
                    [
                      string_pointer_diagnostic loc pointer_name
                        "partial runtime pointer writes require the target to have a current local byte value";
                    ] )
            | Some pointer_start ->
                if pointer_start < 1 then
                  ( None,
                    [
                      string_pointer_diagnostic loc pointer_name
                        (Printf.sprintf
                           "the pointer value must be at least 1, but is %d"
                           pointer_start);
                    ] )
                else
                  let end_offset = pointer_start - 1 + actual_width in
                  if end_offset > target_width then
                    ( None,
                      [
                        diagnostic Error loc "MIDNIGHT-SIZE-001"
                          (Printf.sprintf
                             "STRING POINTER %s starts at %d and writes %d bytes into a %d-byte target. MIDNIGHT-ZKIR-V1 does not silently truncate fixed-width values."
                             pointer_name pointer_start actual_width target_width);
                      ] )
                  else if pointer_start = 1 && actual_width = target_width
                  then
                    ( Some
                        {
                          pointer_name;
                          pointer_next =
                            expression
                              (string_of_int (pointer_start + actual_width))
                              (string_of_int (pointer_start + actual_width));
                          pointer_next_static = Some (pointer_start + actual_width);
                          target_prefix = None;
                          target_suffix = None;
                          runtime_guard = [];
                          runtime_rewrite = false;
                        },
                      [] )
                  else
                    match target_decl with
                    | None -> (None, [])
                    | Some decl -> (
                        match
                          Hashtbl.find_opt env.static_values decl.compact_name
                        with
                        | Some target_static
                          when String.length target_static = target_width ->
                            let prefix_width = pointer_start - 1 in
                            let suffix_width = target_width - end_offset in
                            let prefix =
                              if prefix_width = 0 then None
                              else Some (String.sub target_static 0 prefix_width)
                            in
                            let suffix =
                              if suffix_width = 0 then None
                              else
                                Some
                                  (String.sub target_static end_offset
                                     suffix_width)
                            in
                            ( Some
                                {
                                  pointer_name;
                                  pointer_next =
                                    expression
                                      (string_of_int
                                         (pointer_start + actual_width))
                                      (string_of_int
                                         (pointer_start + actual_width));
                                  pointer_next_static =
                                    Some (pointer_start + actual_width);
                                  target_prefix = prefix;
                                  target_suffix = suffix;
                                  runtime_guard = [];
                                  runtime_rewrite = false;
                                },
                              [] )
                        | _ ->
                            ( None,
                              [
                                string_pointer_diagnostic loc pointer_name
                                  "partial pointer writes require the target to have an exact static byte value";
                              ] ))))

let lower_string_statement env declarations loc { sources; target; string_pointer } =
  let target_operand = OpIdentifier target in
  let target_decl = decl_of_operand declarations target_operand in
  let target_width =
    match target_decl with
    | Some decl -> bytes_width decl.value_type.compact_type
    | None -> None
  in
  let target_type_diags =
    match (target_decl, target_width) with
    | Some _, Some _ -> []
    | Some decl, None ->
        [ string_target_type_diagnostic loc target decl.value_type.compact_type ]
    | None, _ -> [ string_target_undeclared_diagnostic loc target ]
  in
  match
    lower_runtime_string_delimiter_statement env declarations loc sources target
      string_pointer target_decl target_width target_type_diags
      (disclosure_diagnostics loc target_decl false)
  with
  | Some result -> result
  | None ->
  let pieces, piece_diags =
    sources
    |> List.map (lower_string_piece env declarations loc)
    |> List.split
  in
  let diagnostics = target_type_diags @ List.concat piece_diags in
  let disclosure_diags = disclosure_diagnostics loc target_decl false in
  match (target_width, collect_options pieces) with
  | Some expected, Some pieces ->
      let actual =
        pieces |> List.fold_left (fun acc piece -> acc + piece.piece_width) 0
      in
      let pointer_plan, pointer_diags =
        lower_string_pointer_plan env declarations loc target_decl expected
          string_pointer actual
      in
      let width_diags =
        match pointer_plan with
        | Some _ -> []
        | None when string_pointer <> None ->
            []
        | None ->
            if actual = expected then []
            else [ string_width_diagnostic loc target expected actual ]
      in
      let piece_private = List.exists (fun piece -> piece.piece_private) pieces in
      let runtime_pointer_private =
        match pointer_plan with
        | Some plan when plan.runtime_rewrite ->
            operand_is_private env declarations (OpIdentifier plan.pointer_name)
        | _ -> false
      in
      let runtime_target_private =
        match pointer_plan with
        | Some plan when plan.runtime_rewrite ->
            operand_is_private env declarations target_operand
        | _ -> false
      in
      let source_private =
        piece_private || runtime_pointer_private || runtime_target_private
      in
      if diagnostics = [] && pointer_diags = [] && width_diags = [] then (
        mark_assignment_privacy env source_private target_decl;
        let source_pieces =
          match pointer_plan with
          | None -> pieces
          | Some plan ->
              let pieces =
                match plan.target_suffix with
                | None -> pieces
                | Some suffix ->
                    pieces @ [ string_piece_of_literal suffix (String.length suffix) ]
              in
              (match plan.target_prefix with
              | None -> pieces
              | Some prefix ->
                  with_nonempty_literal_piece prefix (String.length prefix) pieces)
        in
        let source =
          match pointer_plan with
          | Some plan when plan.runtime_rewrite ->
              runtime_string_pointer_expression
                (expression_of_operand declarations (OpIdentifier plan.pointer_name))
                (expression_of_operand declarations target_operand)
                expected pieces actual
          | _ ->
              string_concat_expression (show_string_statement sources target)
                source_pieces
        in
        let source_static =
          match pointer_plan with
          | Some plan when plan.runtime_rewrite -> None
          | _ ->
              source_pieces
              |> List.map (fun piece -> piece.piece_literal)
              |> collect_options |> Option.map (String.concat "")
        in
        if not source_private then
          Option.iter
            (install_static_bytes_for_decl env target_decl)
            source_static;
        let target_stmt =
          Assign
            {
              target = expression_of_operand declarations target_operand;
              source;
              disclosure = false;
              loc;
            }
        in
        let pointer_stmts, pointer_update_diags =
          match pointer_plan with
          | None -> ([], [])
          | Some plan ->
              let pointer_operand = OpIdentifier plan.pointer_name in
              let pointer_decl = decl_of_operand declarations pointer_operand in
              let pointer_private =
                operand_is_private env declarations pointer_operand
              in
              mark_assignment_privacy env pointer_private pointer_decl;
              Option.iter
                (fun value ->
                  install_static_integer_assignment_now env pointer_decl
                    (Some value))
                plan.pointer_next_static;
              ( [
                  Assign
                    {
                      target = expression_of_operand declarations pointer_operand;
                      source = plan.pointer_next;
                      disclosure = false;
                      loc;
                    };
                ],
                [] )
        in
        if pointer_update_diags = [] then
          ( (match pointer_plan with
            | None -> []
            | Some plan -> plan.runtime_guard)
            @ (target_stmt :: pointer_stmts),
            disclosure_diags )
        else ([], pointer_update_diags @ disclosure_diags))
      else ([], diagnostics @ pointer_diags @ width_diags @ disclosure_diags)
  | _ -> ([], diagnostics @ disclosure_diags)

let lower_unstring_statement env declarations loc
    { source; delimiters; targets; unstring_pointer; tallying } =
  let intrinsic_diags =
    validate_operand_intrinsics declarations loc source
    @ validate_operand_maps declarations loc source
    @ List.concat_map (validate_operand_intrinsics declarations loc) delimiters
    @ List.concat_map (validate_operand_maps declarations loc) delimiters
  in
  let plan, pointer_diags =
    static_unstring_plan env declarations loc source delimiters unstring_pointer
  in
  match plan with
  | None ->
      (match
         lower_runtime_unstring_statement env declarations loc
           { source; delimiters; targets; unstring_pointer; tallying }
       with
      | Some result -> result
      | None ->
          let static_diags =
            if pointer_diags = [] then [ unstring_static_diagnostic loc ] else []
          in
          ( [],
            intrinsic_diags @ pointer_diags @ static_diags ))
  | Some plan ->
      let pieces = plan.unstring_pieces in
      let count_diags =
        if List.length pieces = List.length targets then []
        else [ unstring_target_count_diagnostic loc (List.length pieces) (List.length targets) ]
      in
      let target_results =
        if count_diags <> [] then []
        else
          List.combine targets pieces
          |> List.map (fun (target, piece) ->
               let target_operand = OpIdentifier target in
               let target_decl = decl_of_operand declarations target_operand in
               let target_width =
                 match target_decl with
                 | Some decl -> bytes_width decl.value_type.compact_type
                 | None -> None
               in
               let type_diags =
                 match (target_decl, target_width) with
                 | Some _, Some _ -> []
                 | Some decl, None ->
                     [
                       unstring_target_type_diagnostic loc target
                         decl.value_type.compact_type;
                     ]
                 | None, _ -> [ unstring_target_undeclared_diagnostic loc target ]
               in
               let width_diags =
                 match target_width with
                 | Some width when width = String.length piece -> []
                 | Some width ->
                     [
                       unstring_width_diagnostic loc target width
                         (String.length piece);
                     ]
                 | None -> []
               in
               let disclosure_diags = disclosure_diagnostics loc target_decl false in
               let stmt =
                 Option.map
                   (fun width ->
                     Assign
                       {
                         target = expression_of_operand declarations target_operand;
                         source =
                           expression
                             (Printf.sprintf "UNSTRING piece for %s" target)
                             (literal_to_compact
                                ~expected_type:(Printf.sprintf "Bytes<%d>" width)
                                piece);
                         disclosure = false;
                         loc;
                   })
                   target_width
               in
               (stmt, type_diags @ width_diags @ disclosure_diags, target_decl, piece))
      in
      let stmts, target_diags, static_targets =
        target_results
        |> List.fold_left
             (fun (stmts, diags, targets) (stmt, stmt_diags, decl, piece) ->
               (stmt :: stmts, stmt_diags :: diags, (decl, piece) :: targets))
             ([], [], [])
      in
      let base_diagnostics =
        intrinsic_diags @ pointer_diags @ count_diags @ List.concat target_diags
      in
      if base_diagnostics <> [] then ([], base_diagnostics)
      else
        let int_assignment name value =
          Assign
            {
              target = expression_of_operand declarations (OpIdentifier name);
              source = expression_of_operand declarations (OpInteger value);
              disclosure = false;
              loc;
            }
        in
        let pointer_stmts =
          match (unstring_pointer, plan.unstring_pointer_next) with
          | Some pointer_name, Some pointer_next ->
              [ int_assignment pointer_name pointer_next ]
          | _ -> []
        in
        let tallying_decl, tallying_diags =
          match tallying with
          | Some counter ->
              validate_unstring_tallying declarations loc counter
          | None -> (None, [])
        in
        let tallying_stmts =
          match tallying with
          | Some counter when tallying_diags = [] ->
              [ int_assignment counter (List.length pieces) ]
          | _ -> []
        in
        if tallying_diags = [] then (
          List.iter
            (fun (decl, piece) ->
              mark_assignment_privacy env false decl;
              install_static_bytes_for_decl env decl piece)
            static_targets;
          mark_assignment_privacy env false tallying_decl;
          ( List.rev (collect_options stmts |> Option.value ~default:[])
            @ pointer_stmts @ tallying_stmts,
            [] ))
        else ([], tallying_diags)

let lower_inspect_tallying env declarations loc target tallying for_what =
  let target_decl = find_decl declarations target in
  match
    Option.bind target_decl (fun decl ->
        Option.map
          (fun binding -> (decl, binding))
          (find_occurs_binding_for_decl env decl))
  with
  | Some (decl, binding) ->
      lower_inspect_occurs_tallying env declarations loc target tallying
        for_what decl binding
  | None ->
      let target_fixed, target_diags =
        fixed_bytes_decl_of_identifier declarations loc target "INSPECT target"
      in
      let target_static =
        match target_fixed with
        | Some (decl, width) -> (
            match Hashtbl.find_opt env.static_values decl.compact_name with
            | Some lit when String.length lit = width -> Some (decl, lit)
            | _ -> None)
        | None -> None
      in
  let needle_operand, unsupported_diags =
    match for_what with
    | InspectIdentifier id | InspectAll id -> (Some (OpIdentifier id), [])
    | InspectAnyAsset id ->
        (None, [ cardano_asset_inspect_diagnostic loc id ])
  in
  let intrinsic_diags =
    match needle_operand with
    | Some op ->
        validate_operand_intrinsics declarations loc op
        @ validate_operand_maps declarations loc op
    | None -> []
  in
  let needle_static =
    match needle_operand with
    | Some op -> static_literal_of_operand env declarations op
    | None -> None
  in
  let needle_fixed, needle_diags =
    match needle_operand with
    | Some op -> fixed_nonempty_bytes_of_operand declarations loc op "needle"
    | None -> (None, [])
  in
  let empty_static_needle_diags =
    match needle_static with
    | Some "" ->
        [
          inspect_static_diagnostic loc
            "needle must not be an empty byte string";
        ]
    | _ -> []
  in
  let diagnostics =
    target_diags @ unsupported_diags @ intrinsic_diags @ needle_diags
    @ empty_static_needle_diags
  in
  match (target_static, needle_static, diagnostics) with
  | Some (_target_decl, haystack), Some needle, [] ->
      let count = count_non_overlapping haystack needle in
      let source_private =
        operand_is_private env declarations (OpIdentifier target)
        ||
        match needle_operand with
        | Some op -> operand_is_private env declarations op
        | None -> false
      in
      lower_tallying_assignment env declarations loc tallying
        (expression_of_operand declarations (OpInteger count))
        source_private (Some count)
  | _ -> (
      match (target_fixed, needle_fixed, diagnostics) with
      | Some (_target_decl, target_width), Some (needle_width, needle_expr), []
        ->
          let target_expr =
            expression_of_operand declarations (OpIdentifier target)
          in
          let count_prelude, count_expr =
            runtime_inspect_count_statements env loc target_expr target_width
              needle_expr needle_width
          in
          let source_private =
            operand_is_private env declarations (OpIdentifier target)
            ||
            match needle_operand with
            | Some op -> operand_is_private env declarations op
            | None -> false
          in
          let assign_stmts, assign_diags =
            lower_tallying_assignment env declarations loc tallying count_expr
              source_private None
          in
          (count_prelude @ assign_stmts, assign_diags)
      | _ -> ([], diagnostics))

let lower_inspect_replacing env declarations loc target replacing search replacement =
  let target_fixed, target_diags =
    fixed_bytes_decl_of_identifier declarations loc target "INSPECT target"
  in
  let target_static =
    match target_fixed with
    | Some (decl, width) -> (
        match Hashtbl.find_opt env.static_values decl.compact_name with
        | Some lit when String.length lit = width -> Some (decl, lit)
        | _ -> None)
    | None -> None
  in
  let search_lit = static_literal_of_operand env declarations search in
  let replacement_lit =
    static_literal_of_operand env declarations replacement
  in
  let search_fixed, search_diags =
    fixed_nonempty_bytes_of_operand declarations loc search "search"
  in
  let replacement_fixed, replacement_diags =
    fixed_nonempty_bytes_of_operand declarations loc replacement "replacement"
  in
  let intrinsic_diags =
    validate_operand_intrinsics declarations loc search
    @ validate_operand_maps declarations loc search
    @ validate_operand_intrinsics declarations loc replacement
    @ validate_operand_maps declarations loc replacement
  in
  let width_diags =
    match (search_fixed, replacement_fixed) with
    | Some (search_width, _), Some (replacement_width, _)
      when search_width = replacement_width ->
        []
    | Some (search_width, _), Some (replacement_width, _) ->
        [
          inspect_static_diagnostic loc
            (Printf.sprintf
               "search has %d bytes but replacement has %d bytes; MIDNIGHT-ZKIR-V1 does not silently resize fixed-width INSPECT targets"
               search_width replacement_width);
        ]
    | _ -> []
  in
  let empty_static_diags =
    [ search_lit; replacement_lit ]
    |> List.filter_map (function
         | Some "" ->
             Some
               (inspect_static_diagnostic loc
                  "INSPECT REPLACING search and replacement must not be empty byte strings")
         | _ -> None)
  in
  let diagnostics =
    target_diags @ intrinsic_diags @ search_diags @ replacement_diags
    @ width_diags @ empty_static_diags
  in
  match (target_static, search_lit, replacement_lit, diagnostics) with
  | Some (_target_decl, haystack), Some search_lit, Some replacement_lit, [] ->
      let replaced =
        match replacing with
        | ReplacingAll ->
            replace_non_overlapping haystack search_lit replacement_lit
        | ReplacingFirst ->
            replace_non_overlapping ~first_only:true haystack search_lit
              replacement_lit
        | ReplacingLeading ->
            replace_leading haystack search_lit replacement_lit
      in
      let stmts, diags =
        lower_assignment env declarations loc (OpLiteral replaced)
          (OpIdentifier target) false
      in
      let source_private =
        operand_is_private env declarations (OpIdentifier target)
        || operand_is_private env declarations search
        || operand_is_private env declarations replacement
      in
      if source_private then
        mark_assignment_privacy env true
          (decl_of_operand declarations (OpIdentifier target));
      (stmts, diags)
  | _ -> (
      match (target_fixed, search_fixed, replacement_fixed, diagnostics) with
      | ( Some (_target_decl, target_width),
          Some (search_width, search_expr),
          Some (replacement_width, replacement_expr),
          [] ) ->
          let target_expr =
            expression_of_operand declarations (OpIdentifier target)
          in
          let replacement_prelude, source =
            runtime_inspect_replacement_statements env loc replacing
              target_expr target_width search_expr search_width
              replacement_expr replacement_width
          in
          let source_private =
            operand_is_private env declarations (OpIdentifier target)
            || operand_is_private env declarations search
            || operand_is_private env declarations replacement
          in
          let target_decl = decl_of_operand declarations (OpIdentifier target) in
          let assignment_diags =
            validate_assignment_kind loc target_decl (KindBytes (Some target_width))
            @ disclosure_diagnostics loc target_decl false
          in
          mark_assignment_privacy env source_private target_decl;
          ( replacement_prelude
            @ [
                Assign
                  {
                    target = target_expr;
                    source;
                    disclosure = false;
                    loc;
                  };
              ],
            assignment_diags )
      | _ -> ([], diagnostics))

let handler_diagnostics loc construct on_size_error not_on_size_error =
  match (on_size_error, not_on_size_error) with
  | None, None -> []
  | _ -> [ arithmetic_size_handler_diagnostic loc construct ]

let lower_compute_assignment env declarations loc
    (expr : arithmetic_expr node) target_name =
  let target = OpIdentifier target_name in
  let target_decl = decl_of_operand declarations target in
  let source_private = arithmetic_is_private env declarations expr in
  let source = guarded_arithmetic_expression env declarations expr in
  let source_static_int =
    if source_private then None
    else static_integer_of_arithmetic_now env declarations expr
  in
  let diagnostics =
    validate_arithmetic_intrinsics declarations expr
    @ validate_arithmetic_maps declarations expr
    @ source.diagnostics
    @ validate_arithmetic_kinds declarations loc expr
    @ validate_assignment_kind loc target_decl
        (kind_of_arithmetic_expr declarations expr)
    @ disclosure_diagnostics loc target_decl false
  in
  mark_assignment_privacy env source_private target_decl;
  if diagnostics = [] then
    install_static_integer_assignment_now env target_decl source_static_int;
  ( source.guards
    @ [
        Assign
          {
            target = expression_of_operand declarations target;
            source = source.expr;
            disclosure = false;
            loc;
          };
      ],
    diagnostics )

let lower_arithmetic_update env declarations loc operator
    (source_operand : operand node) target disclosure =
  let target_decl = decl_of_operand declarations target in
  let target_expr = expression_of_operand declarations target in
  let allow_dynamic_source = target_allows_dynamic_source declarations target in
  let source_expr =
    guarded_operand_expression ~allow_dynamic:allow_dynamic_source env
      declarations source_operand.loc source_operand.node
  in
  let target_kind = kind_of_operand declarations target in
  let source_kind = kind_of_operand declarations source_operand.node in
  let result_kind = arithmetic_result_kind target_kind source_kind in
  let source_private =
    operand_is_private env declarations source_operand.node
    || operand_is_private env declarations target
  in
  let source_static_int =
    if source_private then None
    else
      match
        ( static_integer_of_operand_now env declarations target,
          static_integer_of_operand_now env declarations source_operand.node,
          operator )
      with
      | Some target_value, Some source_value, "+" ->
          fold_int_arithmetic Add target_value source_value
      | Some target_value, Some source_value, "-" ->
          fold_int_arithmetic Subtract target_value source_value
      | _ -> None
  in
  let assignment_source =
    expression
      ~checked:
        (maybe_wrap_checked operator result_kind
           (Printf.sprintf "(%s %s %s)" target_expr.compact_checked operator
              source_expr.expr.compact_checked))
      (Printf.sprintf "%s %s %s" target_expr.source operator
         source_expr.expr.source)
      (Printf.sprintf "(%s %s %s)" target_expr.compact operator
         source_expr.expr.compact)
  in
  let diagnostics =
    validate_operand_intrinsics declarations source_operand.loc source_operand.node
    @ validate_operand_maps declarations source_operand.loc source_operand.node
    @ source_expr.diagnostics
    @ validate_operand_maps declarations loc target
    @ map_arithmetic_target_diagnostics declarations loc disclosure target
    @ validate_arithmetic_operand_kind loc target_kind
    @ validate_arithmetic_operand_kind loc source_kind
    @ validate_assignment_kind loc target_decl result_kind
    @ disclosure_diagnostics loc target_decl disclosure
  in
  match target with
  | OpArrayAccess (array_name, indices) -> (
      match find_decl declarations array_name with
      | Some { map_of = Some map_decl; storage = Ledger; compact_name; _ } -> (
          match indices with
          | [ key ] when diagnostics = [] ->
              let key_read =
                guarded_map_key_expression env declarations loc map_decl key
              in
              if key_read.diagnostics <> [] then ([], key_read.diagnostics)
              else
                let target_expr =
                  map_lookup_expression compact_name key_read.expr
                in
                let assignment_source =
                  expression
                    ~checked:
                      (maybe_wrap_checked operator result_kind
                         (Printf.sprintf "(%s %s %s)"
                            target_expr.compact_checked operator
                            source_expr.expr.compact_checked))
                    (Printf.sprintf "%s %s %s" target_expr.source operator
                       source_expr.expr.source)
                    (Printf.sprintf "(%s %s %s)" target_expr.compact operator
                       source_expr.expr.compact)
                in
                ( source_expr.guards
                  @ key_read.guards
                  @ [
                      MapInsert
                        {
                          map_name = compact_name;
                          key = key_read.expr;
                          value = assignment_source;
                          operation =
                            map_write_operation_of_arithmetic_operator operator;
                          disclosure;
                          loc;
                        };
                    ],
                  [] )
          | _ -> ([], diagnostics))
      | Some { map_of = Some _; _ } -> ([], diagnostics)
      | _ ->
          lower_static_occurs_arithmetic_update env declarations loc array_name
            indices operator source_operand source_expr source_private diagnostics)
  | OpQualifiedArray (field, record, indices) -> (
      match decl_of_operand declarations (OpQualifiedArray (field, record, indices)) with
      | Some decl -> (
          match find_occurs_binding_for_decl env decl with
          | Some binding ->
              lower_static_occurs_arithmetic_update_for_decl env declarations loc
                field decl binding indices operator source_operand source_expr
                source_private diagnostics
          | None ->
              ( [],
                diagnostics
                @ [
                    static_occurs_array_diagnostic loc field
                      "the target is not a local OCCURS table";
                  ] ))
      | None ->
          ( [],
            diagnostics
            @ [
                static_occurs_array_diagnostic loc field
                  "the qualified target is not a local OCCURS table";
              ] ))
  | _ ->
      mark_assignment_privacy env source_private target_decl;
      if diagnostics = [] then
        install_static_integer_assignment_now env target_decl source_static_int;
      ( source_expr.guards
        @ [
            Assign
              {
                target = target_expr;
                source = assignment_source;
                disclosure;
                loc;
              };
          ],
        diagnostics )

let lower_data_constr_call env declarations loc target using_params returning =
  let diagnostics =
    List.concat_map (validate_operand_intrinsics declarations loc) using_params
    @ List.concat_map (validate_operand_maps declarations loc) using_params
    @ data_constr_call_diagnostics loc target using_params returning
  in
  match returning with
  | Some returning when diagnostics = [] ->
      lower_assignment env declarations loc
        (OpFunctionCall (target, using_params))
        (OpIdentifier returning) false
  | _ -> ([], diagnostics)

let rec lower_statement env declarations conditions paragraphs active stmt =
  match stmt.node with
  | MoveStmt (src, target) ->
      lower_assignment env declarations stmt.loc src.node target false
  | MoveDisclosureStmt (src, target) ->
      lower_assignment env declarations stmt.loc src.node target true
  | IfStmt { condition; then_stmts; else_stmts } ->
      let condition_expr =
        guarded_condition_expression env declarations conditions condition
      in
      let condition_diags =
        validate_condition_intrinsics declarations condition
        @ validate_condition_maps declarations condition
        @ condition_expr.diagnostics
      in
      let condition_private =
        condition_is_private env declarations conditions condition
      in
      if condition_private then
        mark_private_assigned_by_private_control env declarations
          (statements_assigned_identifiers conditions then_stmts
          @ statements_assigned_identifiers conditions
              (Option.value else_stmts ~default:[]));
      let pre_branch = snapshot_env env in
      let then_body, then_diags =
        lower_statements env declarations conditions paragraphs active then_stmts
      in
      let then_snapshot = snapshot_env env in
      restore_env_snapshot env pre_branch;
      let else_body, else_diags =
        match else_stmts with
        | None -> ([], [])
        | Some stmts ->
            lower_statements env declarations conditions paragraphs active stmts
      in
      let else_snapshot =
        match else_stmts with None -> pre_branch | Some _ -> snapshot_env env
      in
      merge_env_snapshots env then_snapshot else_snapshot;
      let lowered =
        [
          If
            {
              condition = condition_expr.expr;
              then_body;
              else_body;
              loc = stmt.loc;
            };
        ]
      in
      ( condition_expr.guards @ lowered,
        condition_diags @ then_diags @ else_diags
        @ private_control_diagnostics declarations stmt.loc condition_private
            (then_body @ else_body) )
  | RejectTransactionStmt { reject_reason; reject_code } ->
      ([ Reject { code = reject_code; reason = reject_reason; loc = stmt.loc } ], [])
  | CallStmt c ->
      let compact_target =
        match c.call_target with
        | CallLiteral s -> compact_name_of_identifier s
        | CallIdentifier s -> compact_name_of_identifier s
      in
      let target =
        match c.call_target with CallLiteral s | CallIdentifier s -> s
      in
      let arg_diagnostics =
        List.concat_map (validate_operand_intrinsics declarations stmt.loc) c.using_params
        @ List.concat_map
            (validate_operand_maps declarations stmt.loc)
            c.using_params
      in
      if is_persistent_hash_name target then
        ([], arg_diagnostics @ [ persistent_hash_call_diagnostic stmt.loc ])
      else if
        is_get_local_witness_name target
        && c.returning = None && c.using_params <> []
      then
        ( [],
          arg_diagnostics @ [ witness_implicit_output_diagnostic stmt.loc target ]
        )
      else if data_constr_function_kind target <> None then
        lower_data_constr_call env declarations stmt.loc target c.using_params
          c.returning
      else
        let args =
          List.map
            (guarded_operand_expression env declarations stmt.loc)
            c.using_params
        in
        let returning =
          Option.map
            (fun id ->
              (* DEF-E-06: use the declaration's (possibly uniquified)
                 compact name — assign_unique_compact_names renames
                 duplicate-named declarations, so the raw source name can
                 drift from the emitted declaration. *)
              let compact =
                match find_decl declarations id with
                | Some d -> d.compact_name
                | None -> compact_name_of_identifier id
              in
              expression id compact)
            c.returning
        in
        let returning_diagnostics =
          match Option.bind c.returning (find_decl declarations) with
          | Some d when d.storage = Ledger ->
              [ witness_returning_disclosure_diagnostic stmt.loc d ]
          | _ -> []
        in
        Option.iter (mark_private env declarations) c.returning;
        ( List.concat_map (fun arg -> arg.guards) args
          @ [
              HostCall
              {
                target;
                compact_target;
                args = List.map (fun arg -> arg.expr) args;
                arg_types =
                  List.map (compact_type_of_operand declarations) c.using_params;
                returning;
                loc = stmt.loc;
              };
            ],
          arg_diagnostics @ List.concat_map (fun arg -> arg.diagnostics) args
          @ returning_diagnostics )
  | DisplayStmt op ->
      let message = guarded_operand_expression env declarations stmt.loc op in
      let diagnostics =
        if operand_is_private env declarations op then
          [ display_privacy_diagnostic stmt.loc op ]
        else []
      in
      ( message.guards @ [ Display { message = message.expr; loc = stmt.loc } ],
        [] )
      |> fun (stmts, diags) ->
      ( stmts,
        validate_operand_intrinsics declarations stmt.loc op
        @ validate_operand_maps declarations stmt.loc op
        @ message.diagnostics @ diagnostics @ diags )
  | ExitCircuitStmt -> ([ ExitCircuit stmt.loc ], [])
  | AcceptStmt -> ([ ExitCircuit stmt.loc ], [])
  | ContinueStmt -> ([], [])
  | RejectStmt _ -> ([], [ cardano_only_diagnostic stmt.loc "REJECT" ])
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      let assignments, assignment_diags =
        dest :: extra_dests
        |> List.map (lower_compute_assignment env declarations stmt.loc expr)
        |> List.split
      in
      ( List.concat assignments,
        List.concat assignment_diags
        @ handler_diagnostics stmt.loc "COMPUTE" on_size_error
            not_on_size_error )
  | AddStmt { source; dest; disclosure; on_size_error; not_on_size_error; _ } ->
      let stmts, diags =
        lower_arithmetic_update env declarations stmt.loc "+" source dest
          disclosure
      in
      ( stmts,
        diags
        @ handler_diagnostics stmt.loc "ADD" on_size_error not_on_size_error )
  | SubtractStmt { source; dest; disclosure; on_size_error; not_on_size_error; _ }
    ->
      let stmts, diags =
        lower_arithmetic_update env declarations stmt.loc "-" source dest
          disclosure
      in
      ( stmts,
        diags
        @ handler_diagnostics stmt.loc "SUBTRACT" on_size_error
            not_on_size_error )
  | SetStmt (SetIndex (id, value)) ->
      lower_assignment env declarations stmt.loc value (OpIdentifier id) false
  | SetStmt (SetCondition (id, bool_val)) ->
      lower_set_condition env declarations conditions stmt.loc id bool_val
  | PerformStmt perform ->
      lower_perform env declarations conditions paragraphs active stmt.loc perform
  | EvaluateStmt { expr; when_clauses; when_other } ->
      lower_evaluate env declarations conditions paragraphs active stmt.loc expr
        when_clauses when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      lower_evaluate_matching env declarations conditions paragraphs active
        stmt.loc scrutinee arms when_other
  | MoveCorresponding (src, dest, disclosure) ->
      lower_move_corresponding env declarations stmt.loc src dest disclosure
  | InspectStmt { target; tallying; for_what } ->
      lower_inspect_tallying env declarations stmt.loc target tallying for_what
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      lower_inspect_replacing env declarations stmt.loc target replacing search
        replacement
  | ValidateStmt _ -> ([], [ cardano_only_diagnostic stmt.loc "VALIDATE" ])
  | AssertStmt _ -> ([], [ cardano_only_diagnostic stmt.loc "ASSERT" ])
  | GobackStmt None -> ([ ExitCircuit stmt.loc ], [])
  | GobackStmt (Some value) ->
      let value_expr = guarded_operand_expression env declarations stmt.loc value in
      let privacy_diags =
        if operand_is_private env declarations value then
          [ returning_privacy_diagnostic stmt.loc value ]
        else []
      in
      let group_diags =
        match declarations_under_group_operand declarations value with
        | [] -> []
        | fields -> [ goback_returning_group_diagnostic stmt.loc value fields ]
      in
      ( value_expr.guards
        @ [
            Return
            {
              value = value_expr.expr;
              value_type = compact_type_of_operand declarations value;
              loc = stmt.loc;
            };
          ],
        validate_operand_intrinsics declarations stmt.loc value
        @ validate_operand_maps declarations stmt.loc value
        @ value_expr.diagnostics @ privacy_diags @ group_diags )
  | StringStmt string_stmt ->
      lower_string_statement env declarations stmt.loc string_stmt
  | UnstringStmt unstring_stmt ->
      lower_unstring_statement env declarations stmt.loc unstring_stmt
  | SearchStmt search_stmt ->
      lower_search_statement env declarations conditions paragraphs active stmt.loc
        search_stmt
  | ExitPerformStmt -> ([], [ exit_perform_outside_loop_diagnostic stmt.loc ])
  | ExitPerformCycleStmt -> ([], [ exit_perform_cycle_diagnostic stmt.loc ])

and lower_perform env declarations conditions paragraphs active loc = function
  | PerformParagraph name -> lower_perform_paragraph env declarations conditions paragraphs active loc name
  | PerformThru { from_para; to_para } ->
      let bodies, diags = paragraph_range paragraphs loc from_para to_para in
      let stmts, body_diags =
        lower_perform_bodies env declarations conditions paragraphs active loc bodies
      in
      (stmts, diags @ body_diags)
  | PerformVarying { varying; from; by; until; body } ->
      lower_perform_varying env declarations conditions paragraphs active loc
        varying from by until body
  | PerformUntil { until; body } ->
      lower_perform_until env declarations conditions paragraphs active loc until body
  | PerformVaryingMap { map_name; _ } ->
      ([], map_iteration_diagnostics declarations loc map_name)
  | PerformTimes { count = _; body = _ } ->
      (* Lane 44 r7 (G2): fixed-count loops are not supported on the
         Midnight target (no static unroller consumes them). *)
      ([], [ perform_times_diagnostic loc ])
  | PerformTestAfter _ ->
      (* Lane 44 r7 (G2): deferred-test loops are not supported on
         the Midnight target (the unrollers test before the body). *)
      ([], [ perform_test_after_diagnostic loc ])

and lower_perform_varying env declarations conditions paragraphs active loc varying from by until body =
  let initial_bindings = static_int_bindings_now env declarations in
  let static_diags =
    validate_operand_intrinsics declarations from.loc from.node
    @ validate_operand_maps declarations from.loc from.node
    @ validate_operand_intrinsics declarations by.loc by.node
    @ validate_operand_maps declarations by.loc by.node
    @ validate_condition_intrinsics declarations until
    @ validate_condition_maps declarations until
  in
  match
    perform_varying_values declarations conditions initial_bindings loc varying from by until
  with
  | PerformDiagnostics diags ->
      if
        List.exists
          (fun (diag : diagnostic) ->
            String.equal diag.code "MIDNIGHT-PERFORM-005")
          diags
      then ([], static_diags @ diags)
      else
        lower_dynamic_perform_varying env declarations conditions loc varying
          from by until body initial_bindings static_diags
  | PerformValues values ->
      let rec lower_values acc_stmts acc_diags bindings = function
        | [] -> (acc_stmts, acc_diags)
        | current :: rest -> (
            let iteration_bindings =
              set_int_binding bindings varying current
            in
            match
              plan_static_loop_body ~require_static_effects:false
                declarations conditions iteration_bindings body
            with
            | LoopBodyDiagnostics diags -> (acc_stmts, acc_diags @ diags)
            | LoopContinues (planned_body, next_bindings) ->
                let set_stmts, set_diags =
                  lower_assignment env declarations loc (OpInteger current)
                    (OpIdentifier varying) false
                in
                let body_stmts, body_diags =
                  lower_statements env declarations conditions paragraphs active
                    planned_body
                in
                let acc_stmts = acc_stmts @ set_stmts @ body_stmts in
                let acc_diags = acc_diags @ set_diags @ body_diags in
                lower_values acc_stmts acc_diags next_bindings rest
            | LoopExits (planned_body, _next_bindings) ->
                let set_stmts, set_diags =
                  lower_assignment env declarations loc (OpInteger current)
                    (OpIdentifier varying) false
                in
                let body_stmts, body_diags =
                  lower_statements env declarations conditions paragraphs active
                    planned_body
                in
                ( acc_stmts @ set_stmts @ body_stmts,
                  acc_diags @ set_diags @ body_diags ))
      in
      lower_values [] static_diags initial_bindings values

and lower_perform_until env declarations conditions paragraphs active loc until body =
  let initial_bindings = static_int_bindings_now env declarations in
  let static_diags =
    validate_condition_intrinsics declarations until
    @ validate_condition_maps declarations until
  in
  match perform_until_bodies declarations conditions initial_bindings loc until body with
  | PerformUntilDiagnostics diags ->
      if
        List.exists
          (fun (diag : diagnostic) ->
            String.equal diag.code "MIDNIGHT-PERFORM-007")
          diags
      then ([], static_diags @ diags)
      else
        lower_dynamic_perform_until env declarations conditions loc until body
          initial_bindings static_diags
  | PerformUntilBodies bodies ->
      bodies
      |> List.fold_left
           (fun (acc_stmts, acc_diags) planned_body ->
          let body_stmts, body_diags =
            lower_statements env declarations conditions paragraphs active
              planned_body
          in
          (acc_stmts @ body_stmts, acc_diags @ body_diags))
           ([], static_diags)

and lower_perform_paragraph env declarations conditions paragraphs active loc name =
  if paragraph_is_active active name then
    ([], [ perform_recursive_diagnostic loc name ])
  else
    match find_paragraph paragraphs name with
    | None -> ([], [ perform_missing_paragraph_diagnostic loc name ])
    | Some body ->
        lower_statements env declarations conditions paragraphs
          (body.paragraph_name :: active)
          body.paragraph_statements

and lower_perform_bodies env declarations conditions paragraphs active loc bodies =
  List.fold_left
    (fun (acc_stmts, acc_diags) body ->
      if paragraph_is_active active body.paragraph_name then
        ( acc_stmts,
          acc_diags @ [ perform_recursive_diagnostic loc body.paragraph_name ] )
      else
        let stmts, diags =
          lower_statements env declarations conditions paragraphs
            (body.paragraph_name :: active)
            body.paragraph_statements
        in
        (acc_stmts @ stmts, acc_diags @ diags))
    ([], []) bodies

and lower_evaluate env declarations conditions paragraphs active loc subject clauses when_other =
  match clauses with
  | [] -> (
      match when_other with
      | None -> ([], [])
      | Some stmts ->
          lower_statements env declarations conditions paragraphs active stmts)
  | (value, body) :: rest ->
      let condition_private =
        evaluate_value_is_private env declarations conditions subject value
      in
      if condition_private then
        mark_private_assigned_by_private_control env declarations
          (statements_assigned_identifiers conditions body
          @ evaluate_clause_assigned_identifiers conditions rest when_other);
      let condition_expr =
        guarded_evaluate_value_expression env declarations conditions subject
          value
      in
      let condition_diags = evaluate_value_diagnostics declarations value in
      let condition_diags =
        condition_diags @ condition_expr.diagnostics
      in
      let pre_branch = snapshot_env env in
      let then_body, then_diags =
        lower_statements env declarations conditions paragraphs active body
      in
      let then_snapshot = snapshot_env env in
      restore_env_snapshot env pre_branch;
      let else_body, else_diags =
        lower_evaluate env declarations conditions paragraphs active loc subject
          rest when_other
      in
      merge_env_snapshots env then_snapshot (snapshot_env env);
      let lowered =
        [
          If
            {
              condition = condition_expr.expr;
              then_body;
              else_body;
              loc;
            };
        ]
      in
      ( condition_expr.guards @ lowered,
        condition_diags @ then_diags @ else_diags
        @ private_control_diagnostics declarations loc condition_private
            (then_body @ else_body) )

and lower_evaluate_matching_binds env declarations loc scrutinee binds =
  binds
  |> List.mapi (fun index bind_name ->
       if String.equal bind_name "_" then ([], [])
       else
         let field_source =
           OpFunctionCall
             ( evaluate_matching_field_function declarations bind_name,
               [ OpIdentifier scrutinee; OpInteger index ] )
         in
         lower_assignment env declarations loc field_source
           (OpIdentifier bind_name) false)
  |> List.fold_left
       (fun (acc_stmts, acc_diags) (stmts, diags) ->
         (acc_stmts @ stmts, acc_diags @ diags))
       ([], [])

and lower_evaluate_matching env declarations conditions paragraphs active loc scrutinee
    arms when_other =
  match arms with
  | [] -> (
      match when_other with
      | None ->
          ( [
              Reject
                {
                  code = "EM-NO-MATCH";
                  reason = Some "EVALUATE MATCHING no arm matched";
                  loc;
                };
            ],
            [] )
      | Some stmts ->
          lower_statements env declarations conditions paragraphs active stmts)
  | arm :: rest ->
      let condition_private =
        operand_is_private env declarations (OpIdentifier scrutinee)
      in
      if condition_private then
        mark_private_assigned_by_private_control env declarations
          (evaluate_matching_assigned_identifiers conditions (arm :: rest)
             when_other);
      let pre_branch = snapshot_env env in
      let bind_stmts, bind_diags =
        lower_evaluate_matching_binds env declarations loc scrutinee arm.arm_binds
      in
      let body_stmts, body_diags =
        lower_statements env declarations conditions paragraphs active arm.arm_stmts
      in
      let then_snapshot = snapshot_env env in
      restore_env_snapshot env pre_branch;
      let else_body, else_diags =
        lower_evaluate_matching env declarations conditions paragraphs active loc
          scrutinee rest when_other
      in
      merge_env_snapshots env then_snapshot (snapshot_env env);
      let condition =
        expression
          (Printf.sprintf "EVALUATE MATCHING %s WHEN CONSTR %d" scrutinee
             arm.arm_tag)
          (Printf.sprintf "%s == %d"
             (compact_of_operand declarations
                (OpFunctionCall ("DATA-CONSTR-TAG", [ OpIdentifier scrutinee ])))
             arm.arm_tag)
      in
      let then_body = bind_stmts @ body_stmts in
      ( [
          If
            {
              condition;
              then_body;
              else_body;
              loc;
            };
        ],
        bind_diags @ body_diags @ else_diags
        @ private_control_diagnostics declarations loc condition_private
            (then_body @ else_body) )

and find_occurs_binding env table_name =
  let key = normalized_name table_name in
  env.occurs_bindings
  |> List.find_opt (fun binding ->
       String.equal (normalized_name binding.occurs_name) key)

and same_identifier a b = String.equal (normalized_name a) (normalized_name b)

and static_occurs_values env declarations table_name occurs_count =
  let rec loop index acc =
    if index > occurs_count then List.rev acc
    else
      let acc =
        match
          static_occurs_value_of_access env declarations table_name
            (OpInteger index)
        with
        | Some value -> (index, value) :: acc
        | None -> acc
      in
      loop (index + 1) acc
  in
  loop 1 []

and search_value_for_index ctx index = List.assoc_opt index ctx.search_values

and search_all_current_values_available ctx =
  let rec loop index =
    if index > ctx.search_occurs_count then true
    else
      match search_value_for_index ctx index with
      | Some _ -> loop (index + 1)
      | None -> false
  in
  loop 1

and search_index_supported ctx allow_current_index = function
  | [ OpIdentifier id ]
    when allow_current_index && same_identifier id ctx.search_index_name ->
      true
  | [ OpInteger n ] when n >= 1 && n <= ctx.search_occurs_count -> true
  | _ -> false

and search_current_index_used ctx = function
  | [ OpIdentifier id ] when same_identifier id ctx.search_index_name -> true
  | _ -> false

and search_replacement_value ctx allow_current_index = function
  | [ OpIdentifier id ]
    when allow_current_index && same_identifier id ctx.search_index_name ->
      ctx.search_current_value
  | [ OpInteger n ] when n >= 1 && n <= ctx.search_occurs_count ->
      search_value_for_index ctx n
  | _ -> None

and search_operand_value_diagnostics loc ctx allow_current_index = function
  | OpArrayAccess (name, indices) when same_identifier name ctx.search_table_name
    -> (
      match indices with
      | [ OpIdentifier id ]
        when allow_current_index && same_identifier id ctx.search_index_name ->
          if search_all_current_values_available ctx then []
          else
            [
              search_table_value_diagnostic loc ctx.search_table_name
                "not every occurrence has a static value for current-index lookup";
            ]
      | [ OpInteger n ] when n >= 1 && n <= ctx.search_occurs_count -> (
          match search_value_for_index ctx n with
          | Some _ -> []
          | None ->
              [
                search_table_value_diagnostic loc ctx.search_table_name
                  (Printf.sprintf "occurrence %d has no materialized value" n);
              ])
      | _ when search_current_index_used ctx indices ->
          [
            search_table_value_diagnostic loc ctx.search_table_name
              (Printf.sprintf
                 "%s(%s) is only valid in a matching WHEN branch"
                 ctx.search_table_name ctx.search_index_name);
          ]
      | _ when not (search_index_supported ctx allow_current_index indices) ->
          if search_all_current_values_available ctx then
            List.concat_map
              (search_operand_value_diagnostics loc ctx allow_current_index)
              indices
          else
            [
              search_table_value_diagnostic loc ctx.search_table_name
                "not every occurrence has a materialized value for dynamic lookup";
            ]
      | _ ->
          [
            search_table_value_diagnostic loc ctx.search_table_name
              "the table access has no materialized replacement value";
          ])
  | OpArrayAccess (_name, indices) ->
      List.concat_map
        (search_operand_value_diagnostics loc ctx allow_current_index)
        indices
  | OpQualifiedArray (_name, _record, indices) ->
      List.concat_map
        (search_operand_value_diagnostics loc ctx allow_current_index)
        indices
  | OpFunctionCall (_fname, args) ->
      List.concat_map
        (search_operand_value_diagnostics loc ctx allow_current_index)
        args
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      []

and search_arithmetic_value_diagnostics loc ctx allow_current_index expr =
  match expr.node with
  | AEOperand op -> search_operand_value_diagnostics loc ctx allow_current_index op
  | AEBinary (left, _op, right) ->
      search_arithmetic_value_diagnostics loc ctx allow_current_index left
      @ search_arithmetic_value_diagnostics loc ctx allow_current_index right
  | AELengthOf _ -> []

and search_condition_value_diagnostics ctx allow_current_index condition =
  match condition.node with
  | CondCompare (left, _op, right) ->
      search_arithmetic_value_diagnostics condition.loc ctx allow_current_index
        left
      @ search_arithmetic_value_diagnostics condition.loc ctx allow_current_index
          right
  | CondContainsOp (_, op) | CondIn (op, _) ->
      search_operand_value_diagnostics condition.loc ctx allow_current_index op
  | CondNot c -> search_condition_value_diagnostics ctx allow_current_index c
  | CondAnd (a, b) | CondOr (a, b) ->
      search_condition_value_diagnostics ctx allow_current_index a
      @ search_condition_value_diagnostics ctx allow_current_index b
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse ->
      []

and search_value_or_condition_value_diagnostics ctx allow_current_index value =
  match value.node with
  | ValueCond op ->
      search_operand_value_diagnostics value.loc ctx allow_current_index op
  | RangeCond (low, high) ->
      search_operand_value_diagnostics value.loc ctx allow_current_index low
      @ search_operand_value_diagnostics value.loc ctx allow_current_index high
  | Condition condition ->
      search_condition_value_diagnostics ctx allow_current_index condition

and search_statement_value_diagnostics ctx allow_current_index stmt =
  let recurse = search_statements_value_diagnostics ctx allow_current_index in
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      search_condition_value_diagnostics ctx allow_current_index condition
      @ recurse then_stmts
      @ Option.value
          (Option.map recurse else_stmts)
          ~default:[]
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.concat_map
        (fun (value, body) ->
          search_value_or_condition_value_diagnostics ctx allow_current_index
            value
          @ recurse body)
        when_clauses
      @ Option.value (Option.map recurse when_other) ~default:[]
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.concat_map
        (fun arm -> recurse arm.arm_stmts)
        arms
      @ Option.value (Option.map recurse when_other) ~default:[]
  | PerformStmt perform ->
      search_perform_value_diagnostics ctx allow_current_index perform
  | MoveStmt (source, target) | MoveDisclosureStmt (source, target) ->
      search_operand_value_diagnostics source.loc ctx allow_current_index
        source.node
      @ search_operand_value_diagnostics stmt.loc ctx allow_current_index target
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      search_operand_value_diagnostics source.loc ctx allow_current_index
        source.node
      @ search_operand_value_diagnostics stmt.loc ctx allow_current_index dest
      @ Option.value (Option.map recurse on_size_error) ~default:[]
      @ Option.value (Option.map recurse not_on_size_error) ~default:[]
  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      search_arithmetic_value_diagnostics expr.loc ctx allow_current_index expr
      @ Option.value (Option.map recurse on_size_error) ~default:[]
      @ Option.value (Option.map recurse not_on_size_error) ~default:[]
  | InspectReplacingStmt { search; replacement; _ } ->
      search_operand_value_diagnostics stmt.loc ctx allow_current_index search
      @ search_operand_value_diagnostics stmt.loc ctx allow_current_index
          replacement
  | DisplayStmt op | GobackStmt (Some op) ->
      search_operand_value_diagnostics stmt.loc ctx allow_current_index op
  | StringStmt { sources; _ } ->
      sources
      |> List.concat_map (fun (source, delimiter) ->
             search_operand_value_diagnostics stmt.loc ctx allow_current_index
               source
             @
             match delimiter with
             | None | Some DelimitedSize -> []
             | Some (DelimitedBy op) ->
                 search_operand_value_diagnostics stmt.loc ctx
                   allow_current_index op)
  | UnstringStmt { source; delimiters; _ } ->
      search_operand_value_diagnostics stmt.loc ctx allow_current_index source
      @ List.concat_map
          (search_operand_value_diagnostics stmt.loc ctx allow_current_index)
          delimiters
  | SetStmt (SetIndex (_id, value)) ->
      search_operand_value_diagnostics stmt.loc ctx allow_current_index value
  | SearchStmt search_stmt ->
      search_nested_search_value_diagnostics ctx allow_current_index search_stmt
  | CallStmt { using_params; _ } ->
      List.concat_map
        (search_operand_value_diagnostics stmt.loc ctx allow_current_index)
        using_params
  | MoveCorresponding _ | InspectStmt _ | ValidateStmt _ | AssertStmt _
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | GobackStmt None
  | SetStmt (SetCondition _) | ExitCircuitStmt | ExitPerformStmt
  | ExitPerformCycleStmt | ContinueStmt ->
      []

and search_statements_value_diagnostics ctx allow_current_index stmts =
  List.concat_map
    (search_statement_value_diagnostics ctx allow_current_index)
    stmts

and search_perform_value_diagnostics ctx allow_current_index = function
  | PerformParagraph _ | PerformThru _ -> []
  | PerformVarying { from; by; until; body; _ } ->
      search_operand_value_diagnostics from.loc ctx allow_current_index from.node
      @ search_operand_value_diagnostics by.loc ctx allow_current_index by.node
      @ search_condition_value_diagnostics ctx allow_current_index until
      @ search_statements_value_diagnostics ctx allow_current_index body
  | PerformUntil { until; body } ->
      search_condition_value_diagnostics ctx allow_current_index until
      @ search_statements_value_diagnostics ctx allow_current_index body
  | PerformVaryingMap { body; _ } ->
      search_statements_value_diagnostics ctx allow_current_index body
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G2): the count is a read like FROM/BY. *)
      search_operand_value_diagnostics count.loc ctx allow_current_index
        count.node
      @ search_statements_value_diagnostics ctx allow_current_index body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G2): the wrapper is transparent. *)
      match inner with
      | PerformVarying { from; by; until; body; _ } ->
          search_operand_value_diagnostics from.loc ctx allow_current_index
            from.node
          @ search_operand_value_diagnostics by.loc ctx allow_current_index
              by.node
          @ search_condition_value_diagnostics ctx allow_current_index until
          @ search_statements_value_diagnostics ctx allow_current_index body
      | PerformUntil { until; body } ->
          search_condition_value_diagnostics ctx allow_current_index until
          @ search_statements_value_diagnostics ctx allow_current_index body
      | PerformVaryingMap { body; _ } ->
          search_statements_value_diagnostics ctx allow_current_index body
      | PerformTimes { count; body } ->
          search_operand_value_diagnostics count.loc ctx allow_current_index
            count.node
          @ search_statements_value_diagnostics ctx allow_current_index body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> [])

and search_nested_search_value_diagnostics ctx allow_current_index = function
  | SearchBasic { at_end; when_clauses; _ } ->
      search_statements_value_diagnostics ctx false at_end
      @ List.concat_map
          (fun (condition, body) ->
            search_condition_value_diagnostics ctx allow_current_index
              condition
            @ search_statements_value_diagnostics ctx allow_current_index body)
          when_clauses
  | SearchAll { at_end; when_clause = condition, body; _ } ->
      search_statements_value_diagnostics ctx false at_end
      @ search_condition_value_diagnostics ctx allow_current_index condition
      @ search_statements_value_diagnostics ctx allow_current_index body

and replace_search_operand ctx allow_current_index op =
  match op with
  | OpArrayAccess (name, indices)
    when same_identifier name ctx.search_table_name
         && search_index_supported ctx allow_current_index indices -> (
      match search_replacement_value ctx allow_current_index indices with
      | Some value -> value
      | None -> op)
  | OpArrayAccess (name, indices) ->
      OpArrayAccess
        ( name,
          List.map (replace_search_operand ctx allow_current_index) indices )
  | OpQualifiedArray (field, record, indices) ->
      OpQualifiedArray
        ( field,
          record,
          List.map (replace_search_operand ctx allow_current_index) indices )
  | OpFunctionCall (fname, args) ->
      OpFunctionCall
        (fname, List.map (replace_search_operand ctx allow_current_index) args)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      op

and replace_search_operand_node ctx allow_current_index operand =
  { operand with node = replace_search_operand ctx allow_current_index operand.node }

and replace_search_arithmetic ctx allow_current_index expr =
  let node =
    match expr.node with
    | AEOperand op -> AEOperand (replace_search_operand ctx allow_current_index op)
    | AEBinary (left, op, right) ->
        AEBinary
          ( replace_search_arithmetic ctx allow_current_index left,
            op,
            replace_search_arithmetic ctx allow_current_index right )
    | AELengthOf _ as length -> length
  in
  { expr with node }

and replace_search_condition ctx allow_current_index condition =
  let node =
    match condition.node with
    | CondCompare (left, op, right) ->
        CondCompare
          ( replace_search_arithmetic ctx allow_current_index left,
            op,
            replace_search_arithmetic ctx allow_current_index right )
    | CondContainsOp (list, op) ->
        CondContainsOp (list, replace_search_operand ctx allow_current_index op)
    | CondIn (op, arr) ->
        CondIn (replace_search_operand ctx allow_current_index op, arr)
    | CondNot c -> CondNot (replace_search_condition ctx allow_current_index c)
    | CondAnd (a, b) ->
        CondAnd
          ( replace_search_condition ctx allow_current_index a,
            replace_search_condition ctx allow_current_index b )
    | CondOr (a, b) ->
        CondOr
          ( replace_search_condition ctx allow_current_index a,
            replace_search_condition ctx allow_current_index b )
    | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
      as cond ->
        cond
  in
  { condition with node }

and replace_search_value_or_condition ctx allow_current_index value =
  let node =
    match value.node with
    | ValueCond op -> ValueCond (replace_search_operand ctx allow_current_index op)
    | RangeCond (low, high) ->
        RangeCond
          ( replace_search_operand ctx allow_current_index low,
            replace_search_operand ctx allow_current_index high )
    | Condition condition ->
        Condition (replace_search_condition ctx allow_current_index condition)
  in
  { value with node }

and replace_search_statement ctx allow_current_index stmt =
  let recurse = replace_search_statements ctx allow_current_index in
  let node =
    match stmt.node with
    | IfStmt { condition; then_stmts; else_stmts } ->
        IfStmt
          {
            condition = replace_search_condition ctx allow_current_index condition;
            then_stmts = recurse then_stmts;
            else_stmts = Option.map recurse else_stmts;
          }
    | EvaluateStmt { expr; when_clauses; when_other } ->
        EvaluateStmt
          {
            expr;
            when_clauses =
              List.map
                (fun (value, body) ->
                  ( replace_search_value_or_condition ctx allow_current_index
                      value,
                    recurse body ))
                when_clauses;
            when_other = Option.map recurse when_other;
          }
    | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
        EvaluateMatchingStmt
          {
            scrutinee;
            arms =
              List.map
                (fun arm -> { arm with arm_stmts = recurse arm.arm_stmts })
                arms;
            when_other = Option.map recurse when_other;
          }
    | PerformStmt perform ->
        PerformStmt (replace_search_perform ctx allow_current_index perform)
    | MoveStmt (source, target) ->
        MoveStmt
          ( replace_search_operand_node ctx allow_current_index source,
            replace_search_operand ctx allow_current_index target )
    | MoveDisclosureStmt (source, target) ->
        MoveDisclosureStmt
          ( replace_search_operand_node ctx allow_current_index source,
            replace_search_operand ctx allow_current_index target )
    | AddStmt { source; dest; disclosure; on_size_error; not_on_size_error; rounded } ->
        AddStmt
          {
            source = replace_search_operand_node ctx allow_current_index source;
            dest = replace_search_operand ctx allow_current_index dest;
            disclosure;
            on_size_error = Option.map recurse on_size_error;
            not_on_size_error = Option.map recurse not_on_size_error;
            rounded;
          }
    | SubtractStmt { source; dest; disclosure; on_size_error; not_on_size_error; rounded }
      ->
        SubtractStmt
          {
            source = replace_search_operand_node ctx allow_current_index source;
            dest = replace_search_operand ctx allow_current_index dest;
            disclosure;
            on_size_error = Option.map recurse on_size_error;
            not_on_size_error = Option.map recurse not_on_size_error;
            rounded;
          }
    | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; dest_rounded; extra_rounded } ->
        ComputeStmt
          {
            dest;
            extra_dests;
            expr = replace_search_arithmetic ctx allow_current_index expr;
            on_size_error = Option.map recurse on_size_error;
            not_on_size_error = Option.map recurse not_on_size_error;
            dest_rounded;
            extra_rounded;
          }
    | InspectReplacingStmt { target; replacing; search; replacement } ->
        InspectReplacingStmt
          {
            target;
            replacing;
            search = replace_search_operand ctx allow_current_index search;
            replacement =
              replace_search_operand ctx allow_current_index replacement;
          }
    | DisplayStmt op ->
        DisplayStmt (replace_search_operand ctx allow_current_index op)
    | GobackStmt (Some op) ->
        GobackStmt (Some (replace_search_operand ctx allow_current_index op))
    | StringStmt string_stmt ->
        StringStmt
          {
            string_stmt with
            sources =
              List.map
                (fun (source, delimiter) ->
                  ( replace_search_operand ctx allow_current_index source,
                    match delimiter with
                    | None -> None
                    | Some DelimitedSize -> Some DelimitedSize
                    | Some (DelimitedBy op) ->
                        Some
                          (DelimitedBy
                             (replace_search_operand ctx allow_current_index op))
                    ))
                string_stmt.sources;
          }
    | UnstringStmt unstring_stmt ->
        UnstringStmt
          {
            unstring_stmt with
            source =
              replace_search_operand ctx allow_current_index unstring_stmt.source;
            delimiters =
              List.map
                (replace_search_operand ctx allow_current_index)
                unstring_stmt.delimiters;
          }
    | SetStmt (SetIndex (id, value)) ->
        SetStmt
          (SetIndex (id, replace_search_operand ctx allow_current_index value))
    | SearchStmt search_stmt ->
        SearchStmt (replace_nested_search ctx allow_current_index search_stmt)
    | CallStmt call_stmt ->
        CallStmt
          {
            call_stmt with
            using_params =
              List.map
                (replace_search_operand ctx allow_current_index)
                call_stmt.using_params;
          }
    | MoveCorresponding _ | InspectStmt _ | ValidateStmt _ | AssertStmt _
    | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | GobackStmt None
    | SetStmt (SetCondition _) | ExitCircuitStmt | ExitPerformStmt
    | ExitPerformCycleStmt | ContinueStmt
      as unchanged ->
        unchanged
  in
  { stmt with node }

and replace_search_statements ctx allow_current_index stmts =
  List.map (replace_search_statement ctx allow_current_index) stmts

and replace_search_perform ctx allow_current_index = function
  | PerformParagraph _ as perform -> perform
  | PerformThru _ as perform -> perform
  | PerformVarying { varying; from; by; until; body } ->
      PerformVarying
        {
          varying;
          from = replace_search_operand_node ctx allow_current_index from;
          by = replace_search_operand_node ctx allow_current_index by;
          until = replace_search_condition ctx allow_current_index until;
          body = replace_search_statements ctx allow_current_index body;
        }
  | PerformUntil { until; body } ->
      PerformUntil
        {
          until = replace_search_condition ctx allow_current_index until;
          body = replace_search_statements ctx allow_current_index body;
        }
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      PerformVaryingMap
        {
          key_var;
          value_var;
          map_name;
          body = replace_search_statements ctx allow_current_index body;
        }
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G2): the internal counter binds no source name,
         so only the count operand and the body rewrite. *)
      PerformTimes
        {
          count = replace_search_operand_node ctx allow_current_index count;
          body = replace_search_statements ctx allow_current_index body;
        }
  | PerformTestAfter inner ->
      (* Lane 44 r7 (G2): the wrapper is transparent. *)
      PerformTestAfter (replace_search_perform ctx allow_current_index inner)

and replace_nested_search ctx allow_current_index = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      SearchBasic
        {
          table_name;
          varying;
          at_end = replace_search_statements ctx false at_end;
          when_clauses =
            List.map
              (fun (condition, body) ->
                ( replace_search_condition ctx allow_current_index condition,
                  replace_search_statements ctx allow_current_index body ))
              when_clauses;
        }
  | SearchAll { table_name; at_end; when_clause = condition, body } ->
      SearchAll
        {
          table_name;
          at_end = replace_search_statements ctx false at_end;
          when_clause =
            ( replace_search_condition ctx allow_current_index condition,
              replace_search_statements ctx allow_current_index body );
        }

and lower_search_when_clauses env declarations conditions paragraphs active loc
    when_clauses continuation =
  match when_clauses with
  | [] -> continuation
  | (condition, body) :: rest ->
      let condition_expr =
        guarded_condition_expression env declarations conditions condition
      in
      let condition_diags =
        validate_condition_intrinsics declarations condition
        @ validate_condition_maps declarations condition
        @ condition_expr.diagnostics
      in
      let condition_private =
        condition_is_private env declarations conditions condition
      in
      (* Same snapshot/merge discipline as IF/EVALUATE/MATCHING: a MOVE
         inside a WHEN arm must not leak into the sibling/continuation
         lowering or resurrect post-SEARCH as a known constant. *)
      let pre_branch = snapshot_env env in
      let then_body, then_diags =
        lower_statements env declarations conditions paragraphs active body
      in
      let then_snapshot = snapshot_env env in
      restore_env_snapshot env pre_branch;
      let else_body, else_diags =
        lower_search_when_clauses env declarations conditions paragraphs active loc
          rest continuation
      in
      merge_env_snapshots env then_snapshot (snapshot_env env);
      let lowered =
        [
          If
            {
              condition = condition_expr.expr;
              then_body;
              else_body;
              loc;
            };
        ]
      in
      ( condition_expr.guards @ lowered,
        condition_diags @ then_diags @ else_diags
        @ private_control_diagnostics declarations loc condition_private
            (then_body @ else_body) )

and lower_search_unrolled env declarations conditions paragraphs active loc table_name
    varying when_clauses at_end =
  match find_occurs_binding env table_name with
  | None -> ([], [ search_occurs_diagnostic loc table_name ])
  | Some binding when binding.occurs_count <= 0 ->
      ([], [ search_occurs_diagnostic loc table_name ])
  | Some binding ->
      let index_name =
        match varying with
        | Some name -> name
        | None -> (
            match binding.occurs_indexed_by with
            | Some name -> name
            | None -> table_name ^ "-IDX")
      in
      let ctx =
        {
          search_table_name = table_name;
          search_index_name = index_name;
          search_occurs_count = binding.occurs_count;
          search_current_value = None;
          search_values =
            static_occurs_values env declarations table_name binding.occurs_count;
        }
      in
      let table_value_diags =
        search_statements_value_diagnostics ctx false at_end
        @ List.concat_map
            (fun (condition, body) ->
              search_condition_value_diagnostics ctx true condition
              @ search_statements_value_diagnostics ctx true body)
            when_clauses
      in
      if table_value_diags <> [] then ([], table_value_diags)
      else
        let at_end = replace_search_statements ctx false at_end in
      let rec build index =
        if index > binding.occurs_count then begin
          (* AT END runs only when no WHEN arm matched: its static
             effects join as unknown against the pre-AT-END state. *)
          let pre_at_end = snapshot_env env in
          let result =
            lower_statements env declarations conditions paragraphs active at_end
          in
          let post_at_end = snapshot_env env in
          merge_env_snapshots env post_at_end pre_at_end;
          result
        end else
          let branch_ctx =
            {
              ctx with
              search_current_value = search_value_for_index ctx index;
            }
          in
          let branch_when_clauses =
            when_clauses
            |> List.map (fun (condition, body) ->
                   ( replace_search_condition branch_ctx true condition,
                     replace_search_statements branch_ctx true body ))
          in
          (* The continuation (later indices) is lowered first; isolate
             its static effects and join them as may-run against the
             pre-index state and the current arm's effects. *)
          let pre_index = snapshot_env env in
          let continuation = build (index + 1) in
          let continuation_snapshot = snapshot_env env in
          restore_env_snapshot env pre_index;
          let index_stmts, index_diags =
            lower_assignment env declarations loc (OpInteger index)
              (OpIdentifier index_name) false
          in
          let test_stmts, test_diags =
            lower_search_when_clauses env declarations conditions paragraphs active
              loc branch_when_clauses continuation
          in
          let post_arm_snapshot = snapshot_env env in
          merge_env_snapshots env continuation_snapshot post_arm_snapshot;
          (index_stmts @ test_stmts, index_diags @ test_diags)
      in
      build 1

and lower_search_statement env declarations conditions paragraphs active loc = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      lower_search_unrolled env declarations conditions paragraphs active loc
        table_name varying when_clauses at_end
  | SearchAll { table_name; at_end; when_clause } ->
      lower_search_unrolled env declarations conditions paragraphs active loc
        table_name None [ when_clause ] at_end

and lower_statements env declarations conditions paragraphs active stmts =
  match stmts with
  | [] -> ([], [])
  | stmt :: rest ->
      let empty_exit_locs =
        private_controlled_empty_exit_continuation_locs env declarations
          conditions paragraphs active stmt
      in
      let internal_public_locs =
        private_controlled_empty_exit_internal_public_locs env declarations
          conditions paragraphs active stmt
      in
      let stmt_stmts, stmt_diags =
        lower_statement env declarations conditions paragraphs active stmt
      in
      let rest_stmts, rest_diags =
        lower_statements env declarations conditions paragraphs active rest
      in
      let continuation_diags =
        let caller_continuation_locs =
          if
            empty_exit_locs <> []
            && List.exists
                 (statement_has_public_boundary_effect declarations)
                 rest_stmts
          then
            empty_exit_locs
          else []
        in
        internal_public_locs @ caller_continuation_locs
        |> unique_locs
        |> List.map private_control_public_boundary_diagnostic
      in
      (stmt_stmts @ rest_stmts, stmt_diags @ continuation_diags @ rest_diags)

let missing_entry_argument_diagnostic loc entry_name name =
  diagnostic Error loc "MIDNIGHT-ENTRY-ARG-001"
    (Printf.sprintf
       "ENTRY-POINT %s USING argument %s was not found in LINKAGE SECTION."
       entry_name name)

let entry_argument_storage_diagnostic loc entry_name (decl : declaration) =
  diagnostic Error loc "MIDNIGHT-ENTRY-ARG-002"
    (Printf.sprintf
       "ENTRY-POINT %s USING argument %s must be declared in LINKAGE SECTION; it is %s storage."
       entry_name decl.source_name (storage_to_string decl.storage))

type return_summary = {
  value_returns : (string * loc) list;
  empty_returns : loc list;
  guaranteed_terminal : bool;
}

let empty_return_summary =
  { value_returns = []; empty_returns = []; guaranteed_terminal = false }

let merge_return_summaries summaries guaranteed_terminal =
  {
    value_returns =
      List.concat_map (fun s -> s.value_returns) summaries;
    empty_returns = List.concat_map (fun s -> s.empty_returns) summaries;
    guaranteed_terminal;
  }

let rec summarize_statement_returns = function
  | Return { value_type; loc; _ } ->
      { value_returns = [ (value_type, loc) ]; empty_returns = []; guaranteed_terminal = true }
  | ExitCircuit loc ->
      { value_returns = []; empty_returns = [ loc ]; guaranteed_terminal = true }
  | If { then_body; else_body; _ } ->
      let then_summary = summarize_body_returns then_body in
      let else_summary = summarize_body_returns else_body in
      merge_return_summaries [ then_summary; else_summary ]
        (then_summary.guaranteed_terminal && else_summary.guaranteed_terminal)
  | Reject _ -> { empty_return_summary with guaranteed_terminal = true }
  | Assign _ | MapInsert _ | HostCall _ | Display _ ->
      empty_return_summary

and summarize_body_returns body =
  let summaries = List.map summarize_statement_returns body in
  let guaranteed_terminal =
    List.exists (fun summary -> summary.guaranteed_terminal) summaries
  in
  merge_return_summaries summaries guaranteed_terminal

let return_type_for_body loc body =
  let summary = summarize_body_returns body in
  match summary.value_returns with
  | [] -> ("[]", [])
  | (expected, _first_loc) :: rest ->
      let type_diags =
        rest
        |> List.filter_map (fun (actual, actual_loc) ->
             if String.equal expected actual then None
             else Some (goback_return_type_diagnostic actual_loc expected actual))
      in
      let empty_diags =
        summary.empty_returns
        |> List.map (fun empty_loc -> goback_empty_exit_diagnostic empty_loc expected)
      in
      let fallthrough_diags =
        if summary.guaranteed_terminal then []
        else [ goback_returning_diagnostic loc ]
      in
      (expected, type_diags @ empty_diags @ fallthrough_diags)

let lookup_entry_argument declarations loc entry_name name =
  match find_decl declarations name with
  | Some d when d.storage = Linkage -> (d, [])
  | Some d -> (d, [ entry_argument_storage_diagnostic loc entry_name d ])
  | None ->
      ( {
          source_name = name;
          compact_name = compact_name_of_identifier name;
          group_path = [];
          storage = Linkage;
          value_type = { picture = None; usage = None; compact_type = "Field" };
          map_of = None;
          occurs = None;
          value = None;
          loc;
        },
        [ missing_entry_argument_diagnostic loc entry_name name ] )

let lower_entry declarations conditions paragraphs occurs_bindings entry =
  let env = create_privacy_env declarations occurs_bindings in
  let body, diagnostics =
    lower_statements env declarations conditions paragraphs []
      (List.concat entry.node.entry_sentences)
  in
  let return_type, return_diagnostics = return_type_for_body entry.loc body in
  let public_args, arg_diagnostics =
    entry.node.entry_using
    |> List.map (lookup_entry_argument declarations entry.loc entry.node.entry_name)
    |> List.split
  in
  ( {
      source_name = entry.node.entry_name;
      compact_name = compact_name_of_identifier entry.node.entry_name;
      public_args;
      return_type;
      body;
      loc = entry.loc;
    },
    List.rev !(env.loop_temps),
    List.concat arg_diagnostics @ diagnostics @ return_diagnostics )

let type_of_expression declarations expr =
  match find_decl_by_compact declarations expr.compact with
  | Some d -> d.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when String.length compact > 0 && compact.[0] = '"' -> "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let rec host_calls_of_statement = function
  | HostCall { target; compact_target; args; arg_types; returning; loc } ->
      [ (target, compact_target, args, arg_types, returning, loc) ]
  | If { then_body; else_body; _ } ->
      List.concat_map host_calls_of_statement then_body
      @ List.concat_map host_calls_of_statement else_body
  | Assign _ | MapInsert _ | Reject _ | Display _ | Return _ | ExitCircuit _ -> []

let validate_witness_signatures declarations circuits =
  let seen = Hashtbl.create 16 in
  circuits
  |> List.concat_map (fun c -> List.concat_map host_calls_of_statement c.body)
  |> List.filter_map
       (fun (target, compact_target, _args, arg_types, returning, loc) ->
         let return_type =
           match returning with
           | Some r -> type_of_expression declarations r
           | None -> "[]"
         in
         let signature = (arg_types, return_type) in
         match Hashtbl.find_opt seen compact_target with
         | None ->
             Hashtbl.add seen compact_target signature;
             None
         | Some previous when previous = signature -> None
         | Some (previous_args, previous_return) ->
             Some
               (diagnostic Error loc "MIDNIGHT-WITNESS-001"
                  (Printf.sprintf
                     "Witness callback %s is called with incompatible signatures: previously (%s): %s, now (%s): %s."
                     target
                     (String.concat ", " previous_args)
                     previous_return
                     (String.concat ", " arg_types)
                     return_type)))

(* MZK-O S1/S4/S5: fail-closed rejection of undeclared references.

   compact_of_operand / compact_of_condition silently guess a Compact name
   for undeclared identifiers; downstream the plan cannot resolve the guess
   and the draft/wire/encoder chain degrades to generic
   draft.expr.unsupported.* fallbacks with exit 0. V1 rejects every
   reference position that has no declaration and no dedicated diagnostic:
   - S1: data operands in any value position (including assignment targets,
     indices, call args, evaluate subjects, returning ids). Value positions
     require DATA declarations: a level-88 name used as a value cannot
     resolve either.
   - S4: condition-name positions (IF/WHEN/EVALUATE conditions, SET
     condition-names). The lowerer accepts a level-88 condition OR a
     declared data item (boolean truthiness) here, so the check accepts
     either namespace and rejects only names in neither.
   - S5: LENGTH OF identifiers (data namespace).
   Positions with dedicated undeclared diagnostics (ENTRY USING, STRING /
   UNSTRING / INSPECT targets and needles, SEARCH tables, MOVE
   CORRESPONDING groups, PERFORM paragraphs, VALIDATE/ASSERT bodies) are
   intentionally skipped here. SEARCH index names and map-iteration binds
   are scoped, not references. *)

let undeclared_reference_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-UNDECLARED-001"
    (Printf.sprintf
       "Reference %s is not declared in DATA DIVISION. MIDNIGHT-ZKIR-V1 does \
        not guess undeclared names: declare it or fix the spelling."
       name)

let undeclared_condition_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-UNDECLARED-001"
    (Printf.sprintf
       "Condition-name %s is neither a declared level-88 condition nor a \
        declared data item. MIDNIGHT-ZKIR-V1 does not guess undeclared \
        names: declare it or fix the spelling."
       name)

let undeclared_condition_as_value_diagnostic loc name =
  diagnostic Error loc "MIDNIGHT-UNDECLARED-001"
    (Printf.sprintf
       "Reference %s names a level-88 condition, which cannot be read or \
        assigned as a data item. Use it in a condition or SET it."
       name)

let bound_mem bound name =
  List.exists (fun bound_name -> same_identifier bound_name name) bound

let undeclared_data_id_diagnostics declarations conditions loc name =
  match find_decl declarations name with
  | Some _ -> []
  | None -> (
      match find_condition conditions name with
      | Some _ -> [ undeclared_condition_as_value_diagnostic loc name ]
      | None -> [ undeclared_reference_diagnostic loc name ])

let undeclared_condition_id_diagnostics ~declarations ~conditions ~bound loc
    name =
  if bound_mem bound name then []
  else
    match find_condition conditions name with
    | Some _ -> []
    | None -> (
        match find_decl declarations name with
        | Some _ -> []
        | None -> [ undeclared_condition_diagnostic loc name ])

let rec undeclared_operand_diagnostics ~declarations ~conditions ~bound loc =
  function
  | OpIdentifier id
    when (not (figurative_low_values_identifier id))
         && not (bound_mem bound id) -> (
      match decl_of_operand declarations (OpIdentifier id) with
      | Some _ -> []
      | None -> (
          match find_condition conditions id with
          | Some _ -> [ undeclared_condition_as_value_diagnostic loc id ]
          | None -> [ undeclared_reference_diagnostic loc id ]))
  | OpIdentifier _ -> []
  | (OpQualified _ | OpQualifiedMulti _ | OpArrayAccess _ | OpQualifiedArray _)
    as op ->
      let base_diags =
        match decl_of_operand declarations op with
        | Some _ -> []
        | None ->
            [
              undeclared_reference_diagnostic loc
                (Cabol_common.Ast_pp.show_operand op);
            ]
      in
      let index_diags =
        match op with
        | OpArrayAccess (_, indices) | OpQualifiedArray (_, _, indices) ->
            List.concat_map
              (undeclared_operand_diagnostics ~declarations ~conditions ~bound
                 loc)
              indices
        | _ -> []
      in
      base_diags @ index_diags
  | OpFunctionCall (_fname, args) ->
      List.concat_map
        (undeclared_operand_diagnostics ~declarations ~conditions ~bound loc)
        args
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> []

let rec undeclared_arithmetic_diagnostics ~declarations ~conditions ~bound
    expr =
  match expr.node with
  | AEOperand op ->
      undeclared_operand_diagnostics ~declarations ~conditions ~bound expr.loc
        op
  | AEBinary (left, _op, right) ->
      undeclared_arithmetic_diagnostics ~declarations ~conditions ~bound left
      @ undeclared_arithmetic_diagnostics ~declarations ~conditions ~bound
          right
  | AELengthOf id ->
      if bound_mem bound id then []
      else undeclared_data_id_diagnostics declarations conditions expr.loc id

let rec undeclared_condition_diagnostics ~declarations ~conditions ~bound
    condition =
  let operand_here =
    undeclared_operand_diagnostics ~declarations ~conditions ~bound
  in
  let arithmetic_here = undeclared_arithmetic_diagnostics ~declarations ~conditions ~bound in
  let condition_id_here =
    undeclared_condition_id_diagnostics ~declarations ~conditions ~bound
  in
  let data_id_here = undeclared_data_id_diagnostics declarations conditions in
  match condition.node with
  | CondCompare (left, _op, right) ->
      arithmetic_here left @ arithmetic_here right
  | CondIdentifier (id, _var) -> condition_id_here condition.loc id
  | CondQualified (cond_name, _field, _record) ->
      condition_id_here condition.loc cond_name
  | CondContains (list, item) ->
      data_id_here condition.loc list @ data_id_here condition.loc item
  | CondContainsOp (list, op) ->
      data_id_here condition.loc list @ operand_here condition.loc op
  | CondIn (op, arr) ->
      operand_here condition.loc op @ data_id_here condition.loc arr
  | CondNot c ->
      undeclared_condition_diagnostics ~declarations ~conditions ~bound c
  | CondAnd (a, b) | CondOr (a, b) ->
      undeclared_condition_diagnostics ~declarations ~conditions ~bound a
      @ undeclared_condition_diagnostics ~declarations ~conditions ~bound b
  | CondTrue | CondFalse -> []

let undeclared_value_or_condition_diagnostics ~declarations ~conditions ~bound
    value =
  let operand_here =
    undeclared_operand_diagnostics ~declarations ~conditions ~bound
  in
  match value.node with
  | ValueCond op -> operand_here value.loc op
  | RangeCond (low, high) ->
      operand_here value.loc low @ operand_here value.loc high
  | Condition condition ->
      undeclared_condition_diagnostics ~declarations ~conditions ~bound
        condition

let rec undeclared_statements_diagnostics ~declarations ~conditions ~occurs
    ~bound stmts =
  List.concat_map
    (undeclared_statement_diagnostics ~declarations ~conditions ~occurs
       ~bound)
    stmts

and undeclared_statement_diagnostics ~declarations ~conditions ~occurs ~bound
    stmt =
  let recurse = undeclared_statements_diagnostics ~declarations ~conditions ~occurs in
  let recurse_opt = function
    | None -> []
    | Some stmts -> recurse ~bound stmts
  in
  let operand_here =
    undeclared_operand_diagnostics ~declarations ~conditions ~bound
  in
  let condition_here =
    undeclared_condition_diagnostics ~declarations ~conditions ~bound
  in
  let data_id_here = undeclared_data_id_diagnostics declarations conditions in
  let condition_id_here =
    undeclared_condition_id_diagnostics ~declarations ~conditions ~bound
  in
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      condition_here condition
      @ recurse ~bound then_stmts
      @ recurse_opt else_stmts
  | EvaluateStmt { expr; when_clauses; when_other; _ } ->
      operand_here stmt.loc (evaluate_subject_operand expr)
      @ List.concat_map
          (fun (value, body) ->
            undeclared_value_or_condition_diagnostics ~declarations
              ~conditions ~bound value
            @ recurse ~bound body)
          when_clauses
      @ recurse_opt when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other; _ } ->
      data_id_here stmt.loc scrutinee
      @ List.concat_map
          (fun arm ->
            List.concat_map
              (fun bind ->
                if String.equal bind "_" then []
                else data_id_here stmt.loc bind)
              arm.arm_binds
            @ recurse ~bound arm.arm_stmts)
          arms
      @ recurse_opt when_other
  | PerformStmt perform ->
      undeclared_perform_diagnostics ~declarations ~conditions ~occurs ~bound
        stmt.loc perform
  | MoveStmt (source, target) | MoveDisclosureStmt (source, target) ->
      operand_here source.loc source.node @ operand_here stmt.loc target
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      operand_here source.loc source.node
      @ operand_here stmt.loc dest
      @ recurse_opt on_size_error
      @ recurse_opt not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      List.concat_map (data_id_here stmt.loc) (dest :: extra_dests)
      @ undeclared_arithmetic_diagnostics ~declarations ~conditions ~bound expr
      @ recurse_opt on_size_error
      @ recurse_opt not_on_size_error
  | InspectStmt _ -> []
  | InspectReplacingStmt { search; replacement; _ } ->
      operand_here stmt.loc search @ operand_here stmt.loc replacement
  | DisplayStmt op | GobackStmt (Some op) -> operand_here stmt.loc op
  | StringStmt { sources; _ } ->
      List.concat_map
        (fun (source, delimiter) ->
          operand_here stmt.loc source
          @
          match delimiter with
          | None | Some DelimitedSize -> []
          | Some (DelimitedBy op) -> operand_here stmt.loc op)
        sources
  | UnstringStmt { source; delimiters; _ } ->
      operand_here stmt.loc source
      @ List.concat_map (operand_here stmt.loc) delimiters
  | SetStmt (SetIndex (id, value)) ->
      data_id_here stmt.loc id @ operand_here stmt.loc value
  | SetStmt (SetCondition (id, _bool_val)) ->
      condition_id_here stmt.loc id
  | SearchStmt search ->
      undeclared_search_diagnostics ~declarations ~conditions ~occurs ~bound
        search
  | CallStmt { using_params; returning; _ } ->
      List.concat_map (operand_here stmt.loc) using_params
      @
      (match returning with
      | None -> []
      | Some id -> data_id_here stmt.loc id)
  | MoveCorresponding _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | RejectTransactionStmt _ | AcceptStmt | GobackStmt None | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      []

and undeclared_perform_diagnostics ~declarations ~conditions ~occurs ~bound loc
    = function
  | PerformParagraph _ | PerformThru _ -> []
  | PerformVarying { varying; from; by; until; body } ->
      undeclared_data_id_diagnostics declarations conditions loc varying
      @ undeclared_operand_diagnostics ~declarations ~conditions ~bound
          from.loc from.node
      @ undeclared_operand_diagnostics ~declarations ~conditions ~bound by.loc
          by.node
      @ undeclared_condition_diagnostics ~declarations ~conditions ~bound until
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound body
  | PerformUntil { until; body } ->
      undeclared_condition_diagnostics ~declarations ~conditions ~bound until
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound body
  | PerformVaryingMap { key_var; value_var; body; _ } ->
      let bound = key_var :: value_var :: bound in
      undeclared_statements_diagnostics ~declarations ~conditions ~occurs
        ~bound body
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G2): the count is a read like FROM/BY. *)
      undeclared_operand_diagnostics ~declarations ~conditions ~bound
        count.loc count.node
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G2): the wrapper is transparent. *)
      match inner with
      | PerformVarying { varying; from; by; until; body } ->
          undeclared_data_id_diagnostics declarations conditions loc varying
          @ undeclared_operand_diagnostics ~declarations ~conditions ~bound
              from.loc from.node
          @ undeclared_operand_diagnostics ~declarations ~conditions ~bound
              by.loc by.node
          @ undeclared_condition_diagnostics ~declarations ~conditions ~bound
              until
          @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
              ~bound body
      | PerformUntil { until; body } ->
          undeclared_condition_diagnostics ~declarations ~conditions ~bound
            until
          @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
              ~bound body
      | PerformVaryingMap { key_var; value_var; body; _ } ->
          let bound = key_var :: value_var :: bound in
          undeclared_statements_diagnostics ~declarations ~conditions ~occurs
            ~bound body
      | PerformTimes { count; body } ->
          undeclared_operand_diagnostics ~declarations ~conditions ~bound
            count.loc count.node
          @ undeclared_statements_diagnostics ~declarations ~conditions
              ~occurs ~bound body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> [])

and undeclared_search_diagnostics ~declarations ~conditions ~occurs ~bound =
  function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      let body_bound =
        match index_name_for_search occurs table_name varying with
        | Some index_name -> index_name :: bound
        | None -> bound
      in
      List.concat_map
        (fun (condition, body) ->
          undeclared_condition_diagnostics ~declarations ~conditions
            ~bound:body_bound condition
          @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
              ~bound:body_bound body)
        when_clauses
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound at_end
  | SearchAll { table_name; at_end; when_clause = condition, body } ->
      let body_bound =
        match index_name_for_search occurs table_name None with
        | Some index_name -> index_name :: bound
        | None -> bound
      in
      undeclared_condition_diagnostics ~declarations ~conditions
        ~bound:body_bound condition
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound:body_bound body
      @ undeclared_statements_diagnostics ~declarations ~conditions ~occurs
          ~bound at_end

let validate_program_declared_references program declarations conditions
    occurs_bindings =
  let entries =
    program.procedure.node.entry_points
    |> List.concat_map (fun entry -> List.concat entry.node.entry_sentences)
  in
  let paragraphs =
    program.procedure.node.paragraphs
    |> List.concat_map (fun paragraph ->
           List.concat paragraph.node.sentences)
  in
  undeclared_statements_diagnostics ~declarations ~conditions
    ~occurs:occurs_bindings ~bound:[] (entries @ paragraphs)

(* Check the data, entrypoint, and callback namespaces independently. Group
   qualification already disambiguates repeated field names; refuse collisions
   that remain after it. Repeated calls to one source callback are valid. *)
let validate_compact_names (declarations : declaration list)
    (circuits : circuit list) =
  let seen = Hashtbl.create 32 in
  let check ~repeatable role source compact loc =
    let identity = (role, normalized_name source) in
    match Hashtbl.find_opt seen compact with
    | None ->
        Hashtbl.add seen compact identity;
        None
    | Some previous when repeatable && previous = identity -> None
    | Some (previous_role, previous_source) ->
        Some
          (diagnostic Error loc "MIDNIGHT-NAME-001"
             (Printf.sprintf
                "%s %s and %s %s emit the same Compact name %s. Rename one source identifier."
                previous_role previous_source role source compact))
  in
  let declaration_errors =
    declarations
    |> List.filter_map (fun (d : declaration) ->
           check ~repeatable:false "Data item" d.source_name d.compact_name d.loc)
  in
  Hashtbl.clear seen;
  let circuit_errors =
    circuits
    |> List.filter_map (fun (c : circuit) ->
           check ~repeatable:false "Entry-point" c.source_name c.compact_name c.loc)
  in
  Hashtbl.clear seen;
  let witness_errors =
    circuits
    |> List.concat_map (fun c -> List.concat_map host_calls_of_statement c.body)
    |> List.filter_map (fun (source, compact, _, _, _, loc) ->
           check ~repeatable:true "Witness callback" source compact loc)
  in
  declaration_errors @ circuit_errors @ witness_errors

let lower_program program =
  let declarations, conditions = collect_program_declarations program in
  let occurs_bindings = collect_occurs_bindings program in
  let search_index_values =
    collect_synthetic_search_indexes program occurs_bindings
  in
  let paragraphs = collect_paragraph_bodies program.procedure.node.paragraphs in
  let circuits, loop_temp_values, diagnostics =
    program.procedure.node.entry_points
    |> List.map (lower_entry declarations conditions paragraphs occurs_bindings)
    |> List.fold_left
         (fun (circuits, temps, diags) (circuit, entry_temps, entry_diags) ->
           (circuit :: circuits, entry_temps :: temps, entry_diags :: diags))
         ([], [], [])
    |> fun (circuits, temps, diags) ->
      (List.rev circuits, List.concat (List.rev temps), List.rev diags)
  in
  let synthetic_values = search_index_values @ loop_temp_values in
  let diagnostics =
    validate_compact_names declarations circuits
    @ validate_declaration_initializers declarations
    @ validate_declaration_types declarations
    @ validate_map_declarations declarations
    @ validate_declaration_numeric_width declarations
    @ validate_declaration_picture_width declarations
    @ validate_witness_signatures declarations circuits
    @ validate_program_declared_references program declarations conditions
        occurs_bindings
    @ List.concat diagnostics
  in
  {
    contract_name = program.identification.node.contract_id;
    compact_name = compact_name_of_identifier program.identification.node.contract_id;
    declarations;
    synthetic_values;
    conditions;
    circuits;
    diagnostics;
  }

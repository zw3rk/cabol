(* OCaml JSON→bzkir serializer for official Midnight ZKIR.

   Implements upstream [IrSource::load] + [IrSource::serialize_to_tagged]
   (midnight-ledger `zkir/src/ir.rs` at the pinned tree
   b3551952593f44e82308ca4802bfb849453ea199 — the selected external
   contract, see Official_external_contract), i.e. the exact semantics of
   `@midnight-ntwrk/zkir-v2` [jsonIrToBinary] on the deployed line.

   Binary format (midnight-serialize `serialize` crate):
   - tagged envelope: "midnight:" ^ tag ^ ":" then payload
     (serializable.rs `tagged_serialize`).
   - v2 minor 0 → old shape, tag "ir-source[v2]":
     num_inputs:u32, do_communications_commitment:bool,
     instructions:Vec — no version byte (ir.rs `OldIrSource`,
     `serialize_to_tagged`).
   - v2 minor 1 → new shape, tag "ir-source[v2-generic]":
     version:u8 (=1), then the same three fields (ir.rs `IrSource`).
   - v3 (major 3, minor 0) → tag "ir-source[v3-generic]":
     version:u8 (=0 for IrMinorVersion::V0), inputs:Vec<TypedIdentifier>,
     outputs:Vec<IrType>, do_communications_commitment:bool,
     instructions:Arc<Vec<Instruction>> (zkir-v3/src/ir.rs `IrSource`).
   - structs: fields concatenated in declaration order; enums: u8
     0-based discriminant + fields in order (serialize-macros).
   - u32/u64/u128: SCALE-compact (util.rs `via_scale`/`ScaleBigInt`);
     u8: one raw byte; bool: one byte 0/1; Vec: u32-SCALE length +
     elements; Option: 0x00 | 0x01 + payload.
   - Fr (load_imm): SCALE-compact of the 32-byte LE repr
     (transient-crypto curve.rs `field_serialize!`).
   - Alignment (persistent_hash): flagged-int FAB encoding
     (base-crypto fab/serialize.rs + encoding.rs).

   Anything outside the supported subset fails closed with a stable
   machine code (see the .mli); the serializer never emits partial or
   guessed bytes. *)

type error = { code : string; detail : string }

exception Fail of error

let fail code detail = raise (Fail { code; detail })

let error_to_string err = err.code ^ ":" ^ err.detail

(* ------------------------------------------------------------------ *)
(* JSON accessors (Yojson.Safe.t). Unknown object fields are ignored,   *)
(* matching serde's default (no deny_unknown_fields upstream).          *)
(* ------------------------------------------------------------------ *)

let assoc_list = function
  | `Assoc fields -> fields
  | _ -> fail "json-shape-invalid" "expected a JSON object"

let required_field name fields =
  match List.assoc_opt name fields with
  | Some value -> value
  | None -> fail "json-field-missing" name

let as_int where = function
  | `Int value -> value
  | `Intlit text -> (
      try int_of_string text
      with Failure _ ->
        fail "operand-invalid" (where ^ ":integer-literal-out-of-range"))
  | _ -> fail "operand-invalid" (where ^ ":expected-integer")

let max_u32 = 0xFFFFFFFF

let as_u32 where json =
  let value = as_int where json in
  if value < 0 || value > max_u32 then
    fail "operand-out-of-range" (where ^ ":expected-u32")
  else value

let as_bool where = function
  | `Bool value -> value
  | _ -> fail "operand-invalid" (where ^ ":expected-bool")

let as_string where = function
  | `String value -> value
  | _ -> fail "operand-invalid" (where ^ ":expected-string")

let as_list where = function
  | `List values -> values
  | _ -> fail "operand-invalid" (where ^ ":expected-array")

(* ------------------------------------------------------------------ *)
(* SCALE-compact unsigned encoding (serialize/src/util.rs).             *)
(* Input is a little-endian byte string; trailing zero bytes are        *)
(* stripped, then the minimal 1/2/4/(n+1)-byte form is emitted.          *)
(* ------------------------------------------------------------------ *)

let scale_write buf le length =
  let occupied = ref length in
  while !occupied > 0 && Bytes.get_uint8 le (!occupied - 1) = 0 do
    decr occupied
  done;
  let occupied = !occupied in
  let byte i = if i < length then Bytes.get_uint8 le i else 0 in
  let top = if occupied = 0 then 0 else byte (occupied - 1) in
  let can_squeeze = top < 64 in
  let size =
    match (occupied, can_squeeze) with
    | (0, _) | (1, true) -> 1
    | (1, false) | (2, true) -> 2
    | (2, false) | (3, _) | (4, true) -> 4
    | (n, _) -> n + 1
  in
  let top2bits b = (b land 0xC0) lsr 6 in
  let bot6bits b = (b land 0x3F) lsl 2 in
  (match size with
  | 1 -> Buffer.add_uint8 buf (bot6bits (byte 0) lor 0b00)
  | 2 ->
      let b0 = bot6bits (byte 0) lor 0b01 in
      let b1 = top2bits (byte 0) lor bot6bits (byte 1) in
      Buffer.add_uint8 buf b0;
      Buffer.add_uint8 buf b1
  | 4 ->
      let b0 = bot6bits (byte 0) lor 0b10 in
      let b1 = top2bits (byte 0) lor bot6bits (byte 1) in
      let b2 = top2bits (byte 1) lor bot6bits (byte 2) in
      let b3 = top2bits (byte 2) lor bot6bits (byte 3) in
      Buffer.add_uint8 buf b0;
      Buffer.add_uint8 buf b1;
      Buffer.add_uint8 buf b2;
      Buffer.add_uint8 buf b3
  | n ->
      Buffer.add_uint8 buf (((n - 5) lsl 2) lor 0b11);
      Buffer.add_subbytes buf le 0 (n - 1));
  ()

let scale_write_u32 buf value =
  let le = Bytes.create 4 in
  Bytes.set_int32_le le 0 (Int32.of_int value);
  scale_write buf le 4

(* ------------------------------------------------------------------ *)
(* Field immediates. The JSON hex is the little-endian byte string     *)
(* (upstream field_deser: const_hex::decode → Fr::from_le_bytes). A    *)
(* leading '-' negates modulo the BLS12-381 scalar field modulus       *)
(* ("fr-bls" tag, transient-crypto curve.rs).                           *)
(* ------------------------------------------------------------------ *)

let bls12_381_scalar_modulus =
  Z.of_string
    "0x73eda753299d7d483339d80809a1d80553bda402fffe5bfeffffffff00000001"

let hex_value where c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
  | _ -> fail "imm-invalid" (where ^ ":non-hex-character")

(* Manual little-endian fold: byte 0 is least significant. No Zarith
   endianness-API dependence. *)
let z_of_le_bytes bytes length =
  let acc = ref Z.zero in
  for i = length - 1 downto 0 do
    acc := Z.add (Z.shift_left !acc 8) (Z.of_int (Bytes.get_uint8 bytes i))
  done;
  !acc

let le_bytes_of_z value length =
  let out = Bytes.make length '\x00' in
  let remaining = ref value in
  for i = 0 to length - 1 do
    Bytes.set_uint8 out i
      (Z.to_int (Z.logand !remaining (Z.of_int 0xFF)));
    remaining := Z.shift_right !remaining 8
  done;
  if not (Z.equal !remaining Z.zero) then
    fail "imm-invalid" "field-value-exceeds-32-bytes";
  out

let imm_to_scale_bytes where text =
  let negate, hex =
    if String.length text > 0 && text.[0] = '-' then
      (true, String.sub text 1 (String.length text - 1))
    else (false, text)
  in
  if String.length hex mod 2 <> 0 then
    fail "imm-invalid" (where ^ ":odd-length-hex");
  let length = String.length hex / 2 in
  if length > 32 then fail "imm-invalid" (where ^ ":exceeds-32-bytes");
  let bytes = Bytes.create length in
  for i = 0 to length - 1 do
    let hi = hex_value where hex.[2 * i] in
    let lo = hex_value where hex.[(2 * i) + 1] in
    Bytes.set_uint8 bytes i ((hi lsl 4) lor lo)
  done;
  let value = z_of_le_bytes bytes length in
  if Z.geq value bls12_381_scalar_modulus then
    fail "imm-invalid" (where ^ ":out-of-range-for-field");
  if not negate then (bytes, length)
  else
    let negated = Z.sub bls12_381_scalar_modulus value in
    let negated = Z.rem negated bls12_381_scalar_modulus in
    (le_bytes_of_z negated 32, 32)

(* ------------------------------------------------------------------ *)
(* FAB flagged-int + Alignment (base-crypto fab/serialize.rs).          *)
(* ------------------------------------------------------------------ *)

let flagged_write buf x y value =
  let flag = (if x then 0x80 else 0) lor (if y then 0x40 else 0) in
  if value < 0 then fail "alignment-invalid" "negative-flagged-int"
  else if value <= 0x1F then Buffer.add_uint8 buf (flag lor value)
  else if value <= 0xFFF then (
    Buffer.add_uint8 buf (flag lor 0x20 lor (value mod 0x20));
    Buffer.add_uint8 buf (value lsr 5))
  else if value <= 0x7FFFF then (
    Buffer.add_uint8 buf (flag lor 0x20 lor (value mod 0x20));
    Buffer.add_uint8 buf (0x80 lor ((value lsr 5) mod 0x80));
    Buffer.add_uint8 buf (value lsr 12))
  else fail "alignment-length-out-of-range" "exceeds-three-byte-limit"

let rec alignment_write buf where json =
  let segments = as_list where json in
  if List.length segments = 1 then
    alignment_segment_write buf where (List.hd segments)
  else (
    flagged_write buf true true (List.length segments);
    List.iter (alignment_segment_write buf where) segments)

and alignment_segment_write buf where json =
  let fields = assoc_list json in
  match required_field "tag" fields |> as_string (where ^ ".tag") with
  | "atom" ->
      alignment_atom_write buf where (required_field "value" fields)
  | "option" ->
      let branches =
        as_list (where ^ ".option") (required_field "value" fields)
      in
      flagged_write buf true false (List.length branches);
      List.iter (alignment_write buf (where ^ ".option")) branches
  | tag -> fail "alignment-invalid" (where ^ ":unknown-segment-tag:" ^ tag)

and alignment_atom_write buf where json =
  let fields = assoc_list json in
  match required_field "tag" fields |> as_string (where ^ ".atom.tag") with
  | "compress" -> flagged_write buf false true 0
  | "field" -> flagged_write buf false true 1
  | "bytes" ->
      let length =
        as_u32 (where ^ ".atom.bytes.length")
          (required_field "length" fields)
      in
      flagged_write buf false false length
  | tag -> fail "alignment-invalid" (where ^ ":unknown-atom-tag:" ^ tag)

(* ------------------------------------------------------------------ *)
(* Instructions. Discriminants are the ir.rs declaration order.         *)
(* ------------------------------------------------------------------ *)

let index_list_write buf where json =
  let values = as_list where json in
  scale_write_u32 buf (List.length values);
  List.iter
    (fun value -> scale_write_u32 buf (as_u32 where value))
    values

let guard_write buf where = function
  | `Null -> Buffer.add_uint8 buf 0
  | json ->
      Buffer.add_uint8 buf 1;
      scale_write_u32 buf (as_u32 where json)

let u32_field buf fields op name =
  scale_write_u32 buf
    (as_u32 (op ^ "." ^ name) (required_field name fields))

let instruction_write buf json =
  let fields = assoc_list json in
  let op = as_string "op" (required_field "op" fields) in
  (match op with
  | "assert" ->
      Buffer.add_uint8 buf 0;
      u32_field buf fields op "cond"
  | "cond_select" ->
      Buffer.add_uint8 buf 1;
      u32_field buf fields op "bit";
      u32_field buf fields op "a";
      u32_field buf fields op "b"
  | "constrain_bits" ->
      Buffer.add_uint8 buf 2;
      u32_field buf fields op "var";
      u32_field buf fields op "bits"
  | "constrain_eq" ->
      Buffer.add_uint8 buf 3;
      u32_field buf fields op "a";
      u32_field buf fields op "b"
  | "constrain_to_boolean" ->
      Buffer.add_uint8 buf 4;
      u32_field buf fields op "var"
  | "copy" ->
      Buffer.add_uint8 buf 5;
      u32_field buf fields op "var"
  | "declare_pub_input" ->
      Buffer.add_uint8 buf 6;
      u32_field buf fields op "var"
  | "pi_skip" ->
      Buffer.add_uint8 buf 7;
      guard_write buf (op ^ ".guard") (required_field "guard" fields);
      u32_field buf fields op "count"
  | "ec_add" ->
      Buffer.add_uint8 buf 8;
      u32_field buf fields op "a_x";
      u32_field buf fields op "a_y";
      u32_field buf fields op "b_x";
      u32_field buf fields op "b_y"
  | "ec_mul" ->
      Buffer.add_uint8 buf 9;
      u32_field buf fields op "a_x";
      u32_field buf fields op "a_y";
      u32_field buf fields op "scalar"
  | "ec_mul_generator" ->
      Buffer.add_uint8 buf 10;
      u32_field buf fields op "scalar"
  | "hash_to_curve" ->
      Buffer.add_uint8 buf 11;
      index_list_write buf (op ^ ".inputs") (required_field "inputs" fields)
  | "load_imm" ->
      Buffer.add_uint8 buf 12;
      let imm =
        as_string (op ^ ".imm") (required_field "imm" fields)
      in
      let bytes, length = imm_to_scale_bytes (op ^ ".imm") imm in
      scale_write buf bytes length
  | "div_mod_power_of_two" ->
      Buffer.add_uint8 buf 13;
      u32_field buf fields op "var";
      u32_field buf fields op "bits"
  | "reconstitute_field" ->
      Buffer.add_uint8 buf 14;
      u32_field buf fields op "divisor";
      u32_field buf fields op "modulus";
      u32_field buf fields op "bits"
  | "output" ->
      Buffer.add_uint8 buf 15;
      u32_field buf fields op "var"
  | "transient_hash" ->
      Buffer.add_uint8 buf 16;
      index_list_write buf (op ^ ".inputs") (required_field "inputs" fields)
  | "persistent_hash" ->
      Buffer.add_uint8 buf 17;
      alignment_write buf (op ^ ".alignment")
        (required_field "alignment" fields);
      index_list_write buf (op ^ ".inputs") (required_field "inputs" fields)
  | "test_eq" ->
      Buffer.add_uint8 buf 18;
      u32_field buf fields op "a";
      u32_field buf fields op "b"
  | "add" ->
      Buffer.add_uint8 buf 19;
      u32_field buf fields op "a";
      u32_field buf fields op "b"
  | "mul" ->
      Buffer.add_uint8 buf 20;
      u32_field buf fields op "a";
      u32_field buf fields op "b"
  | "neg" ->
      Buffer.add_uint8 buf 21;
      u32_field buf fields op "a"
  | "not" ->
      Buffer.add_uint8 buf 22;
      u32_field buf fields op "a"
  | "less_than" ->
      Buffer.add_uint8 buf 23;
      u32_field buf fields op "a";
      u32_field buf fields op "b";
      u32_field buf fields op "bits"
  | "public_input" ->
      Buffer.add_uint8 buf 24;
      guard_write buf (op ^ ".guard") (required_field "guard" fields)
  | "private_input" ->
      Buffer.add_uint8 buf 25;
      guard_write buf (op ^ ".guard") (required_field "guard" fields)
  | unknown -> fail "unknown-op" unknown)

let supported_op_names =
  [
    "assert";
    "cond_select";
    "constrain_bits";
    "constrain_eq";
    "constrain_to_boolean";
    "copy";
    "declare_pub_input";
    "pi_skip";
    "ec_add";
    "ec_mul";
    "ec_mul_generator";
    "hash_to_curve";
    "load_imm";
    "div_mod_power_of_two";
    "reconstitute_field";
    "output";
    "transient_hash";
    "persistent_hash";
    "test_eq";
    "add";
    "mul";
    "neg";
    "not";
    "less_than";
    "public_input";
    "private_input";
  ]

(* ------------------------------------------------------------------ *)
(* ZKIR v3 (ir-source[v3-generic]) encoding. Mirrors upstream            *)
(* midnight-ledger zkir-v3/src/ir.rs + ir_types.rs via the serialize     *)
(* crate (tagged_serialize, Serializable derive, util.rs SCALE compact,  *)
(* base-crypto FAB alignment): tag "midnight:ir-source[v3-generic]:",   *)
(* version u8, Vec<TypedIdentifier> inputs, Vec<IrType> outputs, bool    *)
(* do_communications_commitment, Arc<Vec<Instruction>> instructions.      *)
(* Structs write fields in declaration order; enums write a u8           *)
(* discriminant plus fields in order; Vec writes a SCALE u32 length;     *)
(* tuples write elements with no length prefix; Option writes 0x00/0x01. *)
(* ------------------------------------------------------------------ *)

(* The v3 IrType vocabulary and discriminants live in Midnight_ir
   (zkir_v3_wire_discriminants) — the single source of truth shared with
   the direct-ZKIR emitter, covering all 15 upstream midnight-zkir
   3.0.0/3.1.0 constructors at tags 0..15. This serializer only adds the
   fail-closed unknown-ir-type refusal for spellings outside that
   vocabulary, plus the upstream [Bytes(n)] binary payload: tag 1 is
   Bytes<32> with NO payload, while tag 15 (every other width) is
   followed by the width as a serialized u32 (SCALE-compact here,
   matching upstream [Serializable] for u32). *)
let v3_ir_type_byte s =
  match Midnight_ir.zkir_v3_wire_byte_of_string s with
  | Some byte -> byte
  | None -> fail "unknown-ir-type" s

let v3_ir_type_write buf where json =
  let s = as_string where json in
  Buffer.add_uint8 buf (v3_ir_type_byte s);
  match Midnight_ir.zkir_v3_bytes_width_of_string s with
  | Some n when n <> 32 -> scale_write_u32 buf n
  | _ -> ()

let v3_string_write buf s =
  scale_write_u32 buf (String.length s);
  Buffer.add_string buf s

let v3_identifier_write buf where json =
  let s = as_string where json in
  (* Upstream Identifier accepts any string; on the operand path only the
     '%' prefix is required (zkir-v3/src/ir.rs), so a bare "%" is valid. *)
  if String.length s < 1 || s.[0] <> '%' then
    fail "operand-invalid" (where ^ ":expected-variable-identifier");
  v3_string_write buf s

let v3_identifier_vec_write buf where json =
  let values = as_list where json in
  scale_write_u32 buf (List.length values);
  List.iter (v3_identifier_write buf where) values

let starts_with_0x s =
  String.starts_with ~prefix:"0x" s || String.starts_with ~prefix:"0X" s

let starts_with_neg_0x s =
  String.starts_with ~prefix:"-0x" s || String.starts_with ~prefix:"-0X" s

(* Canonicalize a validated field value to the exact string
   Operand::serialize produces: trimmed 32-byte LE repr as lowercase hex. *)
let v3_canon_imm_string fr_z =
  let le32 = le_bytes_of_z fr_z 32 in
  let len = ref 32 in
  while !len > 1 && Bytes.get_uint8 le32 (!len - 1) = 0 do
    decr len
  done;
  let out = Buffer.create (!len * 2) in
  for i = 0 to !len - 1 do
    Printf.bprintf out "%02x" (Bytes.get_uint8 le32 i)
  done;
  "0x" ^ Buffer.contents out

let v3_operand_write buf where json =
  let s = as_string where json in
  if String.length s > 0 && s.[0] = '%' then (
    Buffer.add_uint8 buf 0;
    v3_string_write buf s)
  else if starts_with_0x s || starts_with_neg_0x s then (
    let negate, rest =
      if s.[0] = '-' then (true, String.sub s 1 (String.length s - 1)) else (false, s)
    in
    let hex_str = String.sub rest 2 (String.length rest - 2) in
    if String.length hex_str = 0 then fail "imm-invalid" (where ^ ":empty-hex");
    (* The sign is carried separately in [negate]; a '-' inside the hex
       payload (e.g. "0x-01") is malformed upstream (const_hex::decode
       rejects it) and must not reach imm_to_scale_bytes, which would
       otherwise read it as a second sign. *)
    if hex_str.[0] = '-' then fail "imm-invalid" (where ^ ":unexpected-sign");
    let bytes, length =
      imm_to_scale_bytes where (if negate then "-" ^ hex_str else hex_str)
    in
    let fr_z = z_of_le_bytes bytes length in
    let canon = v3_canon_imm_string fr_z in
    Buffer.add_uint8 buf 1;
    v3_string_write buf canon)
  else fail "operand-invalid" (where ^ ":expected-%-or-0x-operand")

let v3_operand_vec_write buf where json =
  let values = as_list where json in
  scale_write_u32 buf (List.length values);
  List.iter (v3_operand_write buf where) values

let v3_operand_pair_write buf where json =
  let values = as_list where json in
  if List.length values <> 2 then
    fail "operand-invalid" (where ^ ":expected-pair");
  v3_operand_write buf (where ^ "[0]") (List.nth values 0);
  v3_operand_write buf (where ^ "[1]") (List.nth values 1)

let v3_identifier_pair_write buf where json =
  let values = as_list where json in
  if List.length values <> 2 then
    fail "operand-invalid" (where ^ ":expected-pair");
  v3_identifier_write buf (where ^ "[0]") (List.nth values 0);
  v3_identifier_write buf (where ^ "[1]") (List.nth values 1)

let v3_guard_write buf where = function
  | `Null -> Buffer.add_uint8 buf 0
  | json ->
      Buffer.add_uint8 buf 1;
      v3_operand_write buf where json

let v3_operand_field buf op fields name =
  v3_operand_write buf (op ^ "." ^ name) (required_field name fields)

let v3_identifier_field buf op fields name =
  v3_identifier_write buf (op ^ "." ^ name) (required_field name fields)

let v3_u32_field buf op fields name =
  scale_write_u32 buf
    (as_u32 (op ^ "." ^ name) (required_field name fields))

let v3_operand_vec_field buf op fields name =
  v3_operand_vec_write buf (op ^ "." ^ name) (required_field name fields)

let v3_identifier_vec_field buf op fields name =
  v3_identifier_vec_write buf (op ^ "." ^ name) (required_field name fields)

let v3_type_field buf op fields name =
  v3_ir_type_write buf (op ^ "." ^ name) (required_field name fields)

let v3_guard_field buf op fields =
  match List.assoc_opt "guard" fields with
  | None | Some `Null -> Buffer.add_uint8 buf 0
  | Some json -> v3_guard_write buf (op ^ ".guard") json

let v3_alignment_field buf op fields =
  alignment_write buf (op ^ ".alignment") (required_field "alignment" fields)

(* Instruction discriminants are the ir.rs declaration order (0..32). *)
let v3_instruction_write buf json =
  let fields = assoc_list json in
  let op = as_string "op" (required_field "op" fields) in
  (match op with
  | "encode" ->
      Buffer.add_uint8 buf 0;
      v3_operand_field buf op fields "input";
      v3_identifier_vec_field buf op fields "outputs"
  | "assert" ->
      Buffer.add_uint8 buf 1;
      v3_operand_field buf op fields "cond"
  | "cond_select" ->
      Buffer.add_uint8 buf 2;
      v3_operand_field buf op fields "bit";
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b";
      v3_identifier_field buf op fields "output"
  | "constrain_bits" ->
      Buffer.add_uint8 buf 3;
      v3_operand_field buf op fields "val";
      v3_u32_field buf op fields "bits"
  | "constrain_eq" ->
      Buffer.add_uint8 buf 4;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b"
  | "constrain_to_boolean" ->
      Buffer.add_uint8 buf 5;
      v3_operand_field buf op fields "val"
  | "copy" ->
      Buffer.add_uint8 buf 6;
      v3_operand_field buf op fields "val";
      v3_identifier_field buf op fields "output"
  | "impact" ->
      Buffer.add_uint8 buf 7;
      v3_operand_field buf op fields "guard";
      v3_operand_vec_field buf op fields "inputs"
  | "ec_mul" ->
      Buffer.add_uint8 buf 8;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "scalar";
      v3_identifier_field buf op fields "output"
  | "ec_mul_generator" ->
      Buffer.add_uint8 buf 9;
      v3_operand_field buf op fields "scalar";
      v3_identifier_field buf op fields "output"
  | "hash_to_curve" ->
      Buffer.add_uint8 buf 10;
      v3_operand_vec_field buf op fields "inputs";
      v3_identifier_field buf op fields "output"
  | "into_coordinates" ->
      Buffer.add_uint8 buf 11;
      v3_operand_field buf op fields "point";
      v3_identifier_pair_write buf (op ^ ".outputs")
        (required_field "outputs" fields)
  | "from_coordinates" ->
      Buffer.add_uint8 buf 12;
      v3_operand_pair_write buf (op ^ ".inputs")
        (required_field "inputs" fields);
      v3_identifier_field buf op fields "output"
  | "into_bytes32" ->
      Buffer.add_uint8 buf 13;
      v3_operand_field buf op fields "input";
      v3_identifier_field buf op fields "output"
  | "from_bytes32" ->
      Buffer.add_uint8 buf 14;
      v3_operand_field buf op fields "bytes";
      v3_type_field buf op fields "type";
      v3_identifier_field buf op fields "output"
  | "bytes32_into_low_high" ->
      Buffer.add_uint8 buf 15;
      v3_operand_field buf op fields "bytes";
      v3_identifier_pair_write buf (op ^ ".outputs")
        (required_field "outputs" fields)
  | "bytes32_from_low_high" ->
      Buffer.add_uint8 buf 16;
      v3_operand_pair_write buf (op ^ ".inputs")
        (required_field "inputs" fields);
      v3_identifier_field buf op fields "output"
  | "div_mod_power_of_two" ->
      Buffer.add_uint8 buf 17;
      v3_operand_field buf op fields "val";
      v3_u32_field buf op fields "bits";
      v3_identifier_vec_field buf op fields "outputs"
  | "reconstitute_field" ->
      Buffer.add_uint8 buf 18;
      v3_operand_field buf op fields "divisor";
      v3_operand_field buf op fields "modulus";
      v3_u32_field buf op fields "bits";
      v3_identifier_field buf op fields "output"
  | "transient_hash" ->
      Buffer.add_uint8 buf 19;
      v3_operand_vec_field buf op fields "inputs";
      v3_identifier_field buf op fields "output"
  | "persistent_hash" ->
      Buffer.add_uint8 buf 20;
      v3_alignment_field buf op fields;
      v3_operand_vec_field buf op fields "inputs";
      v3_identifier_vec_field buf op fields "outputs"
  | "keccak256" ->
      Buffer.add_uint8 buf 21;
      v3_alignment_field buf op fields;
      v3_operand_vec_field buf op fields "inputs";
      v3_identifier_vec_field buf op fields "outputs"
  | "test_eq" ->
      Buffer.add_uint8 buf 22;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b";
      v3_identifier_field buf op fields "output"
  | "add" ->
      Buffer.add_uint8 buf 23;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b";
      v3_identifier_field buf op fields "output"
  | "mul" ->
      Buffer.add_uint8 buf 24;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b";
      v3_identifier_field buf op fields "output"
  | "neg" ->
      Buffer.add_uint8 buf 25;
      v3_operand_field buf op fields "a";
      v3_identifier_field buf op fields "output"
  | "inv" ->
      Buffer.add_uint8 buf 26;
      v3_operand_field buf op fields "a";
      v3_identifier_field buf op fields "output"
  | "not" ->
      Buffer.add_uint8 buf 27;
      v3_operand_field buf op fields "a";
      v3_identifier_field buf op fields "output"
  | "less_than" ->
      Buffer.add_uint8 buf 28;
      v3_operand_field buf op fields "a";
      v3_operand_field buf op fields "b";
      v3_u32_field buf op fields "bits";
      v3_identifier_field buf op fields "output"
  | "jubjub_scalar_from_native" ->
      Buffer.add_uint8 buf 29;
      v3_operand_field buf op fields "native";
      v3_identifier_field buf op fields "output"
  | "public_input" ->
      Buffer.add_uint8 buf 30;
      v3_guard_field buf op fields;
      v3_type_field buf op fields "type";
      v3_identifier_field buf op fields "output"
  | "private_input" ->
      Buffer.add_uint8 buf 31;
      v3_guard_field buf op fields;
      v3_type_field buf op fields "type";
      v3_identifier_field buf op fields "output"
  | "output" ->
      Buffer.add_uint8 buf 32;
      v3_operand_vec_field buf op fields "vals"
  | unknown -> fail "unknown-op" unknown)

let v3_ir_source_write buf fields =
  (* Upstream IrSource: version (IrMinorVersion V0 = u8 0), inputs,
     outputs, do_communications_commitment, instructions. *)
  Buffer.add_uint8 buf 0;
  let inputs = as_list "inputs" (required_field "inputs" fields) in
  scale_write_u32 buf (List.length inputs);
  List.iter
    (fun input ->
      let input_fields = assoc_list input in
      let name =
        as_string "inputs.name" (required_field "name" input_fields)
      in
      if String.length name = 0 || name.[0] <> '%' then
        fail "operand-invalid" ("inputs.name:expected-%-prefix:" ^ name);
      v3_string_write buf name;
      v3_ir_type_write buf "inputs.type"
        (required_field "type" input_fields))
    inputs;
  let outputs = as_list "outputs" (required_field "outputs" fields) in
  scale_write_u32 buf (List.length outputs);
  List.iter (v3_ir_type_write buf "outputs") outputs;
  Buffer.add_uint8 buf
    (if
       as_bool "do_communications_commitment"
         (required_field "do_communications_commitment" fields)
     then 1
     else 0);
  let instructions =
    as_list "instructions" (required_field "instructions" fields)
  in
  scale_write_u32 buf (List.length instructions);
  List.iter (v3_instruction_write buf) instructions

(* ------------------------------------------------------------------ *)
(* Top level: version gate + tagged envelope.                           *)
(* ------------------------------------------------------------------ *)

let serialize_json_text text =
  try
    let json =
      try Yojson.Safe.from_string text
      with Yojson.Json_error detail ->
        fail "json-parse-error" detail
    in
    let fields = assoc_list json in
    (* Upstream IrSource::load: {"major":u8,"minor":u8}, major must be 2,
       minor 0..=1, else "Unhandled version". *)
    let version_fields =
      assoc_list (required_field "version" fields)
    in
    let major =
      as_int "version.major" (required_field "major" version_fields)
    in
    let minor =
      as_int "version.minor" (required_field "minor" version_fields)
    in
    (* Upstream IrSource::load (zkir-v3/src/ir.rs): major 2 admits minor
       0..=1; major 3 admits only minor 0 (IrMinorVersion::V0). *)
    if major = 2 then (
      if minor <> 0 && minor <> 1 then
        fail "unhandled-version" (Printf.sprintf "2.%d" minor))
    else if major = 3 then (
      if minor <> 0 then fail "unhandled-version" ("3." ^ string_of_int minor))
    else fail "unhandled-version" (Printf.sprintf "%d.%d" major minor);
    if major = 3 then begin
      let buf = Buffer.create 1024 in
      Buffer.add_string buf "midnight:ir-source[v3-generic]:";
      v3_ir_source_write buf fields;
      Ok (Buffer.contents buf)
    end else begin
    let num_inputs =
      as_u32 "num_inputs" (required_field "num_inputs" fields)
    in
    let do_communications_commitment =
      as_bool "do_communications_commitment"
        (required_field "do_communications_commitment" fields)
    in
    let instructions =
      as_list "instructions" (required_field "instructions" fields)
    in
    let buf = Buffer.create 1024 in
    if minor = 0 then Buffer.add_string buf "midnight:ir-source[v2]:"
    else (
      Buffer.add_string buf "midnight:ir-source[v2-generic]:";
      Buffer.add_uint8 buf 1);
    scale_write_u32 buf num_inputs;
    Buffer.add_uint8 buf (if do_communications_commitment then 1 else 0);
    scale_write_u32 buf (List.length instructions);
    List.iter (instruction_write buf) instructions;
    Ok (Buffer.contents buf)
    end
  with Fail err -> Error err

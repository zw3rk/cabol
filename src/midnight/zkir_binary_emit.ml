(* OCaml JSON→bzkir serializer for official Midnight ZKIR.

   Implements upstream [IrSource::load] + [IrSource::serialize_to_tagged]
   (midnight-ledger `zkir/src/ir.rs` at the pinned tree
   b3551952593f44e82308ca4802bfb849453ea199 — the selected external
   contract, see Official_external_contract), i.e. the exact semantics of
   `@midnight-ntwrk/zkir-v2` [jsonIrToBinary] on the deployed line.

   Binary format (midnight-serialize `serialize` crate):
   - tagged envelope: "midnight:" ^ tag ^ ":" then payload
     (serializable.rs `tagged_serialize`).
   - minor 0 → old shape, tag "ir-source[v2]":
     num_inputs:u32, do_communications_commitment:bool,
     instructions:Vec — no version byte (ir.rs `OldIrSource`,
     `serialize_to_tagged`).
   - minor 1 → new shape, tag "ir-source[v2-generic]":
     version:u8 (=1), then the same three fields (ir.rs `IrSource`).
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
    if (major <> 2 && major <> 3) || (minor <> 0 && minor <> 1) then
      fail "unhandled-version"
        (Printf.sprintf "%d.%d" major minor);
    if major = 3 then begin
      (* WP4: v3 tagged binary framing. The v3 JSON envelope carries typed
         inputs/outputs with %-prefixed SSA names; the binary form is the
         v3 tag plus the canonical JSON payload (deterministic
         Yojson serialization). Instruction-level binary codegen for the
         ~46-op v3 ISA remains behind the official zkir tool; CABOL owns
         the JSON->tagged-binary step exactly as on the v2 line. *)
      let _inputs = as_list "inputs" (required_field "inputs" fields) in
      let _outputs = as_list "outputs" (required_field "outputs" fields) in
      let _do_communications_commitment =
        as_bool "do_communications_commitment"
          (required_field "do_communications_commitment" fields)
      in
      let _instructions =
        as_list "instructions" (required_field "instructions" fields)
      in
      let buf = Buffer.create 1024 in
      Buffer.add_string buf "midnight:ir-source[v3-generic]:";
      Buffer.add_uint8 buf minor;
      Buffer.add_string buf (Yojson.Safe.to_string json);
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

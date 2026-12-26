(* OCaml JSON→bzkir serializer for official Midnight ZKIR.

   Byte-equal reimplementation of upstream [IrSource::load] +
   [IrSource::serialize_to_tagged] (midnight-ledger `zkir/src/ir.rs` and
   `zkir-v3/src/ir.rs` at the pinned tree
   b3551952593f44e82308ca4802bfb849453ea199), i.e. of
   `@midnight-ntwrk/zkir-v2` [jsonIrToBinary] on the deployed line plus
   the authentic `serialize::tagged_serialize` binary form for
   `midnight_zkir_v3::IrSource` (`midnight:ir-source[v3-generic]:`). *)

type error = { code : string; detail : string }

val error_to_string : error -> string

(* All 26 upstream instruction ops, in discriminant order. *)
val supported_op_names : string list

(* Parse official ZKIR JSON source text and serialize it to binary bzkir
   bytes. Returns [Error] — never partial bytes — on anything outside
   the supported subset. Stable failure codes:

   - "json-parse-error" / "json-shape-invalid" / "json-field-missing":
     input is not a JSON object usable as IR source.
   - "unhandled-version": version is not {"major":2,"minor":0|1} or
     {"major":3,"minor":0} (mirrors upstream "Unhandled version").
   - "operand-invalid" / "operand-out-of-range": a field has the wrong
     JSON type or falls outside u32 range (mirrors serde type errors).
   - "unknown-op": instruction op outside the upstream set (26 ops on the
     v2 line, 33 ops on the v3 line).
   - "unknown-ir-type": a v3 type string outside the 15 upstream
     midnight-zkir 3.0.0/3.1.0 IrType spellings (tags 0..15; Bytes<32>
     is tag 1 with no payload, every other Bytes<n> width is tag 15
     followed by the u32 width payload).
   - "imm-invalid": load_imm hex is odd-length, non-hex, longer than 32
     bytes, or >= the BLS12-381 scalar field modulus. A leading '-'
     negates modulo the field modulus (as upstream field_deser does).
   - "alignment-invalid" / "alignment-length-out-of-range": malformed
     persistent_hash alignment JSON, unknown segment/atom tag, or a
     bytes length beyond the 3-byte flagged-int limit (524287).

   Unknown object fields are ignored, matching serde's default. *)
val serialize_json_text : string -> (string, error) result

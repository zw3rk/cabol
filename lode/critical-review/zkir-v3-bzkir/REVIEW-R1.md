**Verdict: REVISE**

Reviewed `5a15d9232f..fa0c41d77` on the requested branch, including an independent GPT-6 Astra review against pinned upstream `b355195`. The binary layout matches upstream, but two P2 issues need correction.

**Findings**

1. **[P2] Malformed hex immediates are accepted.**  
   [zkir_binary_emit.ml:481](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/zkir_binary_emit.ml:481) strips `0x`, then passes the payload to a helper that independently accepts a leading minus. Consequently, `0x-01` serializes identically to `-0x01`, and `0x-00` becomes zero. Both were reproduced against the current OCaml source. Upstream passes the payload directly to `const_hex::decode`, which rejects these strings. Validate the unsigned hex payload before applying the separately parsed sign, and add regression cases.

2. **[P2] The documented v9 profile cannot reach the new keygen path.**  
   [zkir_binary_emit.ml:762](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/zkir_binary_emit.ml:762) correctly rejects v3 minor 1, but the [shipped profile](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/test/midnight_product/fixtures/profile-v9-zkir-v3.json:6) selects `irMinor: 1` and serializer minor 1. Profile validation accepts it, and the emitter propagates it. A source using that profile’s version returns `unhandled-version:3.1`. The new lifecycle test hides this mismatch by [rewriting both minor fields to zero](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/test/test_midnight_zkir_v3_ledger_v9.ml:2900). Align the profile and emitter defaults with upstream, and test the documented route. Preserve the serializer’s minor-0 restriction.

3. **[P3] The valid upstream identifier `%` is rejected.**  
   [zkir_binary_emit.ml:441](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/zkir_binary_emit.ml:441) and [line 473](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/zkir_binary_emit.ml:473) impose a two-character minimum. Upstream operand deserialization requires only the `%` prefix; `Identifier` itself has unrestricted string deserialization. Thus copying a value into `%` and returning `%` is accepted upstream but rejected locally. Typed inputs already accept `%`, making local handling inconsistent. Remove the extra minimum-length restriction and cover it with a compatibility test.

**Upstream binary verification**

Checked the four requested upstream files, plus enum derivation and FAB alignment dependencies.

- Envelope and field order match: tag → version byte `00` → typed inputs → output types → commitment boolean → instructions. `Arc` adds no framing.
- `IrMinorVersion::V0 = 0`; major 3 accepts only minor 0.
- `IrType` discriminants match: `0` Scalar/BLS12-381, `1` Bytes32, `2` Point/Jubjub, `3` Scalar/Jubjub, `4` Point/Secp256k1, `5` Base/Secp256k1, `6` Scalar/Secp256k1.
- Variables encode as `00 + string`; immediates as `01 + canonical string`. Valid negative immediates, little-endian interpretation, lowercase formatting, zero as `0x00`, and trimming high zero bytes match upstream.
- Vectors use compact lengths; tuples have no length prefix; options use `00`/`01`; integer fields use compact SCALE. Upstream string lengths are compact `u64`; this implementation uses compact `u32`, yielding identical bytes below 2³² bytes.
- Reused FAB alignment encoding matches upstream.

All **33 instruction discriminants and field orders match**. Below, `O` means operand, `I` identifier, `T` type, `[]` vector, and `(,)` tuple.

| Tag | Instruction | Serialized fields, in order |
|---:|---|---|
| 0 | encode | input:O, outputs:I[] |
| 1 | assert | cond:O |
| 2 | cond_select | bit:O, a:O, b:O, output:I |
| 3 | constrain_bits | val:O, bits:u32 |
| 4 | constrain_eq | a:O, b:O |
| 5 | constrain_to_boolean | val:O |
| 6 | copy | val:O, output:I |
| 7 | impact | guard:O, inputs:O[] |
| 8 | ec_mul | a:O, scalar:O, output:I |
| 9 | ec_mul_generator | scalar:O, output:I |
| 10 | hash_to_curve | inputs:O[], output:I |
| 11 | into_coordinates | point:O, outputs:(I,I) |
| 12 | from_coordinates | inputs:(O,O), output:I |
| 13 | into_bytes32 | input:O, output:I |
| 14 | from_bytes32 | bytes:O, type:T, output:I |
| 15 | bytes32_into_low_high | bytes:O, outputs:(I,I) |
| 16 | bytes32_from_low_high | inputs:(O,O), output:I |
| 17 | div_mod_power_of_two | val:O, bits:u32, outputs:I[] |
| 18 | reconstitute_field | divisor:O, modulus:O, bits:u32, output:I |
| 19 | transient_hash | inputs:O[], output:I |
| 20 | persistent_hash | alignment, inputs:O[], outputs:I[] |
| 21 | keccak256 | alignment, inputs:O[], outputs:I[] |
| 22 | test_eq | a:O, b:O, output:I |
| 23 | add | a:O, b:O, output:I |
| 24 | mul | a:O, b:O, output:I |
| 25 | neg | a:O, output:I |
| 26 | inv | a:O, output:I |
| 27 | not | a:O, output:I |
| 28 | less_than | a:O, b:O, bits:u32, output:I |
| 29 | jubjub_scalar_from_native | native:O, output:I |
| 30 | public_input | guard:Option<O>, type:T, output:I |
| 31 | private_input | guard:Option<O>, type:T, output:I |
| 32 | output | vals:O[] |

**Lifecycle and tests**

The guard at [direct_lifecycle.ml:75](/Users/angerman/Projects/zw3rk/cabol-midnight-zkir-v3-bzkir/src/midnight/direct_lifecycle.ml:75) correctly returns `keygen-unavailable` for v3 sources with a non-`3.` profile pin before creating output files. The allowed path retains IR/profile matching, tool digest and exact version checks, serialization, compilation, package validation, and atomic publication.

The new serializer test covers four instruction encodings and all seven types. It omits negative immediates and most instruction layouts. The 3.x lifecycle test checks only the envelope/version and emits mock keys; it does not demonstrate upstream deserialization or actual key generation.

Verification performed:

```text
git diff --check 5a15d9232f..fa0c41d77
PASS

_build/default/test/test_midnight_zkir_v3_ledger_v9.exe \
  -runner sequential -no-cache-filename -no-output-file \
  -only-test midnight-zkir-v3-ledger-v9:42:v3-binary-authentic
PASS — 1 selected test, 44 skipped
```

The executable’s build-source copies match the reviewed files. Additional probes loaded the current serializer source directly. The read-only environment prevented rebuilding or running the temporary-file lifecycle tests; actual upstream 3.x keygen remains unverified.
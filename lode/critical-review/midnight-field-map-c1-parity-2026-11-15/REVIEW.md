# Independent Senior Review — `Map<Bytes<32>, Field>` C1 Parity, 5-Language Multiplication, and `Mzkr_readiness_inventory` Sync (2026-11-15)

> **Provenance Note:** `codex exec -m gpt-6-astra -s read-only` was attempted first and exited due to workspace credit exhaustion; per `AGENTS.md` ("Record actual reviewer identity; never silently substitute for an explicitly requested reviewer"), an independent read-only `muse exec` session (`Muse Code powered by Meta Muse Spark`) reviewed `d65e74000d..fc199f2b3`. Verbatim output is preserved below, followed by the resolution log.

---

# Independent Senior Review: Full C1 Query-Shape Parity for `Map<Bytes<32>, Field>`

- **Reviewer**: Muse Code powered by Meta Muse Spark
- **Target Commits**: `d65e74000d..HEAD` (2 commits: `b6bd4ab17`, `fc199f2b3`; 29 files, read-only review, no workspace modifications)
- **Verdict**: **CHANGES REQUESTED** (no `P0` soundness hole; one `P1` enrollment/docs overclaim must be narrowed before claiming end-to-end parity)

## Findings

### `P1` — Rust proof-adapter enrollment does not cover the new Field read shapes

Docs claim full-parity end-to-end coverage including "Rust proof-adapter enrollment (`c1-bytes32-field-v1`)" for `insert-unit` + `present-read` + `insert-present-read` ([USAGE.md](USAGE.md) map-parity paragraph, [lode/CURRENT-LIMITATIONS.md](lode/CURRENT-LIMITATIONS.md), [lode/GAPS.md](lode/GAPS.md), [lode/STATE.md](lode/STATE.md)).

The adapter at HEAD enrolls exactly one Field row: standalone disclosed DATA insert, `return []`, ops `insert5` ([src/midnight_audit/proof_adapter/src/map_registry.rs:233](src/midnight_audit/proof_adapter/src/map_registry.rs:233)). The request type's read claim is `claimed_value: Option<u64>` with `new_balance: Option<u64>` and `payload: Option<[u8; 32]>` ([src/midnight_audit/proof_adapter/src/map_request.rs:104](src/midnight_audit/proof_adapter/src/map_request.rs:104)); there is no Field read-claim variant, so a `Field` `present-read` / `insert-present-read` result cannot be expressed. Either enroll the two read shapes (with Field claims and goldens) or narrow the docs/inventory to "Rust adapter enrolls `insert-unit` only; Field reads are proved via ZKIR transcript + JS/product runtime".

### `P1` — Scope bullet names an unchanged file

The review scope lists `src/midnight_product_values.ml` as changed. `git diff d65e74000d..HEAD` touches no lines there (last change `df62a73f1`); 1-arg/2-arg handling is generic pre-existing `encode_arguments` logic, exercised by the new tests in [test/midnight_product/cli/test_product_values.ml](test/midnight_product/cli/test_product_values.ml). Correct the scope list; no code defect.

### `P2` — Broad executor audit is intentionally weaker than the narrow policy/capability

`src/midnight/direct_executor_template.ml:385` correctly removed the blanket `query-map-read` refusal for field maps, but the broad audit still only checks wire *types* (`keyWire: Bytes<32>`, `into/valueWire: Field`), `disclosure=true`, `operation=insert` + `readModifyWrite=false`, and type-level return agreement. It does not pin public-input order, exact return-descriptor identity, or single-cell/read-key-equals-insert-key the way the narrow layers do:

- [src/midnight/midnight_map_policy.ml](src/midnight/midnight_map_policy.ml) (`classify_field_circuit`: `input_compacts <> expected_inputs` order-sensitive; `return_desc == field_desc`; `read_key == insert_key`; `check_cells ~count:1`)
- [runtime/midnight/map-capability.mjs](runtime/midnight/map-capability.mjs) (`circuitFieldQueryShape`: `expectedArgs` order `[Bytes32]` / `[Bytes32, Field]`; `origin(read.keyWire) == keyInput.wire`; consumed-set unused-input check; `returnDescriptor == valueId`)
- [src/midnight/map_input.ml](src/midnight/map_input.ml) (`e.arguments = [key]` vs `[key; value]`; `inserted_key == returned_key`)
- [src/midnight/cabol_map_adapter.ml](src/midnight/cabol_map_adapter.ml) (`arguments = [key_id; value_id]` order-sensitive for insert-read; sorted-order for insert-unit)

The mismatch is fail-closed in the product route (narrow policy + capability + `checkScalarWireRow` raw-data refusal all run; the new negative tests pin reversed args, mismatched keys, RMW, and raw-data returns). Record the layering explicitly so a future caller does not treat `validate_field_map_audit` alone as the parity gate.

### `P2` — `cabol_map_adapter` read parser broadens surface slightly

`parse_map_read` accepts both `MAP(` and `MAP.lookup(` prefixes and defers key-type checking to downstream equality ([src/midnight/cabol_map_adapter.ml](src/midnight/cabol_map_adapter.ml)). Sound here (insert key is type-checked `Bytes32` and read key must equal it; `check_expr` re-verifies), but document whether `.lookup(` is real CABOL or test-only syntax.

### Notes

- **ZKIR soundness (`Q_map_read` + `Field`)**: no new over/under-constraint. `transcript_query_widths Field = [32]`, so the result binds one public-input var constrained with `constrain_bits(..., 256)` ([src/midnight/direct_zkir_emit.ml:13214](src/midnight/direct_zkir_emit.ml:13214), [src/midnight/direct_zkir_emit.ml:13492](src/midnight/direct_zkir_emit.ml:13492)). That admits `[p, 2^256)` at the ZK layer, but every entry/exit is range-checked `< p` at the ABI boundary ([runtime/midnight/values.mjs](runtime/midnight/values.mjs) `FIELD_MODULUS - 1n`; `src/midnight/direct_executor_template.ml:83`), inserts originate from checked public inputs, and ledger-stored values are therefore `< p`; a `>= p` popeq claim cannot match honest ledger state. Same 256-bit treatment as all pre-existing `Field` wires (`native_field_identity_byte_widths`, [src/midnight/direct_zkir_emit.ml:3018](src/midnight/direct_zkir_emit.ml:3018)). The `field_widths_json` switch to `field_byte_widths_for_identity_type` ([src/midnight/direct_zkir_emit.ml:12055](src/midnight/direct_zkir_emit.ml:12055)) correctly flips `valueFieldByteWidths` from `null` to `[32]` and is pinned by `test_midnight_field_map_three_entry_end_to_end`.
- **JS value boundary**: `CompactTypeField.fromValue → BigInt` ([src/midnight/midnight_js_package.ml:590](src/midnight/midnight_js_package.ml:590)) matches `toRuntimeValue`/`encodeValue` (`{kind: "field", decimal}`) and `encodeMapEntries` Field branch ([runtime/midnight/map-capability.mjs:1798](runtime/midnight/map-capability.mjs:1798)). `abi.mjs` non-linkage raw-data scalar refusal now applies with or without a field map; linkage raw-data Field args still decode only via the sanitized scalar. No mismatch found.
- **Sibling frontends**: `Uint<64>` paths are untouched and guarded by `primary_is_field` / `is_field_ledger` in AdaBasic, PasCard, Karda, CardaLog; reversed `[Field; Bytes32]` admits standalone insert only (per spec) and is refused for insert-read; `credit`/`debit` explicitly refused on Field maps. The `result_type` catch-alls (`_ -> Field`) are fail-closed (invalid effects still rejected downstream in `map_input`) but yield a less precise error.
- **Inventory truthfulness (otherwise good)**: `mzkr_readiness_inventory.ml` S5 correctly keeps dynamic `member()` / arbitrary key-absence / nested maps and `Uint<64>`-specific RMW out of scope while recording enrolled transcript-bound reads. Fix only the Rust-adapter sentence per `P1`.

## Checked Invariants Summary

- `insert-unit` admits either arg order; `insert-present-read` requires `[key; value]` order — verified in `map_input`, OCaml policy, CABOL adapter, and JS capability.
- `returnType`/`returnDescriptor` consistency (`[]`+null vs `Field`+value descriptor) enforced by narrow policy + capability; broad template checks types only.
- RMW, scalar arithmetic on Field values, witnesses, branches, two-cell maps, unused inputs, mismatched insert/read keys, and raw-data return rows are refused by the narrow layers with dedicated negative tests.
- Field read result is one native transcript field (`[32]` widths, 256-bit constraint, pre-existing semantics); evidence widths `[1; 31]` / `[32]` pinned on v2m0/v2m1/v3m0.
- JS `BigInt ↔ {kind: "field", decimal}` round-trip is consistent for call args, executor `fromValue`, and map readback encoding.

---

## Resolution (Applied on `midnight/rebased-uplc-20261110`)

1. **`P1` (`proof_adapter` enrollment wording in docs)**: Narrowed `USAGE.md`, `lode/CURRENT-LIMITATIONS.md`, `lode/GAPS.md`, and `lode/STATE.md` to state explicitly that the standalone Rust audit `proof_adapter` (`c1-bytes32-field-v1` in `map_registry.rs`) enrolls standalone `insert-unit`, while `Field` `present-read`, `insert-present-read`, and multi-entry contracts prove via the Direct ZKIR transcript + JS/product runtime.
2. **`P1` (unchanged `src/midnight_product_values.ml` noted)**: Acknowledged; `src/midnight_product_values.ml` already handled 1-arg `Bytes<32>` and 2-arg `Bytes<32>` + `Field` entries generically and is locked down by the new 3-entry test suite in `test/midnight_product/cli/test_product_values.ml`.
3. **`P2` (`direct_executor_template.ml` layering)**: Documented the intentional layering at `src/midnight/direct_executor_template.ml:387` (broad structural/type audit in `Direct_executor_template`; exact C1 query-shape parity enforced by `Midnight_map_policy.classify_field_circuit` and `runtime/midnight/map-capability.mjs`).
4. **`P2` (`cabol_map_adapter.ml` `parse_map_read`)**: Tightened `parse_map_read` in `of_field_map` (`src/midnight/cabol_map_adapter.ml:214`) to require `key.storage = M.Linkage && type_of_decl key = Some Bytes32` up front, and documented why both `map.lookup(key)` (emitted by `Midnight_ir` from CABOL `MAP(KEY)`) and `map(key)` (`Map_input_lower` round-trip) are matched.

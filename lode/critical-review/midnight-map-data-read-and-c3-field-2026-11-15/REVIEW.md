# Independent Senior Review — `MAP-DATA-READ` `proof_adapter` Enrollment & Witness-Guarded `Map<Bytes<32>, Field>` (`c3-map-guarded-bytes32-field-v1`) (2026-11-15)

> **Provenance Note:** `codex exec -m gpt-6-astra -s read-only` was attempted first and exited due to workspace credit exhaustion (`ERROR: Your workspace is out of credits. Ask your workspace owner to refill in order to continue.`); per `AGENTS.md` ("Record actual reviewer identity; never silently substitute for an explicitly requested reviewer"), an independent read-only `muse exec` session (`Muse Code powered by Meta Muse Spark`) reviewed `94d1e502d..896b5e728`. Verbatim output is preserved below, followed by the resolution log.

---

## Verdict: `CHANGES_REQUESTED`

One latent request-layer soundness gap must be closed before controller certificates land. Everything else verified.

## Findings

### MEDIUM — Non-canonical `Field` payload / initial-state accepted on `DATA` insert path

- [map_request.rs:596-599](src/midnight_audit/proof_adapter/src/map_request.rs) `payload` parses via `parse_key_hex` with no `is_canonical_field` check, unlike `claimedFieldValue` at [map_request.rs:603-612](src/midnight_audit/proof_adapter/src/map_request.rs).
- [map_request.rs:651](src/midnight_audit/proof_adapter/src/map_request.rs) `update_registry` accepts that unchecked `payload` with no claim to inherit canonicity from (contrast `insert_and_read_registry` at [map_request.rs:693-697](src/midnight_audit/proof_adapter/src/map_request.rs) where `payload == claimed` inherits `< p`).
- [map_request.rs:370-372,408-412](src/midnight_audit/proof_adapter/src/map_request.rs) `check_public_initial_state` maps `Field` via `parse_key_hex` with no canonical check; [map_adapter.rs:497-498](src/midnight_audit/proof_adapter/src/map_adapter.rs) `field_element` packs raw bytes with no `Fr` check.
- Exploit/edge: raw request with `payload = p` (`0100…fffe…ed73`) validates for `update_registry`, builds a 5-op row via [map_adapter.rs:1496-1499](src/midnight_audit/proof_adapter/src/map_adapter.rs), and replays. Reads enforce canonical via `claimedFieldValue`, so the ledger ends up holding `p mod p = 0` while the request stated `p` — insert bytes ≠ read bytes. Currently not genuinely provable (prover/verifier placeholders fail closed at [map_adapter.rs:1756-1771](src/midnight_audit/proof_adapter/src/map_adapter.rs)), so latent; fix by applying `is_canonical_field` to `payload` and `Field32` initial-state values at the request boundary.

### LOW — Readiness inventory understates admitted guarded shapes

- [mzkr_readiness_inventory.ml:89-90](src/midnight/mzkr_readiness_inventory.ml) says “`guarded-insert-present-read` plus unguarded helpers”. The enforced capability admits three guarded shapes: `guarded-insert-unit`, `guarded-present-read`, `guarded-insert-present-read` — confirmed in [midnight_map_policy.ml:1410](src/midnight/midnight_map_policy.ml), [map-capability.mjs:101-103](runtime/midnight/map-capability.mjs), and `USAGE.md`/`GAPS.md`/`STATE.md` (correct). Fix the inventory line to list all three.

### NIT — `check_circuit_shape_binding` is width-agnostic by design

- [map_adapter.rs:398-432](src/midnight_audit/proof_adapter/src/map_adapter.rs) dispatches on op-count only, so 9 Field ops bind the integer `insert5-read4` shape. Safe because `prove_map_and_verify` at [map_adapter.rs:1945](src/midnight_audit/proof_adapter/src/map_adapter.rs) and [map_adapter.rs:2003](src/midnight_audit/proof_adapter/src/map_adapter.rs) always runs `validated_typed_programs` next, which refuses cross-profile with `map-program-mismatch` (pinned by test). Consider adding a width/profile check to the shape gate for defense in depth.

### NIT — `Map_privacy_input` Field branches rely on span-binding for key type

- [map_privacy_input.ml:207-235](src/midnight/map_privacy_input.ml) checks `same_id`/`same_span`/name but no explicit `Bytes32` assertion on the map key. Safe today because [map_input.ml:186-250](src/midnight/map_input.ml) admits only `Bytes32` keys and `Field` values on a `Field` ledger, and the privacy key is pinned `Public_argument Bytes<32>` at [map_privacy_input.ml:126-129](src/midnight/map_privacy_input.ml). An explicit type assert would harden against future `Map_input` relaxation.

## Verified invariants

- Canonical `claimedFieldValue`: `Fr::from_le_bytes` (`< p`) enforced on every circuit at request validation and defense-in-depth in `proof_return_bytes` ([map_adapter.rs:1915-1928](src/midnight_audit/proof_adapter/src/map_adapter.rs)); `p`/`ff*32`/`ab*32` refuse, `p-1`/small values accept.
- 32-byte return transcript: `check_map_return_boundary` requires `Field` + length 32 for `Field` rows, `Uint<64>` + 8 for integer rows, absent/zero for `[]` ([map_adapter.rs:1850-1873](src/midnight_audit/proof_adapter/src/map_adapter.rs)); `proof_return_bytes` emits exactly the canonical claim or refuses cross-kind claims.
- Golden/enrollment sync corroborated two ways (`sha256sum` + `python hashlib` vs registry constants): source `af2f…`, ABI `ab76…`, exec `6b2b…`, bzkir `5307…`/`96a9…`, text `67a5…`/`4fb6…`, layout `795a…` = `sha256("0:registry:d2;")`; prover/verifier slots equal label-hash placeholders `9778…`/`2d68…`/`c117…`/`37cf…`, fail-closed in `resolve_map_artifacts`.
- 6-row inventory (`MAP-READ-JS` ×2, `MAP-INSERT-ABI`, `MAP-DATA-INSERT`, `MAP-DATA-READ` ×2) with `insert5-read4`/`read4`/`Field` and 32/32 widths; `lookup_enrollment` fails others with `map-enrollment-missing`; `assert_enrollment_row_complete` pins width/profile/return coherence.
- OCaml guard soundness: prefix strictly `GET-LOCAL-WITNESS` → `persistent_hash("bboard:pk:", witness)` → `!=` + single-`fail` reject before first query; suffix aliases canonicalized via `origin` in both OCaml ([midnight_map_policy.ml:1392-1404](src/midnight/midnight_map_policy.ml)) and JS ([map-capability.mjs:1822-1838](runtime/midnight/map-capability.mjs)); derived/witness keys cannot satisfy the public-input key root; unguarded mutation rejected by suffix classifier.
- JS/OCaml parity: `CABOL_MIDNIGHT_MAP_READS=1` gating, single `Bytes<32>` witness callback invariants, `c1` vs `c3` disambiguation (zero vs one witness, 3 vs 6 shapes, `cell 0` + 32/32), key-first ordering — equivalent.
- All 5 frontends enforce one guarded entry, key-first `Bytes32` key, fixed `bboard:pk:` domain, single callback, and reject `Uint64` insert / scalar-privacy as map (CABOL via `cabol_map_privacy_adapter.ml:35-42` + downstream `Map_privacy_input.check`; AdaBasic/Karda/PasCard/CardaLog via `is_field_map` branches).
- `Uint64`-only RMW/transfer limitation accurately stated; `c3` Field has no arithmetic RMW, `ZKIR v2+v3` c3 coverage pinned by `guarded-field-v2/v3` bundles.

---

## Resolution Log

1. **MEDIUM — Non-canonical `Field` `payload` / `initialState` on `DATA` insert path (RESOLVED)**:
   - Enforced `is_canonical_field` (`Fr::from_le_bytes(&bytes).is_some()`, `< p`) on both `payload` (`map_request.rs` `check_call_arguments`) and `InitialStateValue::Field32` (`map_request.rs` `parse_initial_value`), plus defense-in-depth `Fr::from_le_bytes` check in `map_adapter.rs` `field_element`.
   - Added `non_canonical_field_payload_and_initial_state_refuse` (`map_request.rs`) and `field_element_refuses_non_canonical_bytes` (`map_adapter.rs`) covering `p`, `ff*32`, `ab*32`, `cd*32` refusals and `p - 1` acceptance.
2. **LOW — Readiness inventory guarded shapes list (RESOLVED)**:
   - Updated `src/midnight/mzkr_readiness_inventory.ml` (`s5-mzk-k`) to list all three admitted guarded shapes (`guarded-insert-unit`, `guarded-present-read`, `guarded-insert-present-read` plus unguarded helpers).
3. **NIT — `check_circuit_shape_binding` width-agnostic op-shape gate (KEPT BY DESIGN)**:
   - Kept op-count/shape-only in `check_circuit_shape_binding` so cross-profile width mismatches continue to refuse with the pinned `map-program-mismatch` error code in `validated_typed_programs`.
4. **NIT — Explicit `Bytes32` key type assertion in `Map_privacy_input` (RESOLVED)**:
   - Added `map_key.value_type <> Map_input.Bytes32` check in `check_key_binding` and `check_privacy_key_identity` (`src/midnight/map_privacy_input.ml`).

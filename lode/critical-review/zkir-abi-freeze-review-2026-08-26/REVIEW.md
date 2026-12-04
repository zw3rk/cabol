# ABI v1 freeze review packet — execution status (S3)

**Date:** 2026-08-26
**Packet:** `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md:1285-1323`
("Phase 1 ABI Freeze Packet", 2026-07-18).
**Verdict (final, same day):** **FROZEN.** All five packet bullets verified;
the fixture matrix was completed on 2026-08-26 (nine positive goldens +
nine malformed replay fixtures with pinned machine failures). Sign-off
recorded in the design doc ("ABI v1 FREEZE SIGN-OFF (2026-08-26)").
The interim "not declared" verdict below is preserved for the record.

## Final matrix (2026-08-26)

| Family | Positive | Malformed |
|---|---|---|
| exact byte-vector public return | `pure_hash_commitment` ✓ | ✓ bytes-wrong-exact-width |
| read-only ledger read | `ledger_read_abi` ✓ | ✓ missing ledger snapshots |
| map-shaped boundary/replay rows | `map_insert_abi` ✓ | ✓ bytes-wrong-exact-width (map key) |
| witness-backed disclosure | `privacy_bulletin_board` ✓ | ✓ proof-setup missing witness return |
| scalar public return | `scalar_public_return` ✓ | ✓ integer-out-of-range (Uint<64>) |
| scalar Field public return | `field_public_return` ✓ | ✓ integer-out-of-range (field modulus) |
| ledger group-leaf read | `ledger_group_leaf_read` ✓ (`groupPath`) | ✓ snapshot payload shape violation |
| disclosed scalar ledger write | `disclosed_scalar_ledger_write` ✓ | ✓ integer-out-of-range (negative uint) |
| vector boundary | `vector_boundary` ✓ | ✓ bytes-wrong-exact-width |

All malformed rejections assert stable
`official-proof-runner-replay-*:<phase>:<section>:<boundary>` machine codes
via `Backend.official_replay_input_validation_json`
(`malformed replay fixtures rejected per family`, test_midnight.ml).

---

## Interim review (earlier the same day, preserved)

**Verdict then:** freeze NOT declared — fixture matrix incomplete.

## Bullet-by-bullet review

### 1. Public contract interface shape — COMPLIANT

Verified against `examples/midnight/privacy_bulletin_board.midnight/contract.midnight-abi.json`
(`cabol-midnight-abi-v1`):

- Circuit identity: `circuits[].sourceName` / `compactName` / `visibility`
  / `sourceLocation` / `proofRequired`.
- Ordered public arguments: `publicInputs`; return convention via
  `returnConvention` + `returns`.
- Ledger snapshot inputs: `ledgerReads`; ledger-write proof outputs:
  `ledgerWrites` + ordered `ledgerWriteEvents`.
- Group leaves carry `sourceName`, compact boundary name, and `groupPath`
  (present on `ledgerWrites[]` rows).
- Map boundaries carry key/value contracts via `mapBoundary` +
  `mapOf` on boundary rows (not scalarized).

### 2. Manifest/sidecar field agreement — COMPLIANT

`contract.midnight-abi.json`, `contract.midnight-artifacts.json`,
`contract.proof-artifacts.json`,
`contract.midnight-proof-runner-replay.json`, and `diagnostics.json` share
target/backend-mode/ABI-version identity fields; every written artifact
records byte length + MD5/SHA-256 with `matchesExpectedContentDigest`
self-checks (`backend.ml:789-859`); failure rows use stable
phase/code/locationKind/redaction machine fields
(`replay_file.ml:220-227`). Asserted by the midnight suite (570 tests OK at
2026-08-26 baseline).

### 3. Golden fixtures — INCOMPLETE (the blocker)

Required: ≥1 positive AND ≥1 malformed fixture per boundary family,
asserting ABI sidecar rows **and** manifest/proof-index projections.

| Family | Positive | Malformed |
|---|---|---|
| exact byte-vector public return | `pure_hash_commitment` ✓ | ✗ |
| read-only ledger read | `ledger_read_abi` ✓ | ✗ |
| map-shaped boundary/replay rows | `map_insert_abi` ✓ | ✗ |
| witness-backed disclosure | `privacy_bulletin_board` ✓ | ✗ |
| scalar public return | `scalar_public_return` ✓ (2026-08-26) | ✗ |
| scalar Field public return | `field_public_return` ✓ (2026-08-26) | ✗ |
| ledger group-leaf read | `ledger_group_leaf_read` ✓ (2026-08-26; rows carry `groupPath`) | ✗ |
| disclosed scalar ledger write | `disclosed_scalar_ledger_write` ✓ (2026-08-26) | ✗ |
| vector boundary | `vector_boundary` ✓ (2026-08-26) | ✗ |

2026-08-26 update: the five missing positive families were added and frozen
(`CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1` regeneration mode in
`assert_midnight_abi_golden_matches`; strict compare otherwise). Byte-vector
disclosed writes are additionally covered positively by the bulletin board
(`current_message`, `author_public_key`). Remaining for freeze: malformed
variants for every family (pinning refusals at ABI level), plus a dedicated
Field disclosed-write positive if desired beyond the scalar one.

### 4. Error reporting expectations — COMPLIANT

Machine fields (phase, code, circuit, boundary section/name, payload shape,
redaction, source span/artifact path, human message) exist across compile,
input-adapter, proof-setup, proof-output, verifier-reject,
emitter-unsupported, external-tool, stale-artifact, and comparison failures;
adapter/proof-setup failures stop before proof generation (phased gates).

### 5. Compatibility expectations — DECLARED, UNTESTED BY FIXTURES

No silent aliases (`PLUTUS-UPLC-V3` rejected, reversed disclosure refused
with fix-it, byte/scalar reinterpretation refused, raw map scalarization
refused). Post-freeze migration rule recorded in the design doc. What is
missing is negative *fixtures* pinning these refusals at ABI level.

## Decision (superseded same day by the final verdict above)

1. ~~Do **not** stamp schema 3 as frozen today.~~ → completed: positives and
   malformed variants landed; freeze signed off 2026-08-26.
2. Remaining S3 work (in order): add missing positive families first
   (scalar return, Field return, group-leaf read, disclosed writes, vector),
   then one malformed variant per family, each asserting ABI rows +
   manifest/proof-index projections; then re-run this review and record the
   dated freeze sign-off in the design doc. → DONE.
3. No raw ZKIR emission broadening until that sign-off (standing rule).
   The sign-off now exists; broadening still requires closed semantics per
   design-doc row 2 and real-serializer validation per shape.

# ABI v1 freeze review packet — execution status (S3)

**Date:** 2026-08-26
**Packet:** `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md:1285-1323`
("Phase 1 ABI Freeze Packet", 2026-07-18).
**Verdict:** **freeze NOT declared.** Four of five packet bullets are
implemented and machine-checked at HEAD; the golden-fixture matrix is
materially incomplete, so declaring schema 3 frozen now would violate the
packet's own "machine-checkable rather than inferred from the current
emitter" rule. Per-family gaps listed below are the remaining S3 work.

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

## Decision

1. Do **not** stamp schema 3 as frozen today.
2. Remaining S3 work (in order): add missing positive families first
   (scalar return, Field return, group-leaf read, disclosed writes, vector),
   then one malformed variant per family, each asserting ABI rows +
   manifest/proof-index projections; then re-run this review and record the
   dated freeze sign-off in the design doc.
3. No raw ZKIR emission broadening until that sign-off (standing rule).

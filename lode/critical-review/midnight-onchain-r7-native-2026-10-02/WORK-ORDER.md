# WORK ORDER — On-chain demo: R7 512-unrolled loop via native direct-ZKIR (the demo compactc cannot do)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** User-directed: "run the on-chain example with the
native direct-zkir route." Runs after the flip + parity lanes.

## Goal

Deploy and call an R7 loop-family contract on PREPROD via the native
(compactc-free) direct route — a 512-unrolled-circuit deployment that
the managed route CANNOT reproduce today (compactc 0.31.1 depth wall,
CURRENT-LIMITATIONS §8). This is the definitive native-route capability
demonstration.

## Step 0 — funding gate (STOP-and-report)

Same wallet as G5 (`mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`).
Check spendable balance/dust first with the G5 `balance-check.mjs`
recipe; dust accrual made G5 fee-positive, but verify. STOP with the
exact shortfall if insufficient.

## Recipe

- Family: `r7_dyn_until` preferred (smallest: 25103 B bzkir, k=16,
  48229 rows) — keys already exist and are controller-verified in
  `build/midnight-r7-guard-range/keys/` (controller re-ran
  `zkir compile` → byte-identical verifier). `r7_dyn_varying` as
  fallback if until hits a shape constraint.
- Compile the contract with the post-flip DEFAULT backend (no
  `--midnight-backend` flag) — record that the new default produced
  the deployed package; digest-compare against the explicitly-flagged
  compile.
- G5 harness recipe (`lode/critical-review/midnight-g5-preprod-direct-
  2026-10-02/` + the 2026-09-30 harness): proof-server
  `midnightntwrk/proof-server:8.0.3` (container
  `midnight-testnet-proof-server`, port 6300), deploy, call the
  circuit with concrete witness inputs (e.g. limit=3 and the trap
  input if the platform allows observing the assert failure),
  readback/indexer verification. Adapt `run.mjs`/`board.mjs` patterns
  to a stateless circuit (return-value readback instead of ledger
  state); vendored-executor lesson from G5 §3 applies (single
  testnet-spike module instance).
- Record everything: tx ids, block heights, indexer-verifiable
  evidence (contract address + block-height queries — SDK txId ≠
  indexer hash, per G5 record), proof blobs + sizes, k/rows, fee/dust
  deltas with the upper-bound honesty note.
- Honest-failure rule: if a stateless/pure-compute circuit hits a
  platform deployment constraint, STOP with full evidence — do NOT
  patch src in this lane.

## Acceptance

- Deploy + call confirmed on preprod, indexer-verified by the
  controller independently; proof blobs persisted with
  `midnight:proof-versioned` magic; container stopped+removed;
  EVIDENCE.md in the dossier with the full transcript and the
  "compactc cannot compile this circuit" context paragraph (depth-wall
  numbers: N=10→0.3 s, N=20→timeout, 512 unrolled).

## Boundaries

Writes: `build/midnight-onchain-r7/` + dossier dir. No src/ changes.
Container cleanup mandatory. Never print secrets (redact per G5
precedent). Load discipline.

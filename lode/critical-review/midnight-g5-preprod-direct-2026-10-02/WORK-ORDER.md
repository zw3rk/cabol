# WORK ORDER — G5: Preprod full cycle for the DIRECT route (compactc-free)

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (controller commits after verification).

## Goal

Prove the compactc-free direct route end-to-end on Midnight PREPROD:
compile the privacy bulletin board via the `official-direct-zkir`
backend (the Lane X backend-emitted package) → deploy with REAL proofs
→ execute post/clear → verify state transitions on-chain via the
preprod indexer. This is the preprod equivalent of G4 (devnet full
cycle, `3c6f8ea71`) and moves Lane V's devnet-proven parity
(`34a72438e`) to preprod, closing the direct route's preprod leg.

## Step 0 — funding gate (STOP-and-report)

Wallet `mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`
(5000 tNIGHT dripped 2026-09-30, tx `001585fd…`; the 2026-09-30
managed-route deploy + calls spent fees from it). Check the spendable
balance FIRST using the 2026-09-30 harness recipe. If insufficient for
deploy + 2 calls, STOP and report the exact shortfall — the controller
will ask the user to re-claim (faucet cap 5000 tNIGHT/address/day,
user-confirmed).

## Recipe

- Reuse `lode/critical-review/midnight-testnet-deploy-2026-09-30/`
  (WORK-ORDER / EVIDENCE / `harness/`): preprod endpoints, dust
  registration flow (registration block 2772749 precedent), local
  proof-server `midnightntwrk/proof-server:8.0.3` container
  (`midnight-testnet-proof-server`, port 6300), submission /
  confirmation / indexer-verification scripts.
- The ONLY change vs the 2026-09-30 spike: the contract package comes
  from the DIRECT route — compile
  `test/golden/midnight/privacy_bulletin_board/privacy_bulletin_board.cabol`
  with the `official-direct-zkir` backend (selectable since Lane X,
  `b9562d6b8`; layout-v2 key material, per-circuit proof-server-proven
  in Lane S, `2a4e131b5`). Do NOT use compactc anywhere in this lane.
- Record every tx id + indexer link; keep proof artifacts and response
  bytes on disk under build scratch; compare fee + behavior against the
  2026-09-30 managed-route baseline recorded in that dossier.
- Honest-failure rule: if the direct package misbehaves on preprod,
  STOP and dossier it with full evidence — do NOT patch `src/` in this
  lane.

## Boundaries

- Writes: `build/midnight-preprod-g5/` scratch + the dossier dir
  (`lode/critical-review/midnight-g5-preprod-direct-2026-10-02/`).
  No `src/` changes; no commits. Never touch `migration-ledger.json`
  or other campaigns' files.
- Proof-server container STOPPED and REMOVED at closeout (2026-09-30
  precedent: `docker stop` + `docker rm midnight-testnet-proof-server`);
  no other docker.
- Keys/seeds: reuse the existing preprod wallet material from the
  2026-09-30 harness; never print secrets into the dossier (redact per
  precedent).
- Load discipline: `dune build -j 1`; hold above 40 5-min avg.

## Acceptance (controller verifies HARD)

- Balance evidence recorded before any spend.
- Deploy tx + post tx + clear tx all confirmed on preprod, with
  indexer-verifiable ids/links; state transitions verified on-chain;
  direct-vs-managed fee/behavior comparison against the 2026-09-30
  baseline.
- EVIDENCE.md in the dossier dir records the full recipe deltas vs the
  2026-09-30 dossier (endpoints, package provenance incl. the exact
  backend selection + digests of the deployed package, proof-server
  lifecycle, cleanup proof).

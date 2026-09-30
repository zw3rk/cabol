# WORK ORDER — Lane P: proof plumbing (SMALL; prereq for G4)

**Date:** 2026-09-30 · **Implementor:** mus · **Controller:** kimi (architecture + supervision)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, §"Lane P"
(lines ~207-216). Configuration, not implementation (review item 6).
**Read first:** Lane E dossier
`lode/critical-review/midnight-direct-executor-2026-09-30/` (G3 GREEN,
committed `0fd5ec61e`) — esp. §4 module acceptance (the provider wiring
pattern that already passed off-chain) and §6 reproduction.

## Mission

Wire the **installed, devnet-proven** proof providers for the direct
(compactc-free) route and prove the full proving path works with Lane E's
executor + Lane K's G1 layout — off-chain, against a local proof-server
8.0.3 container. This is the G4 rehearsal: everything except chain
submission.

## Tasks

1. **Providers wired:** `NodeZkConfigProvider` reading the G1 layout
   (`build/midnight-direct/layout/bboard/{zkir,keys}/` — re-verify
   SHA256SUMS first) + `httpClientProofProvider` pointed at a local
   `midnightntwrk/proof-server:8.0.3` container (recreate; stop+remove at
   closeout). Show the wiring code (it should be small — if it grows, stop
   and report why).
2. **Live proof rehearsal:** using the Lane E executor + these providers,
   produce a **real proof** for a `post_message` call against a scripted
   ledger state (the conformance case-01 state is fine): the executor
   produces the preimage/transcript, the proof provider forwards it, the
   server returns a `midnight:proof-versioned:` payload. Record: HTTP
   status, proof bytes sha256 + size, wall time.
3. **Negative rehearsal:** the occupied-board call must fail client-side
   with BB-POST-001 BEFORE any proof request is issued (no server round
   trip — assert on the provider call count). Record.
4. **Route A note:** one paragraph in the dossier — the in-process
   IR-2.1-capable Route A prover remains the audit-line-only path
   (currently commit-only; generalization = small/medium). No work, just
   the honest status paragraph.
5. **Dossier:** `EVIDENCE.md` here: wiring listing, rehearsal evidence
   (requests/responses, digests, timings), the negative-path proof, G4
   readiness statement.

## Acceptance

- Real proof from proof-server 8.0.3 for a Lane-E-executed `post_message`
  call using only G1 layout bytes + npm providers (no compactc).
- Negative path proven to short-circuit client-side.
- Everything G4 needs is demonstrated except chain submission.

## Boundaries

- Scratch under `build/midnight-direct/proving/`; **no `src/**` or
  `test/` changes**; no compactc; **no git commits**; docker cleanup at
  closeout; loadavg discipline (`sysctl -n vm.loadavg`, hold heavy steps
  if 5-min avg > 40).
- If a provider API forces a shape the executor can't produce, STOP and
  report the exact mismatch (possible small Lane E follow-up — do not
  patch around).

## Report

Stop and report when done (expected small) or on the provider/executor
mismatch above. Then G4 dispatches: full compactc-free cycle on devnet
with real proofs and on-chain verification.

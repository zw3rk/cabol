# WORK ORDER — Lane V: parity & semantic equivalence (managed route vs direct route)

**Date:** 2026-10-01 · **Lane:** V of `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md`
(MEDIUM; needs E+K — both landed and then some: S/G4/X are all GREEN).
**Implementor:** mus · **Controller:** kimi · **No commits** (working tree
only; controller commits after verification).

## Mission

Same CABOL source (`privacy_bulletin_board.cabol`), both compilation
routes, same devnet cycle, compare the **on-chain observable behavior**.
This is the parity record the plan requires before G5 and before any
default-mode flip proposal.

## Equivalence basis (controller-owned, per CURRENT-LIMITATIONS §4)

Byte-equality of transactions is impossible (proofs randomize; the two
routes produce different circuit text by design). The equivalence basis
is therefore **observable behavior equivalence**, per step:

1. **State transitions**: initial vacant → occupied after POST → cleared
   after CLEAR, verified by indexer readback at each step on BOTH routes
   (same decoded ledger shape: board_status, current_message,
   author_public_key).
2. **Reject semantics**: BB-POST-001 short-circuits client-side on both
   routes with the same error shape and zero proof-server contact.
3. **Witness derivation**: the derived author public key is identical
   across routes for the same witness secret (G4 already showed direct
   matches the compactc spike — re-verify in this lane's paired runs).
4. **Proving behavior**: both routes produce proofs accepted by
   proof-server 8.0.3 and verified on-chain (tx confirms). Record proof
   sizes, timings, and server counters per route.
5. **Gas-relevant events**: record tx fees/costs per step per route if
   the devnet surfaces them (indexer or node RPC); if not surfaced,
   record that honestly as not-available, with proof sizes + timings as
   the cost proxy.
6. **Message payload integrity**: the posted bytes round-trip identically
   on both routes.

## Protocol

- **Direct leg**: reproduce the G4 cycle verbatim (harness copies in
  `lode/critical-review/midnight-direct-fullcycle-2026-10-01/harness/`;
  backend now emits the package itself post-Lane-X — use the
  backend-emitted package, not the G4 scratch copy, so parity exercises
  the shipped path).
- **Managed leg**: the compactc-managed route
  (`CABOL_MIDNIGHT_COMPACTC` handoff → compactc 0.31.1 → midnight-js),
  reusing the devnet spike harness
  (`lode/critical-review/midnight-devnet-deploy-2026-09-30/` harness).
- Fresh docker devnet for the lane (container prefix `parity-`); run both
  legs against the SAME devnet instance sequentially, direct leg first,
  managed leg second, with the same inputs (same message bytes, same
  witness secret, same wallet seed pattern).
- Record everything into a run log per leg (the G4 JSONL pattern).

## Deliverables

1. Run logs + per-step evidence on disk under
   `build/midnight-direct/parity/` (git-ignored scratch).
2. Dossier `lode/critical-review/midnight-direct-parity-2026-10-01/EVIDENCE.md`:
   the parity table (per equivalence-basis row: direct result, managed
   result, MATCH/DIVERGE + why), an honest divergences section (expected:
   instruction counts, artifact digests, timings, fees if any — each with
   a stated reason), and the **advisory-gate flip proposal** per the
   plan: a written recommendation on whether `official-direct-zkir`
   should become the default backend mode, with the evidence for and
   against (known limits: MZK-K upstream-blocked, R7 loops open,
   map-insert/index-access legacy carve-outs, mainnet untested). The
   decision itself is the controller's + user's — you propose, you do
   not apply.
3. Docker cleanup at the end (`parity-*` containers + volumes removed).

## Boundaries

- **No `src/**` or `test/**` changes.** If a genuine divergence looks
  like a bug (not an expected shape difference), STOP and report with a
  minimal repro — do not fix in this lane.
- Harnesses may be copied/extended under `build/midnight-direct/parity/`
  only. SDK deps via the spike-pinned tree (Lane D/G4 pattern).
- Load discipline: `sysctl -n vm.loadavg`; hold heavyweight steps above
  40 (5-min avg). Docker serialize.

## Acceptance (controller verifies HARD)

- Both legs' full cycles confirmed on-chain with readbacks (6 txs total:
  deploy/POST/CLEAR × 2), digests + tx ids + blocks recorded.
- Parity table complete; every DIVERGE has a stated reason; the
  flip proposal is written and evidence-backed.
- Containers removed; tree clean except dossier.

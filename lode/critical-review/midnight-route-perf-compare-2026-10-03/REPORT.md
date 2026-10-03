# Lane PERF — REPORT: direct vs compact-managed route comparison

**Date:** 2026-10-03 · **Status:** COMPLETE — citation phases
complete; §1 direct compile medians final (30/30 clean cells, 6/6
circuits × 5 runs, per-cell load1 < 40). Pending user verification
+ commit.

## Question

"Do we have perf numbers for direct/non-direct paths?" — Yes, now in
one place, with honest provenance. Short version:

| dimension | direct (official-direct-zkir) | managed (compact-managed-zkir) |
|---|---|---|
| compile (bboard, this host) | 1.597 s median time-to-fail-closed (5/5) **[FRESH]** | toolchain missing; IR+Compact emission 0.57 s **[FRESH probe]**; compactc ~0.25 s on dossier host **[CITED]** |
| compile (R7 512-unrolled) | until 99.5 s / varying 203.8 s / if_defer 380.0 s medians time-to-fail-closed (5/5 each) **[FRESH]** | compactc timeout 120 s, no output **[CITED]** |
| compile (inspect, this host) | tally 1.243 s / replacing 1.347 s medians (5/5 each) **[FRESH]** | (no dossier compactc cells for inspect circuits) |
| bboard keys/proofs | prover ~2.82 MB, verifier 2119 B, proofs 4508 B **[CITED trees]** | prover ~2.82 MB, verifier 2119 B, proofs 4508 B **[CITED trees]** |
| bboard zkir | 2029–7600 B JSON / 150–449 B bzkir by era+minor **[CITED]** | 3963–4662 B JSON / 242–279 B bzkir **[CITED]** |
| R7 keys | bzkir 25 KB, prover 16.9 MB, verifier 1351 B **[CITED]** | DO NOT EXIST (compactc wall) |
| /check + /prove (8.0.3) | 10–30 ms + ~2.0–2.6 s **[CITED]** | 4.0 s prove (Lane P compact keys) **[CITED]** |
| on-chain legs (bboard cycle) | 3 txs, `SucceedEntirely`, 4508 B ×2 proofs **[CITED]** | 3 txs, same readbacks **[CITED]** |
| on-chain fees / tx bytes | NOT RECORDED anywhere (dust upper bounds only) | NOT RECORDED anywhere |

## Caveats (binding — restated from EVIDENCE §5 + §0)

1. **Fresh compile times are time-to-fail-closed** (exit 1, gate
   tools absent), not time-to-trusted-artifacts. The R7 direct
   numbers measure CABOL-side unroll+emit, never keygen/proving.
2. **Managed compile column is environmental** on this host
   (compactc absent). Dossier compactc numbers are another
   host/date (compactc 0.31.1, 2026-10-01) — cross-column timing
   comparison is indicative at best.
3. **Sizes are not apples-to-apples across (route, IR minor,
   shape-era).** Managed = IR 2.0 always. Direct = 2.1 by default,
   2.0 under `CABOL_MIDNIGHT_IR_MINOR=0` (G5 shipped minor-0).
   G4-era direct (3 inputs, 130 instrs) vs minor-era direct
   (6 inputs, 43 instrs) are different circuit shapes — era
   dominates the size deltas, not the route.
4. **No fee/size claim is supportable** for either route: no
   dossier records exact per-leg fees or tx byte sizes.
5. **Load sensitivity:** even sub-gate load shifts R7 compile
   times ~2× (§1a). Every fresh cell carries its load context.
6. **Managed R7 is absence, not a number:** compactc cannot
   produce R7-512 artifacts at all (depth wall, upstream) — the
   strongest route asymmetry in the data, and it favors direct
   (direct at least emits + deploys; proving R7 remains blocked
   on stateless-unprovable, a platform constraint).

## Environmental gaps (what would need tooling to close)

- Trusted-artifact compile times (both routes): needs gate tools
  (direct) / compactc (managed) on the measurement host.
- Fresh /check + /prove latencies: needs proof-server 8.0.3 up.
- Exact fees + tx byte sizes: needs indexer re-query of the
  recorded tx hashes (indexer down) or a fresh instrumented run
  (new submissions NOT authorized this lane).

## Files

- `EVIDENCE.md` — full tables, commands, load ledger.
- `perf.json` — every datum with `provenance` (`fresh` |
  `cited:<path>`), this file's tables derive from it.
- Scratch: `SCRATCH/midnight-perf-2026-10-03/` (scripts, CSVs,
  420-row inventory TSV).

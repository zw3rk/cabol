# WORK ORDER — R7 unroller investigation: unrolled PERFORM loops never converge (CURRENT-LIMITATIONS §6)

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (working tree only; controller commits after verification).

## The bug (§6, found by Lane E smoke 2026-09-30)

Unrolled `PERFORM VARYING`/`UNTIL` exec-IR never converges for ANY inputs.
Mechanism (traced to values by Lane E,
`lode/critical-review/midnight-direct-executor-2026-09-30/` EVIDENCE §5):
the UNTIL test samples `idx` **before** the `FROM start` assign in program
order, so the test folds to a loop-invariant; all 512 unrolled iterations
evaluate against the stale sample and the `PERFORM-UNROLL-LIMIT` guard
always fires. Minimal repro: `r7_dyn_varying` with `[9,1,5]` (COBOL
TEST-BEFORE would run zero iterations). Affects `r7_dyn_varying`,
`r7_dyn_until`, `r7_dyn_if_defer` (same shape). Golden tests pass because
they pin artifacts, not runtime behavior.

## Mission

1. **Own the root cause to a specific layer.** Two candidate owners from
   §6's open question: (a) the backend unroller shape (ZKIR side equally
   affected — verify via zkir VM run), or (b) the Lane R exec-IR
   interleave order (`>` row's closure emitted before the idx-init
   assign). Determine WHICH layer(s) produce the stale sample, with
   file:line evidence. If BOTH emit the bad order from a shared upstream
   shape, trace to the shared source.
2. **Fix it at the correct layer(s).** COBOL semantics: TEST BEFORE
   evaluates the UNTIL condition before each iteration (including before
   the first, after FROM initialization). The fix must preserve
   TEST-BEFORE semantics for zero-iteration cases and TEST AFTER if/when
   the surface supports it. Keep the 512 unroll limit as a guard, not a
   semantic.
3. **Convergence tests.** Add runtime-level convergence tests for all
   three families (exec-IR via the Lane E executor harness; ZKIR side via
   zkir VM run if the host tooling allows, else via the executor against
   the wire program — state honestly which). The golden-artifact pins stay;
   these are NEW behavioral tests: zero-iteration case, normal-iteration
   case, and the limit-guard case.
4. **Suite green** under default and `CABOL_MIDNIGHT_IR_MINOR=0`
   (test-31 WO-excepted convention stands).

## Boundaries

- Allowed writes: `src/midnight/**`, `test/test_midnight.ml`,
  `test/golden/midnight/**`, dossier dir, `build/midnight-direct/r7/`
  scratch. If the root cause lands OUTSIDE src/midnight (e.g. the shared
  CPS/wire layer), STOP and report with file:line evidence — that crosses
  into substrate the Plutus/UPLC line also consumes, and the controller
  coordinates that change.
- No commits. Dossier:
  `lode/critical-review/midnight-r7-unroller-2026-10-01/EVIDENCE.md`.
- Load discipline: `dune build -j 1`, hold above 40 5-min avg.
- This is the strongest single blocker on the default-flip proposal
  (Lane V dossier §5) — precision over speed.

## Acceptance (controller verifies HARD)

- Root cause stated with file:line evidence and the owning layer(s) named.
- Fix green: the three families converge at runtime for the zero-iteration
  and normal cases; limit guard still fires on genuine non-convergence
  (negative test).
- Suite green both configs; dossier records which runtime(s) demonstrated
  convergence and which were out of tooling reach.

# WORK ORDER — R7-FOLLOWUP: direct-ZKIR candidate value wires collapse for reassigned names (CURRENT-LIMITATIONS §8)

**Date:** 2026-10-01 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (working tree only; controller commits after verification).

## The defect (CURRENT-LIMITATIONS §8, found by R7 WO §12)

The R7 stale-sample fix (D1, `d87cf8601`) gave the direct-ZKIR candidate
distinct *test* wires per unrolled generation, but **value wires stay
collapsed**: `role_for_value` (`src/midnight/direct_zkir_plan.ml:3483`)
labels any `Working` decl with an initial value `"constant"` without
consulting assignments (`idx`/`total` are `role=constant` despite having
513/512 `wire.assign` defs in `run.zkir.candidate`), and
`build_wire_data` (`src/midnight/direct_zkir_draft.ml:203`) keeps one
wire per compact name, so per-iteration values of a reassigned temp
collapse onto a single candidate wire. A future serializer fed this
candidate would miscompile or reject. Nothing executes the candidate
today (`official-zkir=false`; IrSourceJson refused fail-closed via
`official-irsource-source-perform-varying-dynamic-unroll-not-lowered`,
`src/midnight/direct_zkir_emit.ml:13392`), so **no runtime is affected
today** — this blocks *flipping the R7 loop families to the direct ZKIR
path*, which is part of closing the Lane V flip gate.

## Mission

1. **Confirm the root cause file:line** (the two sites above; also find
   every consumer that assumes one-wire-per-name for values).
2. **Implement SSA value-versioning for reassigned Working names in the
   direct-ZKIR candidate**: value-version threading in the draft
   (`build_wire_data`) + the `role_for_value` fix in the plan, mirroring
   the D1 generation discipline (program-point clock; reassigned names
   only). ZKIR wires are single-assignment by nature — each versioned
   value wire must be defined exactly once; state the invariant and test
   it. Hard requirement: circuits **without** reassignment keep
   byte-identical candidates (zero churn outside R7-style families).
3. **Re-evaluate the refusal.** With value wires versioned, decide per
   evidence whether `direct_zkir_emit.ml` may now ACCEPT the R7 loop
   families (`official-direct-zkir`), or must keep refusing with a
   narrower reason. Note: compactc cannot serve as an oracle here (the
   FU2 depth wall blocks all three R7 `.compact` files), so acceptance
   requires structural soundness evidence instead: SSA invariant tests,
   per-generation wire distinctness pins, consistency between the
   versioned candidate and the (green, exec-side-verified) exec-IR, and
   the Lane X serializer either handling the new shape or refusing it
   loudly. If acceptance cannot be evidenced, keep the refusal and say
   precisely what is missing.
4. **Tests.** New hermetic group pinning: versioned value wires per
   assignment generation for `r7_dyn_varying`/`r7_dyn_until`/
   `r7_dyn_if_defer` candidates; the single-assignment invariant; the
   zero-churn guarantee on non-reassigning circuits; the refusal/accept
   decision enforced per family.
5. **Suite green** under default and `CABOL_MIDNIGHT_IR_MINOR=0`
   (test-31 WO-excepted convention stands).

## Boundaries

- Allowed writes: `src/midnight/**`, `test/test_midnight.ml`,
  `test/golden/midnight/**`, dossier dir, `build/midnight-direct/**`
  scratch.
- If the fix needs changes OUTSIDE `src/midnight` (shared substrate
  consumed by the Plutus/UPLC line), STOP and report with file:line
  evidence — the controller coordinates.
- No commits. Dossier:
  `lode/critical-review/midnight-r7-followup-value-wires-2026-10-01/EVIDENCE.md`.
- `migration-ledger.json` and other in-tree dirt belong to other
  campaigns — never stage, never touch.
- **Load discipline (host under external contention):** `dune build -j 1`
  always; targeted `-only-test` runs freely; FULL suite runs only when
  5-min load average is under 40 — record load in the dossier. Never
  signal other users' processes (the Java/Lean load is other campaigns').
- The compactc depth wall (FU2 dossier §5) means NO compactc acceptance
  evidence exists for R7 families — do not burn time re-attempting it;
  bounded probes only if you need a specific typing question answered.

## Acceptance (controller verifies HARD)

- Root cause confirmed file:line; consumer census complete.
- SSA value-versioning implemented; single-assignment invariant stated
  and tested; per-generation distinctness pinned for all three R7 loop
  families; non-reassigning circuits byte-identical (audit).
- The refusal/accept decision per family is explicit, evidence-backed,
  and fail-closed where evidence is missing.
- Suite green both configs (full runs when load permits; targeted runs
  otherwise, with the full runs landed before controller commit).

# WORK ORDER — R7-on-direct: guard-trap IrSource lowering + Uint-add range policy

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits** (controller commits after hard verification).

## Context

R7 (`d87cf8601`) + R7-FOLLOWUP (`08a5262dd`) + R7-FOLLOWUP-2 (`a307891d7`)
brought the compact-route loop families to full unroll/verify/exec
convergence (9/9 exec authority). The DIRECT route still REFUSES all
three R7 loop families (M3 decision, recorded in
`lode/CURRENT-LIMITATIONS.md` §8). After the SSA versioning landed, the
refusal rests on exactly two grounds:

1. **Guard-trap has no IrSource lowering.** The unroll plans inject a
   `dynamic_loop_overflow_check` guard (`src/midnight/midnight_ir.ml`
   ~:6917) whose arms Reject (trap). `src/midnight/direct_zkir_emit.ml`
   :10522-10524 refuses those guard shapes, and :10678-10682 silently
   skips branch-arm Reject. There is no IrSource representation of a
   trap/abort today.
2. **Uint-add range policy unpinned.** The direct emitter's Uint `+`
   semantics must be pinned; the settled semantics is **exact-or-abort**
   (FU2 `compact_checked` cast semantics — value must fit or the
   circuit aborts), not wrapping.

This WO brings the three R7 loop families into the direct path — i.e.
the **IrSource lowering gap** — by implementing a faithful guard-trap
lowering and pinning the range policy.

## Missions (in order)

### M1 — Upstream idiom study (read-only, cited)

Study the pinned upstream trees for a faithful trap/abort + range-assert
idiom at the IrSource level: ledger-8 `b355195`, zkir `2.1.0`. Lane S
(`2a4e131b5`) cited `ir_vm.rs:221`, `ir.rs:430/439/194/111-116`,
`ops.rs:427-430`, `fab.rs:504/581/588` — verify those and find the
canonical way an IrSource program expresses abort/constraint-failure.
Record exact file:line citations from the pinned trees in the dossier.

**STOP rule:** if NO faithful guard-trap lowering exists at IrSource
level, STOP and report options (e.g. assert-false gadget, explicit
abort op, proof-unsatisfiable constraint). NEVER silently drop the trap
or lower Reject to a no-op — a lowered loop that cannot trap on
overflow is a semantic change and is forbidden.

### M2 — Guard-trap lowering

Implement the IrSource lowering for the `dynamic_loop_overflow_check`
guard in `src/midnight/direct_zkir_emit.ml` so branch-arm Reject lowers
to the M1 abort idiom. Lift the two unroll blockers (:10522-10524,
:10678-10682) ONLY for shapes whose guard lowered faithfully;
everything else stays fail-closed with an honest blocker reason.

### M3 — Uint-add range policy pin

Pin the direct emitter's Uint `+`/`*` range policy as exact-or-abort
(FU2 semantics, matching `compact_checked` `as Uint<64>` casts):
result must fit in the declared Uint width or the circuit aborts.
Verify the FU1 §5 cascade classifications (`wire-memory-unbound`,
`dependency-cycle`) either clear with this policy or remain with
honest, updated reasons.

### M4 — Per-family readiness re-evaluation

For each of the three R7 loop families: attempt the direct route.
Per family, produce a ready/blocked verdict with evidence. For any
family that reaches Ready, run the Lane X serializer validation
(`34a72438e` recipe) against its IrSource. State oracle limits
honestly: **no compactc comparison is possible** (compactc 0.31.1
depth wall — exponential spin on deep chains, recorded in
CURRENT-LIMITATIONS §8 and FU2 dossier); exec convergence 9/9 remains
the semantic authority. AUDIT: the exec-IR output for all families
must be byte-unchanged by this WO — prove it with before/after digests.

### M5 — Suite green

Full `test_midnight.exe` suite green in BOTH configs (default +
`CABOL_MIDNIGHT_DIRECT=1` or whatever the direct-forcing config is,
per existing suite convention). Full runs only when 5-min load < 40;
`dune build -j 1`; `-runner sequential`.

## Boundaries

- Writes: `src/midnight/**`, `test/test_midnight.ml`,
  `test/golden/midnight/**`, `build/` scratch, the dossier dir
  (`lode/critical-review/midnight-r7-irsource-guard-range-2026-10-02/`).
- STOP if a shared-substrate change (kernel/backend/common) appears
  necessary — report instead.
- No commits. Never touch `migration-ledger.json` or other campaigns'
  files. Load discipline as above.
- Pre-existing failures NOT yours to fix (record, don't chase):
  `generated-model-positive-renderers` property failure and the lexer
  `*`-before-column-20 quirk (both in `lode/GAPS.md`).

## Acceptance (controller verifies HARD)

- M1 citations present, from the pinned trees, verifiable.
- Guard-trap lowering: the `dynamic_loop_overflow_check` guard is
  present in the R7 loop families' IrSource with genuine reject/abort
  semantics (not elided); previously-refusing shapes now emit; other
  shapes still fail closed.
- Range policy pinned exact-or-abort with tests exercising the abort
  path (overflow aborts, in-range computes exactly).
- Per-family ready/blocker table; serializer validated for Ready
  families or loudly withheld with reason.
- Exec convergence 9/9 byte-unchanged (digests).
- Suite green both configs (controller re-runs independently).
- EVIDENCE.md in the dossier dir with all of the above.

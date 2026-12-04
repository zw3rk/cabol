# WORK ORDER — Root-cause: generated-model-positive-renderers property failure

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** GAPS.md 2026-10-01 entry (MEDIUM, test tooling,
correctness-suspect). User-directed ("all remaining gaps").

## Defect (as recorded)

`test_generated_properties.exe` fails at
`generated-model-positive-renderers` (seed 51888, iteration 0,
phase=source-only): scenario "midnight fixed-byte LENGTH OF renderer
length official immediate" expects rendered source to contain
`"op": "load_imm", "imm": "0000000000000020"`. Reproduced identically
at HEAD by the controller on 2026-10-01 (stash-isolated control run) —
pre-existing, unrelated to any recent lane. The midnight OUnit gate is
green including official-emitter golden pins, which points toward
harness-side expectation staleness (renderer text drift in an earlier
lane — Lane X official-emitter work is a candidate source) — but root
cause is NOT assigned; either a stale expectation OR a renderer
regression is possible. Full context: GAPS.md entry (lines 1-21).

## Missions (evidence decides)

1. **Reproduce + bisect the drift:** reproduce at HEAD at the recorded
   seed; then find WHEN the rendered text drifted (the load_imm
   immediate `…0020` vs what is rendered now). `git log -S` /
   `-G 'load_imm.*0000000000000020'` over `test/property/**` and the
   renderer sources; identify the lane/commit that changed the output
   without updating the expectation (or vice versa).
2. **Assign root cause honestly:** (a) STALE EXPECTATION — the
   renderer's current output is correct (verify against the OUnit
   golden pins and the renderer's own contract) and the property
   scenario's predicted string is outdated → re-pin the expectation,
   with a regression pin at default seed/count; or (b) RENDERER
   REGRESSION — the current output is wrong (violates the renderer
   contract or disagrees with the OUnit goldens) → fix the renderer,
   never the expectation. The OUnit official-emitter goldens are the
   semantic authority for which output is right; if the two harnesses
   disagree structurally, explain why in the dossier.
3. **Fix + regression pin:** property harness green at default
   seed/count AND at the recorded failing seed; add a pin preventing
   silent re-drift (the R11 entry's resolution shape is the model).
4. **Docs:** GAPS.md entry → RESOLVED with root cause named;
   CURRENT-LIMITATIONS cross-references updated if any.

## Acceptance

- Root cause named with commit-level evidence; fix on the correct
  side; property harness green (default + failing seed); OUnit suite
  still green both configs; dossier EVIDENCE.md.

## Boundaries

Writes: `test/property/**`, and — only if (b) is proven — the
renderer source under `src/midnight/**` (STOP and report first if the
fix reaches anywhere else). Dossier + build scratch. No commits.
`dune build -j 1`, load < 40 for full runs.

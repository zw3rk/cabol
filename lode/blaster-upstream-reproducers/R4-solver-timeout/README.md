# R4: solver-timeout vs tactic incompleteness on a match-heavy goal (upstream Blaster reproducer)

## Symptom (pre-lane-95 compiler; solver-timeout 3)

`CabolBlaster/Theorems.lean:51:186` — the `by` of the theorem — reports
`unsolved goals` with the whole obligation (long valid-context match
chain including the `None`/`NoOutputDatum` `True` clause) left by
`blaster (timeout: 3)`: the tactic returns without closing the goal and
without raising. Consistent with the solver answering unknown/timeout at
`timeout: 3` as much as with incompleteness — hence the larger-timeout
retry below.

Demonstrated here with the pre-lane-95 compiler (`4fe8fe68d`, the r4
HEAD): `project-base-t3/` + `threshold-signatures-base-t3.log`
(71 s wall, rc=1):

```
error: CabolBlaster/Theorems.lean:51:186: unsolved goals
```

## Larger-timeout retry (pre-lane-95 compiler; solver-timeout 30)

Rerun with `--blaster-solver-timeout 30` (bounds otherwise identical):
`project-base-t30/` + `threshold-signatures-base-t30.log` (48 s wall,
rc=1) shows the identical silent non-closure:

```
error: CabolBlaster/Theorems.lean:51:186: unsolved goals
```

t=3 outcome (no verdict, silent non-closure) vs t=30 identical: tactic
incompleteness rather than solver timeout. (Under the merged compiler
both now prove — see below.)

## Minimal input

- `source.cabol` —
  `test/contracts/blaster_threshold_signatures_predicate_accepts_theorem_test.cabol`
  (bare-ACCEPT program; true except through the S-02A datum-None slice).
- `project-base-t3/`, `project-base-t30/` — archived generated projects
  from the pre-lane-95 compiler (bounds in each `manifest.json`:
  prep-fuel 10000, solver-timeout 3 / 30, maxHeartbeats 80000000).
- `threshold-signatures-base-t3/t30.uplc`, `.log` — the failing
  demonstration logs.
- `project-t3/`, `project-append-t3/`, `project-t30/`,
  `project-append-t30/` + matching `.uplc` and logs — the same two
  fixtures regenerated with the merged compiler, which now PROVE
  (threshold t3 144 s / t30 75 s; append-bytestring t3 126 s / t30 61 s;
  all rc=0, `Built CabolBlaster.Theorems` in each log).

## Exact command

```
cabol compile test/contracts/blaster_threshold_signatures_predicate_accepts_theorem_test.cabol \
  -o proj.uplc --blaster proj \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 3   # or 30
scripts/run_blaster_manifest.sh proj \
  CabolBlaster.Prepared CabolBlaster.Obligations CabolBlaster.Theorems \
  CabolBlaster.Diagnostics
```

Bounds: per-module lake bound 1200 s (`BLASTER_LAKE_TIMEOUT_SECONDS=1200`).

## r5 outcome (merged compiler)

Under the merged lane-93 branch (lane 95 datum-None + lane 97 paid-to
codegen), the silent non-closure no longer reproduces: both
threshold-signatures and append-bytestring prove at t=3 and t=30. The
upstream tactic limitation (returning without closing and without
raising on this goal shape) is still demonstrated by the
`project-base-*` pair above; the instance is resolved by the compiler
change.

## Pins

PlutusCoreBlaster `0cc9b46`, CardanoLedgerApiBlaster `577e3eb`,
Lean-blaster `402f6d2` (`src/blaster_scaffold_internal.ml:6-13`; full
revs + vendor-tree sha256 in the R1 README). Lean toolchain
`leanprover/lean4:v4.24.0`. Pre-lane-95 CABOL generator `4fe8fe68d`;
merged CABOL generator `b71fa12b8` (keeps-hypotheses proof scripts;
generator byte-identical to r4's `9d9ebff80`, plus a pins-only re-pin
for merged lane-92/95 sources/codegen).

## Status

Not filed upstream. Do not file anything upstream (user decision
2026-11-14: keep them local).

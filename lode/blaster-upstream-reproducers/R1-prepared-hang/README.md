# R1: Prepared-phase optimizer hang (upstream Blaster reproducer)

## Symptom

`lake build CabolBlaster.Prepared` hits the 1200 s per-module bound while
`CabolBlaster.Spec` builds in ~6 s. Reproduced under the merged lane-93
branch: `policy-id-accepts.log`, `end R1-prepared-hang rc=124 secs=1201`
(shared slot). Same signature as rounds r1-r4.

The elaborator sits at ~0% CPU; the worker spins in
`Blaster.Optimize.updateLocalRewriteCache` recursion (r1 sample
characterization). Fuel-insensitive: prep-fuel 1000 and 10000 both hang.
Smallest confirmed fixture: policy-id-accepts, 5673 B compiled `.uplc`
(smallest of the 45 fixtures that time out in `Prepared`; size excluded
as the driver — a 6961 B fixture completes fast while this 5673 B one
hangs).

## Minimal input

- `source.cabol` — the CABOL fixture
  (`test/contracts/blaster_policy_id_accepts_theorem_test.cabol`, a
  MINTING bare-ACCEPT program whose theorem is true).
- `project/` — the archived generated project as CABOL emitted it
  (`CabolBlaster/Prepared.lean` + `Spec`/`Obligations`/`Theorems`/
  `Diagnostics`/`Optimize.lean`, `lakefile.lean`, `lean-toolchain`,
  `manifest.json` with exact bounds, `artifacts/`).
- `policy-id-accepts.uplc` — the compiled validator (5673 B).
- `policy-id-accepts.log` — the full bounded log.

## Exact command and wall-clock

Bounds: prep-fuel 10000, solver-timeout 3, maxHeartbeats 80000000,
per-module lake bound 1200 s (`BLASTER_LAKE_TIMEOUT_SECONDS=1200`).

```
cabol compile test/contracts/blaster_policy_id_accepts_theorem_test.cabol \
  -o proj.uplc --blaster proj \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 3
scripts/run_blaster_manifest.sh proj CabolBlaster.Prepared
```

Observed (log `policy-id-accepts.log`):
`Built CabolBlaster.Spec (6.5s)`, then
`Blaster Lake build CabolBlaster.Prepared timed out after 1200s`.

## Pristine deps (pins)

No CABOL patch was applied to the vendored Blaster: the runner's
`BLASTER_LAKE_*` patch flags default off, and generation logged
`skip product Optimize landings; Blaster package not present`.
Vendor-tree sha256 (from the r4 generation provenance record):

- PlutusCoreBlaster rev `0cc9b4604afc33eb3df9c1d44faeeadf63044869`,
  tree sha256 `4f9a5bd036d65482e43bb0d4339dc3d4871692649ac0291c1843b4781e53`
- CardanoLedgerApiBlaster rev `577e3eb03b5be09354cfdb1c0d0c12e9e16541a0`,
  tree sha256 `ebeeaaddc5b5b0a7846f8c19425d5f4a1c5d81349ec8119cda5b1ddba`
- Lean-blaster rev `402f6d22c1fc42e6e26255faac77e15b2450e4ab`,
  tree sha256 `09aa60ae8bbbe940a5c9efa160e12e216267ad3c97a93f48230e0c`
- Lean toolchain `leanprover/lean4:v4.24.0` (see `project/lean-toolchain`).

CABOL generator revision that emitted the project: `b71fa12b8`
(keeps-hypotheses proof scripts; generator byte-identical to r4's
`9d9ebff80`, plus a pins-only re-pin for merged lane-92/95
sources/codegen). Repo pins unchanged:
`src/blaster_scaffold_internal.ml:6-13`.

## Status

Not filed upstream. Do not file anything upstream (user decision
2026-11-14: keep them local).

# WO-C-INT5 — micro corrective: UL rebuild durable-workspace flag (G2-r2 P1)

Incorporates `WORK-ORDER-COMMON.md`. Single finding from Muse G2-r2 (fresh
reviewer, see `muse/g2-r2/final-review.md`): the UL rebuild's `runner_env()`
does not set `BLASTER_LAKE_REUSE=0`, so UL evidence builds use the
shared-workspace cache layout whose paths are not inside the retained
attempt tree — the campaign could never durably hold all 7 refinement rows
closed (fail-closed; contradicts amended freeze §5).

- **Task ID:** C-INT5. **Worktree / branch:** `blaster/cint5-20260930` @
  `~/Projects/zw3rk/cabol-blaster-cint5-20260930` (base at dispatch).
- **Allowed writes:** `scripts/rebuild_blaster_universal_lift.sh`,
  and (for the regression pin only) `scripts/test_blaster_evidence_mutation.py`
  or `scripts/test_blaster_status_v3_unit.py` — whichever already pins
  `runner_env` behavior; if neither does, add the pin to
  `scripts/test_blaster_evidence_mutation.py`.
- **Required change:** add `BLASTER_LAKE_REUSE=0` to `runner_env()`'s exported
  array (project-local build for UL evidence, matching the product path) and
  pin it: a unit assertion that the runner env emitted for a UL evidence run
  contains `BLASTER_LAKE_REUSE=0` (plus the existing mandatory vars).
- **Bounded verification (all green):** the C-INT4 gate chain — mutation
  suite, provenance v2 unit, status v3 unit, self-test, drift, vacuity,
  axiom policy unit + checker. No nix/Lake/dune.
- **Non-goals:** anything else. If you find a second durability gap of the
  same class, report it as blocked-with-finding rather than expanding scope.

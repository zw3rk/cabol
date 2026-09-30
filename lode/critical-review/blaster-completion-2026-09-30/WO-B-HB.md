# WO-B-HB — heartbeat and flake pin checks point at real sources

Incorporates `WORK-ORDER-COMMON.md` (all ten terms).

- **Task ID:** B-HB. **Objective:** repair the two structural checks that
  still point at the three-line facade `src/blaster_gen.ml` so they check the
  real generator implementation, with red→green structural tests.
- **Base commit:** `81e95a325` (dispatch base; code-identical to the
  plan-verified `bbb008a4a` via the docs-only chain recorded in
  `baseline-b0.md`)
- **Worktree:** `~/Projects/zw3rk/cabol-blaster-bhb-20260930`
- **Branch:** `blaster/bhb-20260930`
- **Allowed writes:** `scripts/test_blaster_product_integrity_structural.sh`,
  `flake.nix`
- **Forbidden:** everything else — in particular no `src/` edits: the fix is
  in the checks, not the generator.
- **Prerequisites / dependents:** none / B-FAST aggregate; `nix flake check`
  health for Wave G.
- **Known defects:**
  1. `scripts/test_blaster_product_integrity_structural.sh` ~lines 79–88
     greps `src/blaster_gen.ml` for `set_option maxHeartbeats 40000000` (and
     forbids `maxHeartbeats 0`); `src/blaster_gen.ml` is now
     `include Blaster_scaffold_internal` and the emissions live in
     `src/blaster_scaffold_internal.ml` (~lines 84, 226, 341). The heartbeat
     check must target the actual emission sites (and stay honest if further
     splits happen: check every `src/blaster*.ml` that emits Theorems/Spec
     headers, or pin the concrete current files with a clear failure message
     naming the moved-file case).
  2. `flake.nix` `checks.blaster-source-pins` (~lines 214–229) greps
     `src/blaster_gen.ml` for the three dependency revs; the revs now live in
     `src/blaster_scaffold_internal.ml` (~lines 5–13). Repoint the source
     grep at the real rev definitions; keep the `flake.lock` jq pin check.
- **Failing tests to add:** structural script must currently fail or
  vacuously pass against the facade — capture red by demonstrating the check
  cannot find the heartbeat option in the file it greps (e.g. a fixture-copy
  test), then green pointing at the real sources; negative: removing/altering
  the heartbeat line in a *copy* of the real source must fail the check. For
  the flake check: a standalone shell test that runs the same grep+jq
  assertions against `src/blaster_scaffold_internal.ml` + `flake.lock` (do
  NOT run `nix flake check` — controller runs it bounded at integration).
- **Bounded verification commands (exact):**
  - `bash scripts/test_blaster_product_integrity_structural.sh` (green at the
    end; identify which subchecks were red before your fix and record them)
  - `make test-blaster-product-integrity-structural`
  - your new standalone pin-check test script invocation
  - `nix eval --raw .#checks` is NOT required; do not build anything.
- **Timeouts:** ≤120 s each; `timeout 300` wrapper for the structural script.
- **Non-goals:** no generator/source changes, no CI edits, no axiom or
  heartbeat-policy redesign (allowlist work is Wave C).

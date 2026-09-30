# WO-B-ENV — prepared-CEK matrix proof-tool environment handoff

Incorporates `WORK-ORDER-COMMON.md` (all ten terms).

- **Task ID:** B-ENV. **Objective:** repair the prepared-CEK matrix
  `env -i` boundary so the exact approved Nix proof-tool identity reaches the
  real runner boundary, with paired tests proving passthrough and fail-closed
  behavior — without running Lake or Nix.
- **Base commit:** `81e95a325` (dispatch base; code-identical to the
  plan-verified `bbb008a4a` via the docs-only chain recorded in
  `baseline-b0.md`)
- **Worktree:** `~/Projects/zw3rk/cabol-blaster-benv-20260930`
- **Branch:** `blaster/benv-20260930`
- **Allowed writes:** `test/blaster_prep_cek/run_ctf_matrix.sh`,
  `scripts/test_blaster_ctf_prep_cek_matrix_unit.sh`,
  `test/blaster_prep_cek/fake_ctf_driver.sh`
- **Forbidden:** everything else (notably `scripts/run_blaster_manifest.sh`,
  `scripts/run_blaster_prep_cek_gate.sh`, `Makefile`, `flake.nix`).
- **Prerequisites / dependents:** controller pre-builds
  `_build/default/src/cabol.exe` in the worktree before dispatch (done — do
  not rebuild it, do not run dune; if it is missing, report blocked) /
  B-FAST; B5 qualification uses the repaired matrix.
- **Frozen interfaces:** the matrix stays a sealed executor (explicit env,
  no inherited overrides); profile set {plain, legacy-list,
  legacy-list-data-only}; caps {1200, 3600}; exactly 24 rows; per-row
  invocation contract unchanged.
- **Known defect:** `run_ctf_matrix.sh` ~line 67 rebuilds the per-case env
  from a whitelist that omits `BLASTER_NIX_PROOF_TOOLS`; evidence-bearing
  Theorems runs inside the matrix therefore cannot resolve the pinned tools
  and fail `resolve_blaster_proof_tool`.
- **Failing tests to add (in the unit script / via `fake_ctf_driver.sh`, no
  Lake, no nix):**
  1. positive: with `BLASTER_NIX_PROOF_TOOLS` exported to the matrix, the
     fake driver observes the identical value (byte-equal) at the runner
     boundary;
  2. negative: missing or empty `BLASTER_NIX_PROOF_TOOLS` makes the strict
     driver path fail *before* any Lake invocation (assert: fake `lake` is
     never executed);
  3. negative: an inherited value must still not silently leak other,
     non-whitelisted env (seal intact).
  Audit what else an evidence run needs across the boundary (e.g. `LAKE`
  consistency with `BLASTER_NIX_PROOF_TOOLS`) and cover the minimal set.
- **Acceptance criteria:** paired tests red→green; whitelist change minimal
  and justified per variable; existing matrix-unit assertions (labels, order,
  counts, profile/cap pins) still pass.
- **Bounded verification commands (exact):**
  - `bash scripts/test_blaster_ctf_prep_cek_matrix_unit.sh` (red→green)
  - `bash -n test/blaster_prep_cek/run_ctf_matrix.sh`
  - `make test-blaster-ctf-prep-cek-matrix-unit`
- **Timeouts:** all ≤120 s; wrap longer in `timeout 300 …`. Do **not** run
  `make test-blaster-ctf-prep-cek-matrix-nix` (heavy; controller-only).
- **Non-goals:** no receipt writing by the matrix (it remains a
  qualification executor until Wave F); no Lake/nix execution; no driver
  rewrite.

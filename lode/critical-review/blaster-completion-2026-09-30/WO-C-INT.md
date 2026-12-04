# WO-C-INT — corrective: C2 fixture/classification vs integrated C1 provenance

Incorporates `WORK-ORDER-COMMON.md`. This is a corrective lane for a
cross-lane union defect: C1 (provenance sealing) and C2 (status
classification) each passed green in isolation; integrated together,
`scripts/test_blaster_status_v3_unit.py` fails 7 classification tests.
Root cause starts with the fixture's sealed stamps lacking the `toolIdentity`
base key that C1's `build_provenance` now seals and C2's validator requires.

- **Task ID:** C-INT. **Objective:** make the union green — all of
  `test_blaster_status_v3_unit.py` (63 tests), `blaster_status.py
  --self-test`, `--check-drift`, `--check-vacuity`,
  `test_blaster_provenance_v2_unit.py`, and `make test-blaster-status`'s
  script component passing together at HEAD — WITHOUT weakening any
  assertion. The assertions encode `interfaces-freeze.md` v1.1; where the
  fixture produces nonconforming stamps, fix the fixture; where the
  classifier is genuinely wrong against the freeze, fix the classifier and
  say so in the report.
- **Worktree / branch:** `blaster/cint-20260930` @
  `~/Projects/zw3rk/cabol-blaster-cint-20260930` (base: current HEAD —
  contains integrated C1+C2+C3+B-ID and the controller's two one-line seam
  repairs).
- **Known failing set (at base):** test_fully_sealed_v3_receipt_is_valid
  (sealedProvenance missing `toolIdentity`), test_dirty_tree_stale,
  test_copied_receipt_stale, test_fully_sealed_ul_v2_receipt_is_eligible,
  test_generator_absent_accepts_sealed_digest_with_eligibility,
  test_ul_missing_required_deep_pin_module_fails_closed, +1 more (run the
  suite for the exact list). Reproduce first:
  `python3 scripts/test_blaster_status_v3_unit.py`.
- **Allowed writes:** `scripts/test_blaster_status_fixtures/` (the directory — new fixture files are allowed),
  `scripts/test_blaster_status_v3_unit.py`,
  `scripts/blaster_status.py` (only if a classifier bug is proven — justify
  each classifier edit against the freeze text),
  `scripts/blaster_provenance.py` (only if a sealing bug is proven — same
  rule).
- **Forbidden:** everything else; no assertion deletions; no skipping; no
  test weakening. If an assertion itself contradicts the freeze, stop and
  report blocked with the contradiction.
- **Bounded verification (exact, all must be green):**
  - `timeout 400 python3 scripts/test_blaster_status_v3_unit.py`
  - `timeout 400 python3 scripts/blaster_status.py --self-test`
  - `PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-drift`
  - `PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-vacuity`
  - `timeout 400 python3 scripts/test_blaster_provenance_v2_unit.py`
  - `timeout 400 ./scripts/test_blaster_status.sh`
  - No nix commands, no Lake (evidence-freshness stays deferred by the
    controller — do not run it).
- **Non-goals:** no new features, no schema changes beyond making the
  implemented shapes agree, no Makefile edits, no CI.

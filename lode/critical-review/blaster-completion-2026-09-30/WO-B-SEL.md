# WO-B-SEL — strict selector validation for BLASTER_CTF_CASES

Incorporates `WORK-ORDER-COMMON.md` (all ten terms).

- **Task ID:** B-SEL. **Objective:** make `BLASTER_CTF_CASES` selection
  fail-closed: unknown, duplicate, empty, whitespace-only, or malformed case
  identifiers must abort the strict driver with a precise, located error
  naming every bad identifier, before any work runs. A set containing one
  valid and one unknown case must fail and name the unknown case.
- **Base commit:** `81e95a325` (dispatch base; code-identical to the
  plan-verified `bbb008a4a` via the docs-only chain recorded in
  `baseline-b0.md`)
- **Worktree:** `~/Projects/zw3rk/cabol-blaster-bsel-20260930`
- **Branch:** `blaster/bsel-20260930` (already created from base)
- **Allowed writes:** `scripts/test_blaster_ctf_strict.sh`,
  `scripts/test_blaster_ctf_strict_driver.sh`
- **Forbidden:** everything else (notably `scripts/test_blaster_direct_matrix.sh`,
  `Makefile`, `test/blaster_prep_cek/*`, all `src/`).
- **Prerequisites / dependents:** none / B-FAST (aggregate includes your
  tests), Wave C+ drivers reuse this strictness.
- **Frozen interfaces:** selection semantics stay "comma-separated labels
  from the known 24-fixture table" (the current splitter is comma-only;
  whitespace inside an identifier is itself a malformed-identifier negative);
  no new syntax.
- **Known defect:** `case_requested()` (~line 89) loops only requested labels
  for membership; main loop (~230–253) sets `ran_case`; the no-match guard
  (~255–261) fires only when *zero* labels matched, so an unknown label
  alongside a valid one is silently ignored.
- **Failing test to add (in `test_blaster_ctf_strict_driver.sh`, no Lake):**
  valid+unknown mix aborts with the unknown label named; duplicate label
  aborts; empty/whitespace-only identifier aborts; malformed separators
  (e.g. `,,`) abort. **Correct-case tests:** valid-only selection runs the
  same cases as before; unset/empty `BLASTER_CTF_CASES` keeps "all cases"
  semantics.
- **Acceptance criteria:** driver exits non-zero before any fixture work when
  selection is invalid; error names each bad identifier; known-good behavior
  unchanged; driver test harness green.
- **Bounded verification commands (exact):**
  - `bash scripts/test_blaster_ctf_strict_driver.sh` (red before fix on the
    new cases, green after)
  - `bash -n scripts/test_blaster_ctf_strict.sh`
  - `make test-blaster-ctf-driver` (script-only target, no Lake)
- **Timeouts:** none of the above should exceed 120 s; wrap anything longer
  in `timeout 300 …`.
- **Required artifacts:** tests + fix commits on the task branch.
- **Non-goals:** no changes to the matrix runner, direct matrix, Makefile, or
  receipt logic; no new fixture cases.

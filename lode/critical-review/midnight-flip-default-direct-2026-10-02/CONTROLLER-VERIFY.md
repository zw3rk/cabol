# CONTROLLER-VERIFY — independent verification of LANE 1 (flip)

**Date:** 2026-10-02 · **Verifier:** kimi (controller) · all checks run
independently of the implementor's own runs, on the implementor's
uncommitted tree.

## Verdict: ACCEPT — committed by controller.

## Independent checks

1. **Code diff reviewed in full.** Scope confined to WO writes:
   `src/midnight/backend.ml` (default + provenance comment +
   `compactToolchainRole` vocabulary), `src/cli_args.ml` (help string),
   `test/test_midnight.ml` (64 explicit
   `~backend_mode:Compact_managed_zkir` pins with FLIP comments + new
   `flip default direct` group of 3), 4 contract-info goldens,
   `lode/STATE.md`. Fail-closed gate (`official_direct_success`),
   `supported_backend_modes`, and the managed emission code untouched.

2. **Digest proof: unflagged ≡ flagged-direct** (controller's own
   compiles of `examples/midnight/privacy_bulletin_board.cabol`):
   `diff -r` clean over all 47 package files + identical stdout +
   identical stderr. (Implementor's 48-file count = 47 + their stderr
   capture file; reconciled.)

3. **Digest proof: managed route unchanged.** Controller compiled
   `--midnight-backend compact-managed-zkir` from the implementor's
   exact shared input (`/tmp/bboard-shared.cabol`, a de-indented copy
   — the col_start deltas in a naive cross-diff trace to it) with the
   exact `-o pkg/` spelling (a trailing-slash difference cascades into
   3 hashed digest fields — identified and eliminated): **byte-identical**
   to the implementor's post-flip baseline. The pre/post-flip managed
   diff is exactly 12 lines, all `defaultMode` /
   `compactToolchainRole` metadata (full diff read).

4. **Golden re-blesses audited:** exactly 4 files, each a one-line
   `midnightBackendMode` change; no other golden touched.

5. **Targeted re-runs (controller):** `flip default direct` group 3/3
   OK; property harness 2 ok / 1 failed — the WO-listed pre-existing
   `generated-model-positive-renderers` (seed 51888) failure,
   byte-identical message to the implementor's record; LANE 6 owns it.

6. **The test-35 timeout forensics (controller investigation).** A
   first controller full-suite run invoked the binary directly and
   showed 752/753 with `official direct external proof tool lifecycle`
   "Timeout after 600.0s". Root-caused, NOT a defect and NOT
   flip-caused:
   - `test/dune` (test_midnight stanza) sets `OUNIT_RUNNER sequential`
     with the comment "the heavy midnight lifecycle cases exceed the
     parallel runner's 600s per-test timeout; run sequentially
     instead". Direct invocation bypasses that config → OUnit's
     parallel runner.
   - Under the parallel runner the test's fork/pipe topology deadlocks
     (observed via `sample`: workers spinning in `Unix.read`
     error-retry; via `lsof`: worker↔worker pipe pairs that should not
     exist), and even absent deadlock the 600s per-test kill cannot fit
     this test.
   - Sequential isolated re-run: **OK in 1523.48 s** (~25 min of
     patient lifecycle polling; sampled frames show
     `Backend.command_exists` + `Unix.sleep` retry loops by design).
   - Arithmetic cross-check: implementor's full sequential suites take
     ~1750–1800 s; the other 752 tests take ~350 s parallel — test 35
     legitimately dominates the suite's wall-clock.
   - Same tree passed this test in both implementor suites; the flip
     diff does not touch the test, the lifecycle, or any process code.

7. **Controller full sequential suite:** `OUNIT_RUNNER=sequential
   test_midnight.exe` → **753/753 OK in 2118.02 s, exit 0** (5-min
   load 35.27 at launch, under the 40 cap). Note: the built binary
   also contained LANE 4's lexer work-in-progress at run time
   (implementor rebuilt the tree mid-campaign), so this run doubles as
   an L1+L4 integration check; L1-pure suite evidence stands on the
   implementor's two pre-L4 runs (default 753/753 in 1795.79 s,
   minor-0 753/753 in 1750.68 s).

## Docs updates in this commit

- `lode/STATE.md`: implementor's flip record (reviewed, accurate).
- `lode/CURRENT-LIMITATIONS.md`: controller-added preamble note —
  `official-direct-zkir` is the default; compact-managed entries
  describe the selectable reference route.

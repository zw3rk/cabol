FAIL

### Critical

1. The future `example` boundary is false-green.

   [check_language_sample_parity.py:168](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:168) accepts untyped, unverified retained evidence. The `example` branch at lines 459–469 does not require live evidence states. The declared `public_command` is never executed. Probe commands at lines 228–297 are not restricted to the language’s public CLI; merely containing an `eval` argument is sufficient. Declared diagnostic locations are not compared with parsed output. Lines 437–439 even require unresolved gaps for `example` cells.

   I reproduced this in memory: validation and the live-probe runner accepted `python3` fake probes, `test-only` retained evidence, unresolved gaps, and a fabricated line 999 diagnostic.

   Smallest sound correction: restrict probes to the correct language CLI and selector; execute or remove the disconnected `public_command`; require `gaps == []`; validate public source roots/extensions; extract and compare typed retained evidence from live artifacts and outputs; compare actual diagnostic path/line/column/code. Add mutation tests for every bypass.

### High

2. The checker cannot enforce the required FC01/FC03/FC05 portfolios.

   [check_language_sample_parity.py:463](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:463) permits exactly one generic positive and one generic negative probe. Lines 494–499 only check that both kinds exist. The manifest consequently collapses distinct cases, for example at [language_sample_parity.json:349](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/test/family/language_sample_parity.json:349).

   Smallest sound correction: define exact required vector IDs per cell and store a probe per vector. Require and execute every case, including duplicate signer, over-bound input, Claim/Cancel accept and reject, and unknown action.

3. Completeness does not run the same full audit.

   [check_language_sample_parity.py:966](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:966) returns expected RED before checking generated Markdown. A stale generated file therefore returns 1 instead of audit error 2. Also, [completeness_report:819](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:819) always prints `...RED`, even when all cells are `example` and the command returns 0.

   Smallest sound correction: check generated identity before reporting or returning; emit RED/GREEN from actual state; enforce canonical cell order; add stale-generated and all-example self-tests.

4. The required Phase 0 baseline record is missing.

   The goal requires HEAD, worktrees, dirt, processes, tools, and baseline gates at [GOAL-FOUR-LANGUAGE-SAMPLE-PARITY.md:62](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/lode/language-family/GOAL-FOUR-LANGUAGE-SAMPLE-PARITY.md:62). The manifest’s repository section at [language_sample_parity.json:6](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/test/family/language_sample_parity.json:6) records only the base, phase, and claim. The checker at line 366 compares a literal but never checks live `HEAD`.

   Smallest sound correction: add a dated baseline section and render it. Verify stable facts such as `HEAD`, ACL dirt, ignored-file tracking state, tool versions, and gate commands/results.

### Medium

5. The public-target inventory misses a known PasCard omission.

   [language_sample_parity.json:79](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/test/family/language_sample_parity.json:79) says no PasCard source is omitted, but [Makefile:130](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/Makefile:130) explicitly skips `c01_deadline_alias.pascard`. The validator’s lines 407–410 cannot represent a top-level skipped file.

   Smallest sound correction: model target-included and target-omitted sources independently of directory depth, and record the PasCard skip with its reason.

6. Process and determinism bounds are incomplete.

   [check_language_sample_parity.py:565](/Users/angerman/Projects/zw3rk/cabol-sample-parity-matrix-20260811/scripts/test/family/check_language_sample_parity.py:565) buffers unlimited output before applying the 2 MB check and does not manage subprocess groups or descendants on timeout/signals. Source bytes are checked once at line 303, not before and after both runs. Inventory output policy also permits regex rather than exact output.

   Smallest sound correction: use capped streaming capture, run each command in a private process group, kill the group on timeout or termination, recheck source bytes around every run, enforce exact inventory stdout/stderr, and use the prebuilt CLIs without rebuilds.

The current census is correct: 47/22/17/19, totaling 105. All sixteen cells are `test-only` and are listed in the RED report. ACL and ignored-file state match the request, no attribution trailers were found, and the Karda 242-test/stamp wording matches the code and retained test log. No files were edited or committed.

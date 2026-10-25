verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 2 (narrow) of family/test-flakes-20261024 (author round 4: 18fde5cbc..d2dd1233c); author: muse. Probes: scratchpad/takeover/codex/eq/flakes-probes/r2/ (review_probe.py, edge_probe.py). Controller check before this review: the round-1 parity_probe.py raised in every scenario at d2dd1233c with the heartbeat stopped. Note: the reviewer sandbox makes native pgrep exit 3; on the host pgrep works.

**REVISE**

- **BLOCKING — [check_language_sample_parity.py:924](/Users/angerman/Projects/zw3rk/cabol-flakes/scripts/test/family/check_language_sample_parity.py:924): `ps` failures still fail open.** Every nonzero exit becomes absence, including exit 2 with “Cannot get process list.” With that fault injected, an authentic leaking command produced:
  ```text
  LEAK ps-error: RETURNED 0; heartbeat_advanced=False
  LEAK ps-error-and-EPERM: RETURNED 0; heartbeat_advanced=True
  ```
  The second case also injects signal EPERM. Distinguish confirmed disappearance from inspection failure and add a regression. [DEBT.md:1640](/Users/angerman/Projects/zw3rk/cabol-flakes/lode/DEBT.md:1640) consequently overstates fail-closed behavior.

- **NONBLOCKING — [line 1012](/Users/angerman/Projects/zw3rk/cabol-flakes/scripts/test/family/check_language_sample_parity.py:1012): cleanup errors hide command diagnostics.** A command exiting 7 with a diagnostic, and a separate output-cap violation, each reported only `pgrep inspection failed`. Preserve the primary failure and attach cleanup failures.

- **NONBLOCKING — [line 919](/Users/angerman/Projects/zw3rk/cabol-flakes/scripts/test/family/check_language_sample_parity.py:919): PID reuse can cause false leak failures.** `ps` checks state without rechecking PGID. A modeled stale candidate belonging to another group was returned as live. Unconditional post-reap `killpg` also leaves a theoretical recycled-PGID signalling race; actual PID/PGID recycling was not reproduced.

Evidence commands, with `R` the worktree and `P` the designated `r2` directory:

```sh
direnv exec "$R" env TMPDIR="$P" OUNIT_RUNNER=sequential timeout -k 5 90 python3 -B "$P/review_probe.py"
direnv exec "$R" env TMPDIR="$P" OUNIT_RUNNER=sequential timeout -k 5 40 python3 -B "$P/edge_probe.py"
```

The exact new regression block fails against `33b76d199` and passes HEAD with modeled enumeration; children, signals and heartbeat assertions are real. TERM-ignoring roots and descendants were killed. Modeled zombie-only EPERM passed; disappearance between enumeration and lookup passed. Inspection calls have individual 10-second limits, but cleanup has no aggregate deadline.

The stricter descendant verdict matches the lane’s cleanup requirement. FLAKE-3’s evidence qualification is corrected. The single `make test-language-sample-parity-audit` attempt, using an external build directory and `-j 1`, reached its 600-second outer timeout during the fresh build; cleanup reported native `pgrep` exit 3. The native self-test also failed on sandboxed inspection. Whether real audit commands leak remains unverified here.

Tracked tree clean at `d2dd1233c`. No source edits, commits, Lean, or full Dune suite. The initial self-test may have refreshed ignored `_build` files before its missing redirection was noticed.
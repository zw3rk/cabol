verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 1 of family/test-flakes-20261024 (275b67a27..18fde5cbc, rounds 1-3 of the author); author: muse. Probes: scratchpad/takeover/codex/eq/flakes-probes/r1/ (parity_probe.py).

**REVISE**

- **BLOCKING — [check_language_sample_parity.py:903](/Users/angerman/Projects/zw3rk/cabol-flakes/scripts/test/family/check_language_sample_parity.py:903): liveness checks fail open.** Exceptions, `pgrep` errors and failed `ps` calls become an empty group. An owned descendant continued updating a heartbeat while `run_checked` returned success. This reproduced without fault injection: `pgrep` exited 3, reporting “Cannot get process list.” Injected `pgrep`/`ps` timeouts also passed. Distinguish confirmed absence from inspection failure; correct DEBT-FLAKE-5 accordingly.

- **BLOCKING — [check_language_sample_parity.py:939](/Users/angerman/Projects/zw3rk/cabol-flakes/scripts/test/family/check_language_sample_parity.py:939): detected descendants remain running.** Once the root exits, cleanup raises on live members without terminating them. The conditional SIGKILL at line 954 also skips descendants when TERM has killed the root. With successful enumeration, the probe raised “still has a live member after exit,” but its heartbeat continued. The same scenario against base stopped the heartbeat. Preserve the failure verdict while completing bounded cleanup.

Both findings reproduced with:
```sh
# R = repository; P = designated flakes-probes/r1 directory
TMPDIR="$P" direnv exec "$R" timeout 90 python3 -B "$P/parity_probe.py"
```

Relevant output:
```text
BASE: normal: RETURNED 0; heartbeat_advanced=False
HEAD: normal: RETURNED 0; heartbeat_advanced=True
pgrep-timeout: RETURNED 0; heartbeat_advanced=True
members-visible: RAISED ... live member after exit; heartbeat_advanced=True
```

- **NONBLOCKING — [DEBT.md:1561](/Users/angerman/Projects/zw3rk/cabol-flakes/lode/DEBT.md:1561): evidence is overstated.** A process exceeding a 60-second CPU cap does not establish that it exceeds 900 seconds. Qualify that inference and the claimed exclusive cause.

Other checks: containment **12/12 passed**; `BudgetDeadlineTest` **11/11 passed**; three focused nested-deadline tests passed. The timed-out run retains its own stdout/PID/empty-group conjunction, with measured wall margin and capped cleanup grace. Acceptance/rejection assertions remain unchanged; the source revert is complete and the f7 pin is restored. A scaled CPU guard killed an owned spin with SIGXCPU.

Repository unchanged. No Lean, full Dune test, or test 24 run.
# WORK ORDER — Blaster Wave-10R R0 resource wrapper qualification

You are the implementation workhorse for the R0 infrastructure prerequisite only.

## Lane

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-w10r-resource-wrapper`
- Branch: `blaster/harden-w10r-resource-wrapper`
- Exact base: `838974b975199b8422d25cec9b0e07e4add336b4`
- Allowed paths: `scripts/run_descendant_rss_timeout.py`, `scripts/test_run_descendant_rss_timeout.sh`, optional tiny `scripts/` fixture, and `Makefile` only if a self-documenting durable test target materially helps.

Never touch another worktree. Never push. Do not add attribution trailers. Do not run Lean, Lake, preparation, compilation, or generated-code commands in this lane. Do not modify docs, status, Blaster proof sources, compiler/frontends, or existing tests. Use `apply_patch` for edits.

## Forensic boundary

Read `CLAUDE.md` and the Wave-10 closeout at `lode/critical-review/bank09-symbolic-cek-2026-08-08/README.md`. Inspect the rejected wrapper only as forensic evidence at `lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/failed-source/scripts/`. Do not copy or cherry-pick it. Rebuild the implementation and tests afresh.

The prior wrapper failed because it did not test or establish cleanup of a descendant that calls `setsid`/escapes the original PGID, did not clean up fail-closed on every exception after launch, and its test only exercised an in-group child.

## TDD contract

Write regression tests first and demonstrate that the missing wrapper fails them before implementing the wrapper. Then make them green.

Mandatory tests, each with a short outer wall timeout and independent post-run liveness checks:

1. Escaped process group: a parent starts a child that calls `setsid` (ideally spawning a grandchild), then a wall or RSS breach occurs. Prove the original group, escaped child, and escaped grandchild are all gone before wrapper return. The evidence must classify escaped descendants.
2. Injected post-launch monitor failure: inject a deterministic wrapper/monitor exception only after the child tree is observed alive. Prove every launched process, including escapees, is terminated. Require a distinct internal/supervision status and complete evidence.
3. Success: zero exit and complete evidence.
4. Command failure: distinct status/outcome and raw child return code.
5. Wall timeout: distinct status/outcome and complete cleanup.
6. Aggregate RSS: parent plus child are both counted; a low cap breaches and cleanup is complete.
7. Malformed/pre-launch executable: atomic ledger record exists and outcome is distinct wrapper/internal failure; no phantom launched PID.
8. Ledger failure before launch: command must not launch.
9. PID/PGID classification and PID-reuse identity behavior.

Tests must not trust only the wrapper JSON: independently record the fixture PIDs/identities and inspect liveness after wrapper return. No test may accidentally signal the current agent/session or leave a process running. Cleanup traps must be fail-safe.

## Wrapper requirements

- Launch the target in a private session/process group.
- Continuously discover the complete descendant closure, not only direct children or the original PGID.
- Retain pid-reuse-safe identities for every observed descendant even after reparenting or PGID escape.
- Distinguish current in-group members, current descendants, tracked live processes, and escaped descendants.
- Conservatively sum RSS across the complete tracked live tree.
- On wall timeout, RSS breach, signal/monitor failure, or any post-launch exception: TERM the exact private group and every identity-verified escapee; wait bounded grace; KILL all survivors; reap; verify none remain before returning.
- Cleanup must be reached through `finally`/equivalent fail-closed structure for every post-launch exception.
- Never signal an identity-mismatched/reused PID.
- Atomically record the ledger entry and fsync before launch. Ledger failure prevents launch.
- Produce atomically written deterministic-schema JSON containing command, limits, elapsed time, peak/crossing RSS, root PID/identity/PGID, all observed identities/PGIDs, escaped PIDs, cleanup actions, final liveness/survivors, raw child status, wrapper outcome, and wrapper status.
- Distinct statuses for success, command failure, timeout, RSS breach, and wrapper/supervision failure.
- Work on the current macOS/Nix environment using standard library/system facilities only. A Linux fallback may be included if direct and tested statically.
- Avoid broad process matching by name or command text.

Prefer a self-contained Python wrapper with a Bash test driver. Keep code direct, well commented, deterministic, and modest in size. Preserve the standard CLI shape:

`run_descendant_rss_timeout.py --wall-seconds N --rss-bytes N --evidence PATH --ledger PATH -- COMMAND...`

A narrow deterministic test-only fault-injection option or environment variable is allowed, but must be clearly named, unavailable by accident, and evidenced.

## Acceptance and commit

Run only non-Lean checks:

- Python syntax/bytecode check without leaving tracked cache artifacts
- Bash syntax check
- complete wrapper test under an outer timeout
- repeat critical escaped-PGID and post-launch-exception cases enough to show stability
- JSON/schema assertions
- `git diff --check`
- scans for attribution trailers, prohibited Lean/Lake calls, and unrelated paths

Report exact commands, caps, exits, elapsed time, process IDs/identities observed, cleanup verification, and first frontier. Review the complete diff yourself. Commit only if every R0 trust gate passes from a clean fresh lane state. Use a focused semantic commit message with no attribution trailers. If anything fails, do not commit and report `PARTIAL/FAIL` honestly.

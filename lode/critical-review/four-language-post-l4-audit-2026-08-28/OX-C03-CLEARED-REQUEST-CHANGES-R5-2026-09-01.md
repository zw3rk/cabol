# REQUEST CHANGES

High:

- The live optional-prompt instruction invokes `glm-dispatch.sh` directly, without `glm_bounded_start`, at [SKILL.md](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/SKILL.md:152). The command is task-qualified and guarded, but has no wall-clock timeout. The following `glm_bounded_wait` also has no started bounded PID to wait for. This contradicts the bounded-dispatch protocol and permits a stubborn writer to run indefinitely. Change the example to use `glm_bounded_start`, and add a documentation census that rejects active direct dispatch examples.

Validated handoff:

- Base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`
- Head: `6b0add0c590dcfd4e33124fc1f9f2a4b17f98e91`
- Merge base: exact supplied base
- Scope: all 14 commits reviewed, including `6c245c047` and `6b0add0c5`
- ACL: controller scripts, tests, and live documentation only. No frontend implementation paths changed.
- APIs: no compiler public API or `.mli` changes. Operational APIs intentionally require exact lane/task/path/branch/base/controller identity, retire async/shared-lane dispatch, and attach controller-owned WOs in place.
- `git diff --check`: PASS
- Prohibited commit trailers: none
- Changed shell syntax: PASS under Bash `5.3.9` and macOS `/bin/bash` `3.2.57`
- Worktree: clean

Gates:

- `timeout 360 nix develop -c make test-fe-worktree-isolation` — PASS under Bash 5 and Bash 3.2. The Bash 3 path forces `/usr/bin/env bash` children through `/bin/bash` and asserts that `fe-task-guard.sh` crossed that boundary.
- `timeout 420 nix develop -c bash scripts/test/family/test_glm_lane_dispatch.sh` — PASS, including stubborn timeout cleanup.
- `timeout 900 nix develop -c make test-family-contract-coverage-self-test` — PASS; 44 semantic tests plus dispatch, canary, diagnostic, and both isolation interpreter runs.

Red baseline:

- Current test suite with exact old guard from `c82219b51deacade464ea83e26e0ecbbd7802d40` failed deterministically under both Bash 5.3 and macOS Bash 3.2 with:
  `FAIL killed_guard_supervisor_reap: orphan writer supervisor survived after its process group drained`
- Both runs exited `1`.
- Current guard passes the same held-FIFO owner-SIGKILL case under both interpreters.

The other requested race, recovery, generation, PGID, signal, descendant, census, default-gate, and leak classes passed inspection and tests. Post-gate census found no attributable process, helper, FIFO, or lock residue. PID `57540` is an unrelated pre-existing mock from the main checkout dated August 28; it existed before this review. The disposable old-guard archive was removed.

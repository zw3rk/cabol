# Middle-manager protocol (lane subagent ↔ GLM ↔ coordinator)

```
Coordinator (Grok main)
    │  spawn_subagent(cwd=worktree, prompt=lane charter + WOs)
    ▼
Lane middle-manager (subagent)
    │  write WO → bounded sync dispatch → reap PG → glm-review-prep
    │  review (tests, ACL, acceptance) → fix-or-requeue GLM
    ▼
GLM implementer (headless zcode in same cwd)
    │  edits + commits under ACL only
    ▼
Lane middle-manager reports tip + verdict to coordinator
    │
    ▼
Coordinator merges reviewed `family/<lane>-<task>` tips after green gates
```

## Middle-manager **does**

1. Own one exact `cabol-<lane>-<task>` cwd and
   `family/<lane>-<task>` tip under the lane ACL.
2. Turn coordinator asks into **bounded WORK ORDERs** (one slice each).
3. Source `glm-bounded-sync.sh`; dispatch `glm-dispatch.sh --sync` with
   `glm_bounded_start` and a wall-clock timeout.
4. Call `glm_bounded_wait`; treat timeout, cleanup failure, nonzero dispatch,
   empty log, and unchanged tip as failure.
5. **Review** with `glm-review-prep.sh` + real `make test-…` — do not rubber-stamp.
6. If review fails: write a **repair WO** (cite failing test / ACL breach) and re-dispatch, or fix tiny review-only issues yourself when process law allows (prefer re-dispatch for implementation).
7. Report to coordinator: `PASS|FAIL`, tip sha, test line, residual bullets.

## Middle-manager **does not**

- Implement large FE surfaces in the controller tree.
- Four GLMs on one cwd.
- Dispatch to retired shared `cabol-<lane>` / `family/<lane>-dev` lanes.
- Mark programme / ambitious goals complete.
- Merge to integration (coordinator merges).
- Trust empty GLM logs: check `git log base..HEAD` and tests.

## Coordinator **does**

- Pick phase residual; assign one middle-manager per lane.
- Pass skill path + WO skeleton + acceptance in the subagent prompt.
- Merge only after middle-manager **PASS** + integration gates.
- Own substrate (kernel/backend) and gate docs.

## Review severity (reject GLM output if)

| Severity | Example |
|----------|---------|
| critical | Outside ACL; broken tests; fake tests (hardcoded expected without calling shipped code) |
| high | Acceptance item missing; no commit; silent scope expansion |
| medium | Weak messages; missing residual honesty |
| low | Style-only (optional requeue) |

# Middle-manager protocol (lane subagent ↔ GLM ↔ coordinator)

```
Coordinator (Grok main)
    │  spawn_subagent(cwd=worktree, prompt=lane charter + WOs)
    ▼
Lane middle-manager (subagent)
    │  write WO → glm-dispatch → glm-wait → glm-review-prep
    │  review (tests, ACL, acceptance) → fix-or-requeue GLM
    ▼
GLM implementer (headless zcode in same cwd)
    │  edits + commits under ACL only
    ▼
Lane middle-manager reports tip + verdict to coordinator
    │
    ▼
Coordinator merges family/*-dev after green gates
```

## Middle-manager **does**

1. Own the lane cwd ACL and worktree tip hygiene.
2. Turn coordinator asks into **bounded WORK ORDERs** (one slice each).
3. Dispatch GLM with `glm-dispatch.sh` (prefer `--wo` + attach).
4. Wait with `glm-wait.sh`; never busy-poll chat without sleeping.
5. **Review** with `glm-review-prep.sh` + real `make test-…` — do not rubber-stamp.
6. If review fails: write a **repair WO** (cite failing test / ACL breach) and re-dispatch, or fix tiny review-only issues yourself when process law allows (prefer re-dispatch for implementation).
7. Report to coordinator: `PASS|FAIL`, tip sha, test line, residual bullets.

## Middle-manager **does not**

- Implement large FE surfaces in the controller tree.
- Four GLMs on one cwd.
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

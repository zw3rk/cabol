# WORK ORDER — AdaBasic M3 teaching vertical (Pane A / GLM)

> **Dispatch status:** Historical record only; not dispatchable. The shared
> worktree and branch below describe the completed run and must not be reused.

WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol-adabasic
BRANCH: family/adabasic-dev
WRITE ONLY: src/adabasic/ test/adabasic/ lode/language-family/adabasic/
READ-ONLY elsewhere. NO src/kernel src/backend. NO other FEs. NO push.
NO Co-authored-by. MAX ~40 tool calls then stop.

## Milestone (beyond A1–A3 already in tree)

Implement AdaBasic **prototype M3 vertical** (not product):

1. **SELECT CASE or IF** host IR constructs in Basic_ir (distinct names — not PasCard clone).
2. Host-fold + lower → Accept/Reject CPS via existing Cps_builder path under No_fields.
3. **C01-shaped or teaching fixture** that compiles end-to-end (`compile_program` artifacts Some).
4. **No-implicit-coercion** test (TYPE/DIM mismatch fails with clear message).
5. **explain** already exists for Require — extend explain lines for IF/SELECT if added.
6. Short spike note: `lode/language-family/adabasic/M3-SPIKE.md` (1 page: what works, not product).

## Tests (must drive shipped APIs)

- `make test-adabasic` green
- Named tests for: IF or SELECT CASE true/false paths; C01/teaching compile; coercion reject

## Stop

On green tests: `git add` only owned paths; commit message like:
`adabasic: M3 teaching vertical (IF/SELECT + C01 fixture + spike note)`
Then STOP. Do not merge to audit branch.

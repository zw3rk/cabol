# WO CardaLog W11 — planner stub + audit freeze + residual tooling

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Deliverable

1. **CLOG-6 planner surface (minimal):** module function `plan_goal` or surface `EXPLAIN goal.` that returns explain tree string from RelCore (host) + optional residual path note. Tests call shipped API.

2. **CLOG-7 audit freeze:** `test/cardalog/AUDIT-FREEZE.md` listing residual sum/conservation/NAF/RULE tests + open multi-stratum engine.

3. Ensure residual RULE path still green; add one negative parse test if missing.

Commit `cardalog(W11): …`. No goal-complete.

## Verify

`make test-cardalog`

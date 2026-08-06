# WO CardaLog W13 — push CLOG-0…7 toward full dossier bars

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Full bars (GOAL §3.3)

| WP | Need |
|----|------|
| CLOG-0 | Typed facts, non-recursive rules, host interpreter, explain tree |
| CLOG-1 | Modes + det/semidet |
| CLOG-2 | RelCore → CPS; vault/policy UPLC |
| CLOG-3 | Aggregates and bags |
| CLOG-4 | Stratified negation and witnesses |
| CLOG-5 | Bounded recursion / closure |
| CLOG-6 | Planner and tooling |
| CLOG-7 | Audit preview |

## Deliverable

1. Close CLOG-0/1/2/3 with residual+host evidence tests if not already.
2. CLOG-4: residual NAF + witness string in explain.
3. CLOG-5: bounded closure residual or host+residual decision with bound test.
4. CLOG-6/7: EXPLAIN + AUDIT-FREEZE as planner/audit bars.
5. Honest report which CLOG WPs meet full bar. Multi-stratum on-chain engine is **not** required if residual NAF + host stratified is dossier-aligned — document.

Commit `cardalog(W13): …`. No goal-complete.

## Verify

`make test-cardalog`

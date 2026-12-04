# WO CardaLog W10 — RULE surface slice + residual path

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Deliverable

1. Minimal surface RULE (host resolve finite) → residual:

```text
FACT payment(5).
FACT payment(15).
RULE ok :- payment(X).
THRESHOLD 10.
```

Host filters payments (or all facts of predicate), residual sum-threshold on amounts. If RULE grammar hard: `FILTER payment >= 10` line that host-filters then residual sum of remaining.

2. Tests: parse → residual accept/reject; AUDIT honesty (no multi-stratum engine).

3. Commit `cardalog(W10): …`. No goal-complete.

## Verify

`make test-cardalog`

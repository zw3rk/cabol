# WO CardaLog W7 — residual multi-predicate / join stand-in

**Lane:** cardalog  
**ACL:** `src/cardalog` `test/cardalog`  
**Test:** `make test-cardalog`

## Context

W6: residual bag sum. Still host for most relational policies.

## Deliverable

### 1. Residual two-bag conservation or join-sum

Ship residual that:

- Takes two amount lists (e.g. inputs vs outputs, or bag A vs bag B) **or** one concatenated residual sum of both
- Builds list walk residual for total_in and total_out (unrolled) and requires `total_in == total_out` or `total_out >= obligation` using residual int eq/compare
- Prefer true residual both sides — not host compute both then compile_decision

Minimal acceptable: residual sum(list_a) and residual compare to residual sum(list_b) in one program (two list builds + two walks + eq).

### 2. Tests

- accept conservation fixture
- reject when totals disagree
- UPLC has list builtins
- Update AUDIT-PREVIEW honest residuals

### 3. Honesty

Commit `cardalog(W7): residual conservation/join-sum`; no Co-authored-by; no goal-complete.

## Non-goals

Full stratified negation UPLC engine; Prolog surface.

## Verify

`make test-cardalog`

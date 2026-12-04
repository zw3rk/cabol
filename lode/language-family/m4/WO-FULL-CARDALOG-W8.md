# WO CardaLog W8 — minimal surface facts + residual policy path

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Deliverable

### 1. Minimal surface slice (CLOG-0 surface residual)

Add a tiny parser (RD OK) for:

```text
FACT payment(10).
FACT payment(20).
THRESHOLD 25.
```

or similar — loads fact base, extracts amounts, compiles residual sum threshold.

- Tests: parse → residual → BE-009 accept/reject
- Pretty optional

If full grammar too large: ship module `Surface` with line-oriented facts only + honest docs.

### 2. Wire to residual

Surface path must end in residual UPLC eval (not host-only compile_decision).

### 3. Audit

Update AUDIT-PREVIEW with surface residual evidence + gaps (no multi-stratum engine).

### 4. Honesty

Commit `cardalog(W8): …`; no Co-authored-by; no goal-complete.

## Verify

`make test-cardalog`

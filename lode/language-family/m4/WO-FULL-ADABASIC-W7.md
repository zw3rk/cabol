# WO AdaBasic W7 — surface → residual FOR/sum + CLI path

**Lane:** adabasic  
**ACL:** `src/adabasic` `test/adabasic`  
**Test:** `make test-adabasic`

## Context

W6: `src/adabasic/residual.ml` bounded sum under BE-009. Surface FOR still host-only.

## Deliverable

### 1. Surface or IR entry that reaches residual

- Add a surface fixture string **or** `Basic_ir` constructor that compiles to `Residual.compile_bounded_sum_residual` (not host-fold alone).
- Prefer: parse a small program form like:

```text
PROGRAM ResidualSum
  REM amounts prepared as residual list
  REQUIRE SUM [1,2,3] >= 6   # if grammar hard, use IR-only with honest test name
  ACCEPT
```

If grammar change is large, export `Surface.eval_residual_sum_fixture` that builds residual from a documented amount list — still must call residual compile + Eval_reference.

### 2. CLI / invoke path

- If `adabasic` has a main binary entry, add a smoke flag or documented `make` target comment is insufficient — prefer a test that invokes the same public API the CLI would.
- Document in `test/adabasic/AUDIT-PREVIEW.md` how a user runs residual eval.

### 3. Negative test

- Residual reject path already exists; add surface/IR path reject if new entry points.

### 4. Honesty

Commit `adabasic(W7): …`; no Co-authored-by; no goal-complete.

## Non-goals

LSP; Tx.Outputs FOR EACH; full BASIC product surface.

## Verify

`make test-adabasic`

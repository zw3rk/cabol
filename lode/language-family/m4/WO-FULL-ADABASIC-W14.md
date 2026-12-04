# WO AdaBasic W14 — MAP surface + promote ABAS-0…5 evidence

**Lane:** adabasic · ACL: `src/adabasic` `test/adabasic` · `make test-adabasic`

## Deliverable

### 1. MAP surface (ABAS-2 bar)

Add surface syntax (minimal):

```text
DIM m AS MAP OF STRING TO INT
REM or: SET m("a") = 1
REQUIRE MAP_LOOKUP(m, "a") = 1
```

If full MAP OF grammar is large: ship `DIM m AS MAP` + host map in IR with residual sum of values path via existing residual list walk (host extracts values list → residual).

Tests: parse + residual accept/reject on map values sum.

### 2. Promote evidence for ABAS-0…5

Document in AUDIT-FREEZE which bars are met after MAP. Honest if still partial on Tx.Outputs FOR EACH.

### 3. FOR EACH over map values residual (ABAS-3)

Surface or IR: residual FOR over map value list.

Commit `adabasic(W14): …`. Report which ABAS WPs meet full bar.

## Verify

`make test-adabasic`

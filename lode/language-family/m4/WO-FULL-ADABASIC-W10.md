# WO AdaBasic W10 — FOR surface residual + audit freeze

**Lane:** adabasic · ACL: `src/adabasic` `test/adabasic` · `make test-adabasic`

## Deliverable

1. Surface or IR residual path for bounded FOR that compiles to residual list walk (not only REQUIRE SUM). E.g. surface:

```text
PROGRAM ForSum
FOR i = 1 TO 3 UP TO 3
  REM residual amounts 1,2,3
ACCEPT
```

If FOR residual body hard: residual FOR stand-in that unrolls residual adds for range 1..n with threshold (document as residual-FOR).

2. AUDIT-PREVIEW freeze-candidate: list all residual SC + residual sum tests; explicit open: Tx.Outputs FOR EACH, full BASIC, ledger costs.

3. Commit `adabasic(W10): …`. No goal-complete.

## Verify

`make test-adabasic`

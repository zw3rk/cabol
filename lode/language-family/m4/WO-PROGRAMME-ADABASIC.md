# WORK ORDER — AdaBasic programme residual (prototype M4)

**Pane:** A / launcher-validated `CABOL_FE_*` task identity
**ACL:** only `src/adabasic/`, `test/adabasic/`  
**Do not** claim product promotion. Do not mark programme goal complete.

## Goal

Deepen prototype per M3/M4 gates (keep prototype): at least one additional
surface teaching path with **BE-009** `Eval_reference` accept+reject, or
harden existing C01 EVALUATE path with a **surface file** if missing.

## Acceptance

1. Surface or IR path that demonstrates multi-line EVALUATE or IF with
   compile + `Basic_ir.evaluate_program` / `Surface.eval_c01_sc_fixture`
   observational unit + Failure.
2. If adding files: keep under ACL; pretty round-trip if new surface.
3. `make test-adabasic` green. Commit.

## Non-goals

Menhir full BASIC, product promotion, SC CEK decode.

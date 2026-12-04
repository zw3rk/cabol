# WORK ORDER — Karda programme residual (library exit depth)

**Pane:** C / launcher-validated `CABOL_FE_*` task identity
**ACL:** only `src/karda/`, `test/karda/`, `lode/language-family/karda/`  
**Do not** claim costed bulk UPLC. Do not mark programme goal complete.

## Goal

Deepen **Karda-as-library** residual: another embedding spike that host-folds
Array_core ops then compiles **only** scalar accept/reject residual with
**BE-009** `Eval_reference` (unit + Failure). Update `KARD-2-LIBRARY-EXIT.md`
with new test names if added.

## Acceptance

1. New or extended test using shipped `Array_core` + `compile_decision`.
2. Both accept and reject paths call `Eval_reference.evaluate_validator`.
3. `make test-karda` green. Commit.

## Non-goals

On-chain map/filter bulk emission, product FE promotion.

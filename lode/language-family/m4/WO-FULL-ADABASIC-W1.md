# WORK ORDER — AdaBasic full-completion wave 1

> **Dispatch status:** Historical record only; not dispatchable. The shared
> worktree identity below describes the completed wave and must not be reused.

**Lane:** adabasic · **cwd:** cabol-adabasic · **ACL:** src/adabasic test/adabasic  
**Test:** `make test-adabasic`  
**Goal:** GOAL-FOUR-LANGUAGES-COMPLETE.md §3.2

## Slice

1. **ABAS-3:** Surface or IR **bounded FOR EACH** / loop with UP TO N (or
   equivalent bound) that host-folds or lowers to residual; tests with
   **Eval_reference** accept+reject.
2. **ABAS-3 functions:** At least one multi-arg FUNCTION/SUB that compiles.
3. **ABAS-4 seed:** purpose header or minting path stub parse+compile if missing.

## Non-goals

Product promotion claim; goal complete; outside ACL.

## Done when

`make test-adabasic` green; commit on family/adabasic-dev.

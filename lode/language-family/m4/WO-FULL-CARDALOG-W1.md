# WORK ORDER — CardaLog full-completion wave 1

> **Dispatch status:** Historical record only; not dispatchable. The shared
> worktree identity below describes the completed wave and must not be reused.

**Lane:** cardalog · **cwd:** cabol-cardalog · **ACL:** src/cardalog test/cardalog  
**Test:** `make test-cardalog`  
**Goal:** GOAL-FOUR-LANGUAGES-COMPLETE.md §3.3

## Slice

1. **CLOG-3 aggregates:** Host RelCore aggregate (count/sum) over finite
   relation; compile decision residual; **Eval_reference** accept+reject.
2. **CLOG-4 seed:** Stratified negation or NOT on finite extensional facts
   with tests (host first is OK if UPLC residual is accept/reject only).
3. Keep no unbounded Prolog in UPLC.

## Non-goals

Full SC CEK relations; goal complete; outside ACL.

## Done when

`make test-cardalog` green; commit on family/cardalog-dev.

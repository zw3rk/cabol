# WORK ORDER — Karda full-completion wave 1

> **Dispatch status:** Historical record only; not dispatchable. The shared
> worktree identity below describes the completed wave and must not be reused.

**Lane:** karda · **cwd:** cabol-karda · **ACL:** src/karda test/karda lode/language-family/karda  
**Test:** `make test-karda`  
**Goal:** GOAL-FOUR-LANGUAGES-COMPLETE.md §3.4 — **library exit revoked**

## Slice

1. **KARD-2 bulk residual:** Emit UPLC that evaluates a **bounded** list fold
   or map over a fixed-length integer list (even tiny N≤8) via residual
   builtins if available; else document measurement attempt + extend
   BE-009 request — but still ship a **non-host-only** residual path:
   e.g. compile_decision after host fold is NOT enough alone; add at least
   one CPS residual that uses list length / head-style residual or
   multi-step integer reduction representing bulk result.
2. **KARD-0 surface seed:** Minimal formatter or pretty for a table/decision
   program string if missing.
3. Update KARD-2-LIBRARY-EXIT.md: library exit is **interim**, full goal requires bulk.

## Non-goals

Silent re-narrow to library-only forever; goal complete; outside ACL.

## Done when

`make test-karda` green; commit on family/karda-dev.

# WORK ORDER — PasCard full-completion wave 1

> **Dispatch status:** Historical record only; not dispatchable. The shared
> worktree identity below describes the completed wave and must not be reused.

**Lane:** pascard · **cwd:** cabol-pascard · **ACL:** src/pascard test/pascard examples/pascard  
**Test:** `make test-pascard`  
**Goal:** GOAL-FOUR-LANGUAGES-COMPLETE.md §3.1

## Slice (do all if possible; otherwise max progress)

1. **PASC-1 Constr fields:** Use `Cabol_kernel.Data_project` (or Host_codec) so
   `when Claim(amount)` / schema field binds inject residual ints from Constr
   Data; tests call shipped lower/eval with **Eval_reference** accept+reject.
2. **PASC-5 maps:** Enable `emit_source_map=true` on compile path; assert
   `source_map_v3 = Some` on C01/C06 compile artifacts (like AdaBasic).
3. **PASC-6 seed:** Add ≥5 negative/fuzz parse corpus cases if not already ≥40
   (extend corpus with clear located errors).

## Non-goals

Full ISO Pascal; mark goal complete; edit outside ACL; Co-authored-by.

## Done when

`make test-pascard` green; commit(s) on family/pascard-dev.

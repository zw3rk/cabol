# Review round 1 — family/shrink-diff-cont-args-20261025 at 16e7bf37b

Reviewer: gpt-6.1-sol (independent, codex CLI), 2026-10-26. Prompt: controller scratch codex/eq/shrinkdiff-r1-prompt.txt. Verbatim final message below.

**REVISE.** Seed 860 is fixed, but two valid CPS probes still change rejection into acceptance.

1. **BLOCKING — computed applications bypass the totality guard.** [optimize.ml:974](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:974) checks application failure only when the function is a bare `TVar`. The new guard therefore permits this term:

   ```text
   letcont data(d) =
     let f = λu.error("boom") in
     letcont k(p) =
       letcont after(z) =
         if ctx then halt(p) else halt(0)
       in unIData(if ctx then p else d) -> after
     in jump k((if ctx then f else f)(()))
   in iData(0) -> data
   ```

   With `ctx=False`, the argument calls `f` before the jump. Inlining moves that failing call into skipped branches. The validator accepts the term, and `cont_inline_is_safe` returns `true`.

   `review_probe.exe` reports **O3 off: `Failure("error term")`; on: `Success(0)`**. Fixed pluc confirms **off rc=6; on rc=0, integer 0**. Treat general applications as potentially failing unless their execution is proven total. The shared 2D analysis has the same omission.

2. **BLOCKING — the halt exception exposes an unsound 2C truncation.** [optimize.ml:1084](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:1084) deletes the rest of a `TLet` when its RHS becomes `THalt`:

   ```text
   letcont h(r) = r in
   letcont k(p) = halt(p) in
   let ignored = jump k(div(1, ctx) -> h) in error("rest")
   ```

   With `ctx=1`, the exception permits inlining, then 2C removes `error("rest")`. Codegen treats `THalt` as a returned value, so the unshrunk program still executes that error.

   Reference evaluator: **O3 off `Failure("error term")`; on `Success(1)`**. Fixed pluc: **off rc=6; on rc=0, integer 1**. The 2C defect predates this change, but remains reachable through the accepted exception.

The complete executable inputs are in [review_probe.ml](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r1/review_probe.ml). [Fixed-pluc evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r1/review-pluc.log) contains all four exact commands and outputs.

Other requested checks:

- **Regressions:** `test_located_cps.exe -runner sequential -no-output-file` passes **32/32** at HEAD. Against archived `338343331`, the current tests produce exactly the two O3 failures for (a)/(b); (c)/(d) pass and pin the rewrites.
- **Coverage and cost:** HEAD agrees for **200, 1,000 and 5,000 seeds**. Pre-fix agrees for 200; 1,000 detects only **860**. Scratch instrumentation reaches the totality guard **27 times, declining 14**, within the default 200 seeds. Repeated defaults give identical summaries in **0.095–0.103 seconds**. Thus the default exercises the guard but misses its mutation witness.
- **Subsumption:** F1-R2 is redundant under the current analysis: every syntactic free continuation reference introduces a `TContApp`/`TPrimApp`, propagating `may_fail=true`; the halt exception has no capturing binder.
- **Other probes:** multi-parameter/error-order, located, selection/destructuring, nested-continuation and jump-argument checks preserve accept/reject outcomes. `cps_may_fail` is nevertheless incomplete for computed calls, non-Boolean conditions and some divergent applications.
- **Output survey:** independently rebuilt pre-fix CLIs and compared **three programs per language**, including CABOL EVALUATE/PERFORM cases and FC05 ports: **15/15 byte-identical at O3**. Compiler sources at `338343331` equal `0600970eb`.
- **DEBT:** the chooseUnit probe matches the documented raw rejection, identical shrink-on/off O3 artifacts, and O3 acceptance.

Repository unchanged; all probes stayed under the requested `r1/` directory.
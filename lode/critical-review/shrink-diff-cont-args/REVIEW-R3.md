**REVISE — rule 2D is fixed, but the requested moving-rewrite audit misses another continuation capture.**

**BLOCKING — array lowering does not guarantee fresh continuation names.** At [optimize.ml:274](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:274), `fresh_cont` uses a counter without reserving existing CPS names. Compilation resets that counter. Consequently, the new binder can capture a continuation used by the moved array expression.

Concrete validator-valid input, applied to `ctx = [[1,2],[3,4]]`:

```text
letcont tail_1_k_k_1(r) = error("outer") in
letcont done(v) = halt(v) in
listNth(chooseUnit((), ctx) -> tail_1_k_k_1, 2) -> done
```

Array lowering introduces another `tail_1_k_k_1` around `chooseUnit`, retargeting its jump and bypassing the error.

[Probe](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r3/array_audit.ml), through `Compile.compile_from_cps`:

| Configuration | Reference evaluator | Fixed pluc |
|---|---|---|
| O1 | `Failure("error term")` | rc=6 |
| O3, shrink disabled | `Success(2)` | rc=0, integer 2 |
| O3, shrink enabled | `Success(2)` | rc=0, integer 2 |
| O3, outer continuation renamed | `Failure("error term")` | rc=6 |

Commands: `$R/head/array_audit.exe` and `$P "$R/array-O3-shrink-on.uplc" '(con (list (list integer)) [[1, 2], [3, 4]])'`. [Fixed-pluc evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r3/head/array-audit-pluc.log).

**This predates the patch:** scratch-linked `5cc43ec8a` reproduces it. It blocks the explicitly requested all-moving-rewrites invariant, rather than identifying a regression introduced by 2D. Reserve existing names or decline conflicting generated binders. The report’s “cannot coincide” claim is incorrect.

The remaining checks passed:

- **2D:** [the guard at :1165](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:1165) matches substitution’s scopes. Original capture, lambda-body use, nested continuation definition, `TIf`, locations, and same-name references inside the RHS’s own continuation definition all reject off/on in both evaluators: reference `Failure("error term")`, pluc rc=6. Three term-shadowing controls return `7` off/on. Eleven direct capture-analysis checks passed. Lowering gives `TLetCont` **nonrecursive** scope; self-looking definition references resolve outward.
- **Audit:** 2A substitutes the argument in place ([optimize.ml:1195](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:1195)); `eliminate_not` crosses only term binders ([optimize.ml:619](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:619)). Neither exposes another continuation-capture issue.
- **Regressions:** scratch-linked base fails exactly the O3 value test and shape pin; HEAD passes **39/39**. Class (f) contains the capture shape. Base, equivalent to M6, produces **41 random-seed divergences plus witness −3**; HEAD gives **203/203 agreement**.
- **Corpus:** fresh public CLI O3 compilations of CABOL `auction_dutch.cabol` and Karda `CU-005…auction-aike.karda` match the stored base artifacts byte-for-byte: **77,297** and **56,854** bytes. I did not rerun the full survey.

Here `R` is the requested `r3` directory and `P` the supplied fixed pluc. Commands ran through `direnv exec` with `TMPDIR=$R`. Repository clean and unchanged; no Dune rebuild or Lean execution.
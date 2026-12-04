**ACCEPT — no blocking findings in the CPS fix.** Two nonblocking corrections remain.

**NONBLOCKING — the off-path UPLC safety claim is false.** [DEBT.md:2039](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/lode/DEBT.md:2039) says counter collisions are benign. [This probe](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r4/uplc_foreign.ml) constructs:

```text
λpv11_pair_a_0 ctx_100.
  let pair_101 = unConstrData(ctx_100)
  if fstPair(pair_101) + fstPair(pair_101) + pv11_pair_a_0 = 18
  then 2 else error
```

Applied to `7, Constr(6,[])`, `reset_names (); optimize_at_level O3` introduces a colliding `pv11_pair_a_0`. Command `$R/uplc_foreign.exe` reports `Failure("error term") → Success(2)`; fixed pluc confirms **rc=6 → rc=0, integer 2**. [Evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r4/fixed-pluc.log).

The **compiler-path conclusion remains correct**: codegen and list helpers mint names after reset; CSE, builtin preludes and PV11 passes continue that supply. Parameter application adds constants. An equivalent `compile_from_cps` probe retains outer `pv11_pair_a_0`, generates `pv11_pair_a_29`, and rejects in both evaluators. Narrow the debt note’s off-path claim.

**NONBLOCKING — class (g)’s argument has incorrect element-type annotations.** At [test_shrink_differential.ml:892](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/test/cps/test_shrink_differential.ml:892), rows contain integers but declare `TyList TyInteger`; the outer annotation is likewise one level too deep. Serialized input:

```text
(con (list (list (list integer))) [[1,2],[3,4],[5,6]])
```

Fixed pluc returns **rc=2**, `Expected LBRACKET but found INTEGER_LITERAL`. Use row `TyInteger` and outer `TyList TyInteger`. A scratch correction still gives **HEAD: 0 divergences; base: 47, including −4**. Command: `python3 "$R/additional.py"`. [Evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r4/additional.log).

The requested checks otherwise passed:

- **Original `array_audit`:**

  | HEAD configuration | Reference evaluator | Fixed pluc |
  |---|---|---|
  | O1 | `Failure("error term")` | rc=6 |
  | O3, shrink off | same | rc=6 |
  | O3, shrink on | same | rc=6 |

  Two-access and located-lambda variants also reject throughout; base O3 accepts `2`. The term-variable variant returns `[3,4]` at O3 before and after the fix.
- **Names/audit:** `all_names_cps` covers every relevant AST name, including lambda parameters, continuation targets and located subterms. `TError` messages and field labels are correctly excluded. Exact-set checks and 200 unique draws passed. Grep and constructor inspection confirm array lowering is the only CPS optimizer rewrite minting binders.
- **Regressions/generator:** `run_review.py` gives **41/41 HEAD**, versus one base failure, `O2 array-capture probe must reject`. The positive spelling pin passes both. HEAD differential: **203/203 shrink, 201/201 array**. O1 never runs array lowering; every class (g) argument reaches the outer error before `PListNth`, so the argument-order wart does not invalidate its rejection reference.
- **Output:** `corpus.py` gives `cmp rc=0` against the stored `5a0e8f8f3` artifacts for CABOL `auction_dutch` (**77,297 bytes**) and Karda CU-005 auction (**56,854 bytes**).

`R` is the requested `r4` directory. Commands ran through `direnv exec` with `TMPDIR=$R`. Repository unchanged; no Dune rebuild, full suite, or Lean execution.
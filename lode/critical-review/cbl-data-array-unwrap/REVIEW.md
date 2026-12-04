verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 1 of family/cbl-data-array-unwrap-20261024 (275b67a27..e70645811); author: muse. Probes: scratchpad/takeover/codex/eq/data-array-probes/r1/ (special.py, last.py).

**REVISE — the implementation works at the changed seam, but the published closure is too broad. No regression in a base-working program was found.**

- **BLOCKING — [cabol.md:1926](/Users/angerman/Projects/zw3rk/cabol-data-array/lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:1926): some typed FUNCTION positions still receive raw array Data.** `CONSTR-DATA(WS-TAG(1), LK-FIELDS)` with tag `3` and empty fields, and `COUNT-SIGNATURES-IN(WS-FLAG(1), "A")` with flag `0`, both compile but exit **6**, `"Expected integer constant"`, at O1 and default O3. Equivalent scalar inputs exit **0**. The bypasses are [transform_expr.ml:1700](/Users/angerman/Projects/zw3rk/cabol-data-array/src/cps/transform_expr.ml:1700) and [transform_expr.ml:1377](/Users/angerman/Projects/zw3rk/cabol-data-array/src/cps/transform_expr.ml:1377). These are pre-existing gaps, but contradict the new universal rule. Fix them or narrow the rule and record the exceptions.

- **NONBLOCKING — [cabol.md:1934](/Users/angerman/Projects/zw3rk/cabol-data-array/lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:1934): the manual-unwrapping warning is inaccurate.** `EQUALS-BYTES(FUNCTION UN-B-DATA(WS-ARR(2)), "AB")` succeeds at O1 and O3; the nested FUNCTION result receives no second automatic unwrap.

- **NONBLOCKING — [test/reg_CBL_data_array_builtin_args.ml:181](/Users/angerman/Projects/zw3rk/cabol-data-array/test/reg_CBL_data_array_builtin_args.ml:181): rejection checks accept unrelated faults.** The integer mismatch control exits 6 both before and after: before with a type mismatch, after with the intended error term. Both satisfy `status <> 0`.

Reproduce these with `direnv exec "$R" python3 "$P/special.py"` and `direnv exec "$R" python3 "$P/last.py"`, where `R` and `P` are the supplied worktree and probe directory. Both scripts use the fixed pluc.

The remaining claims check out within the implemented seam:

- Storage/read representation, PIC dispatch, and unchanged Data-position handling match the source and focused value probes. Qualified and dynamic LINKAGE group reads pass without double unwrapping.
- SPACES, LOW-VALUE, hex, default bytes, and PIC A initializers pass. Signed/decimal integer cases pass. HIGH-VALUE and OCCURS DEPENDING ON remain parser-refused.
- The saved survey covers all **768** tracked sources in scope: **four** changed outputs, zero compiler-status flips. Fresh O1 compilations of those four match its artifacts.
- Re-evaluated site probes produce `True`, `#414142`, and BLS elements equal to direct operations.
- A valid whole **CU-138 refund** changes from base exit **6** to unit/exit **0**, at O1 and O3. Its initializer faults before refund dispatch at base.
- The focused regression executable reports **9/9 OK**.

Whole-contract reachability for CU-145/229/230 remains unestablished. The full survey was inspected, not rerun. Repository status remains clean.
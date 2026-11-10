# Independent review r1 of lane 62 (257316527..3903f0c7b)

Reviewer: Claude Fable (subagent), the campaign reviewer by user decision 2026-11-09. Date 2026-11-10. Verbatim. Probes: scratchpad takeover/perfbudget/review-r1/.

Reviewer: Claude Fable (subagent), lane 62 review r1, 2026-11-10

**Verdict: REVISE**

Probes: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/perfbudget/review-r1/` (`*.cbl`, `compile_matrix.sh`, `eval_matrix.sh`, `out/`, `cbl37.log`). HEAD = perfbudget `_build/default/src/cabol.exe` (3903f0c7b, rebuilt, -j 1); MAIN = 257316527; PRE58 = 859baa83d; REF = 5a5cb013e; fixed pluc.

## BLOCKING

**1. Value regression on the shared path for subscripted OCCURS reads, reachable at the ambient budget (no env var).**
Input `cmp_big.cbl`: the lane-62 small linkage (`DATUM / 15 G OCCURS 2 TIMES / 20 INPUT-N PIC 9(3)`), MEASURE padded with 800 `COMPUTE L = L + 1.` then `IF INPUT-N(2) = 7 COMPUTE L = 1 ELSE COMPUTE L = 2 END-IF.`, two PERFORM sites, `GOBACK RETURNING L`. Well-formed datum `Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]]]`:

| compiler | ambient default | ambient -O 1 | budget 0 |
|---|---|---|---|
| MAIN 257316527 | `(con integer 1)` | `(con integer 1)` | `(con integer 1)` |
| HEAD 3903f0c7b | fault `unConstrData((List [Constr 0 [I 5], Constr 0 [I 7]]))` | same fault | same fault |
| PRE58 / REF | same fault | same fault | same fault |

Same pattern at budget 0 for `sub1` (`COMPUTE L = INPUT-N(1)`: MAIN 5, HEAD fault), `sub2` (7), `sum` (12), `redef` (5); the pasted path gives the correct values on every compiler (`cmp` default: 1). Mechanism (`CABOL_DEBUG_PERFORM_CALLS`): HEAD selects `params=[INPUT-N;L] args=[other;var:L]`, MAIN `params=[L]`. The body's subscripted read resolves through the enclosing linkage chain (`G` is indexed first) and never needs an `INPUT-N` binder; the new raw-chain argument `DATUM.G.INPUT-N` is evaluated strictly at every call site and applies `unConstrData` to the OCCURS list, so every valid datum faults. Lane 58 K1 had (as a side effect) repaired exactly this pre-58 defect; dec11ace8 reverts that repair for all PIC-bearing OCCURS leaves, trading a compile-time crash for `LENGTH OF <leaf>` against a run-time reject-on-valid-data for every subscripted leaf read in an over-budget paragraph. Expected: a leaf whose only mentions are subscripted stays out of `linkage_params` (src/cps/transform_perform.ml:5146); only a bare (unsubscripted) K_table mention needs a binder — and see note B on what that read even means.

**2. Regression cells do not discriminate this.** test/reg_CBL58_perform_occurs_capture.ml lane-62 cells (`test_occurs_leaf_shared`) evaluate only `Constr 0 [I 0]` and `Constr 0 [I 42]`, both non-navigable, and pin fault texts; there is no well-formed datum and no value assertion, so the suite is 5/5 OK on a build with finding 1. They are sensitive to the free-variable crash (MAIN b0 rc 1 on `len_small`), but not value-level. Add at least one subscripted-leaf cell at budget 0 and one over-budget ambient cell with a well-formed datum asserting the pasted value (5/7/12/1), plus the reject twin (short list `Constr 0 [List [Constr 0 [I 5]]]`).

## Nonblocking

A. Q2 inlined path: default-budget bytes identical to MAIN for 8/8 small probes and 247/247 compiling `examples/**/*.{cabol,cbl}` (6 refuse on both). `cmp_big` differs at default as expected (shared on both; MAIN correct, HEAD faults — finding 1).

B. Q3 `f2-len-occ-thr`: the cell is `KInt`, so it never used the lane-37 reference (CABOL_LANE37_F feeds only KUnknown cells); `Identical` compares HEAD with CABOL_MATRIX_BASE. At budget 0 HEAD now compiles while MAIN refuses, so `Identical@b0` fails by construction; HEAD b0 bytes also differ from REF and PRE58. Scoping to `b1` is therefore a weakened assertion only in that nothing value-level replaced it: at budget 0 HEAD, PRE58 and REF all fault `unConstrData((List …))` on the well-formed datum, i.e. `LENGTH OF INPUT-N` (unsubscripted OCCURS leaf) has no defined value on any compiler. Decide the semantics (likely a located refusal: "INPUT-N needs a subscript") and pin it as a `Decided`/`RefuseBoth` cell rather than relying on the CBL58 fault pins. The CBL37 suite under this configuration is not discriminating (247/279 fail with "MAIN compiles"/"MAIN unexpectedly agrees" — pre-existing base drift); the cell itself did not fail.

C. Q4 refusal at default on `len_small` (all four compilers): `error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N` + `note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.` No source location, self-declared compiler bug. Pre-existing; backlog (same class as `f2-len-9-thr` etc.).

D. Other read kinds: `nopic` (no-PIC leaf) and `leng` (`LENGTH OF G`) agree on all compilers/budgets (5 and 2); `nested` (leaf under a group under OCCURS) faults identically on all compilers/budgets on the pasted path too (pre-existing). No further free-variable crash found.

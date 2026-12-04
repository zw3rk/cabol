Reviewer: Claude Fable (subagent), lane 62 review r2, 2026-11-10

Scope: /Users/angerman/Projects/zw3rk/cabol-perfbudget, branch family/perform-budget-20261110, HEAD c31b456d2
(048e280f1 B1 + CBL-81, 031f51ade B2 cells, 38b3db1e3 register, c31b456d2 merge main 13d1e16ea).
Compilers: HEAD = worktree `_build/default/src/cabol.exe` (rebuilt, `DUNE_CACHE=disabled dune build -j 1`);
MAIN = 257316527; R1 = round-1 control 3903f0c7b (T/perfbudget/r2/wt3903). Evaluator: the fixed pluc.
Probes, scripts and outputs: this directory (`cm.sh`, `ev.sh`, `*.cbl`, `out/`, `sweep/`, `cbl37.log`).
Well-formed datum W = `Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]]]`; short twin S = `Constr 0 [List [Constr 0 [I 5]]]`.

## Verdict: ACCEPT

No blocking findings. B1 and B2 from r1 are fixed and the controller ruling is implemented as stated.

## (1) r1 probes re-run (HEAD vs MAIN at default, -O1, budget 0, budget 0 + -O1)

| probe | W (all 4 modes, HEAD = MAIN) | S (all 4 modes, HEAD = MAIN) | bytes HEAD vs MAIN |
|---|---|---|---|
| cmp_big (shared at ambient, fn=3) | 1 | `headList: empty list` | identical, all 4 |
| sub1 | 5 | 5 | identical |
| sub2 | 7 | `headList: empty list` | identical |
| sum | 12 | `headList: empty list` | identical |
| redef | 5 | 5 | identical |
| cmp | 1 | `headList: empty list` | identical |
| leng (`LENGTH OF G`) | 2 | 1 | identical |
| nopic | 5 | 5 | identical |
| nested | `unConstrData((List ...))` fault | same fault | identical |
| len_small / len_big | HEAD: `len_small.cbl:26:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 TIMES); use a subscript, e.g. INPUT-N(1)` in all 4 modes (len_big `826:24`); MAIN: unlocated `[BE-CPS-WF]` in all 4 | | |

R1 control (3903f0c7b) on W at budget 0: cmp_big/sub1/sum fault `unConstrData((List ...))` (the r1 B1 defect); HEAD returns 1/5/12. `CABOL_DEBUG_PERFORM_CALLS`: cmp_big HEAD `params=[L]` = MAIN; R1 `params=[INPUT-N;L]`.

## (2) Bare-read forms (HEAD vs MAIN, budget 0 and default)

Every bare element position refuses located CBL-62 on both, same text and position: MOVE (`26:17`), IF (`26:15`), ADD (`26:16`), COMPUTE (`26:24`), DISPLAY (`26:20`), EVALUATE subject (`26:21`), EVALUATE TRUE WHEN (`27:20`), REDEFINES leaf `MOVE INPUT-R` (`28:17`), OCCURS DYNAMIC leaf `MOVE INPUT-N` (CBL-62 "variable-length table").
LENGTH OF is the only escape on MAIN and HEAD now refuses it located CBL-81 in every consumer position: COMPUTE, `IF LENGTH OF INPUT-N > 0` (`26:15`), `IF LENGTH OF INPUT-N = 3`, REDEFINES leaf `LENGTH OF INPUT-R`, PIC X leaf, OCCURS DYNAMIC leaf ("variable-length table G (OCCURS DYNAMIC)"), nested leaf under group H (`27:24`), and the group H itself (`H is an element of the table G`). MAIN gives unlocated `[BE-CPS-WF]` on all of these. STRING/INSPECT/`MOVE LENGTH OF`/`DISPLAY LENGTH OF`/`PERFORM ... USING`/`GOBACK RETURNING INPUT-N` are syntax errors on both (not language forms). No bare form yields a value or a runtime fault on the shared path any more.

## (3) CBL-81 guard (src/cps/transform_expr.ml refuse_bare_occurs_leaf_length_of)

No false refusal found: `LENGTH OF G` 2 and OCCURS DYNAMIC `LENGTH OF G` 2 (S: 1); table `LENGTH OF TBL` 2; leaf under a non-OCCURS group `LENGTH OF INPUT-N` 3; WS table leaf `LENGTH OF N` 2 and `N(2)` 42; `PERFORM VARYING I ... ADD INPUT-N(I)` 24 (S: headList fault); multiply-bound `INPUT-N` (WS + LINKAGE) stays CBL-77 on both; `IF SIGNATORY CONTAINS ...` (CU-061) unchanged. All equal to MAIN. The guard is reached from the one AELengthOf lowering site, so mixed `INPUT-N(1) + LENGTH OF INPUT-N` refuses CBL-81 at the LENGTH OF operand (`26:37`).

## (4) Capture change (src/cps/transform_perform.ml)

Sweep of 670 tracked sources (examples/**, test/contracts, test/golden): default budget 643 identical to MAIN, 0 differ, 27 refuse on both with equal rc; budget 0: 623 identical, 1 differs, 46 refuse on both, 0 rc differences. The one budget-0 difference is CU-061-aiken-upgradable-multisig: HEAD `COUNT-PRESENT-SIGNATURES params=[SIGNATORY;WS-IDX;WS-PRESENT]`, MAIN `[WS-IDX;WS-PRESENT]`, R1 adds `MULTISIG-SIGNATORY` too. Verdicts agree on four contexts (2-of-5 thr 2 accept, 1-of-5 thr 2 reject, none thr 1 reject, 3-of-5 thr 3 accept) at default and budget 0. Same pattern for `LENGTH OF TBL` (HEAD/R1 `[L;TBL]`, MAIN `[L]`; value 2 and three reject datums identical). Subscripted-only table `TBL(2)` now `[L]` = MAIN (R1 had `[L;TBL]`); two tables `INPUT-N(1) + INPUT-M(2)` 12 on both. `mentioned_identifiers` has no consumer outside the linkage capture (grep), so WS behavior is untouched (WS table probes identical).

## (5) Tests

reg_CBL58_perform_occurs_capture: HEAD 10/10 OK with the real pluc. On the R1 control build (identical test file, 3903f0c7b compiler) exactly the 7 new cells fail (sub1, sub2, sum, redef, cmp-big value cells; bare refusal default and budget 0); the 3 lane-58 cells pass on both. Value cells assert the pasted values (5/7/12/5/1), the shared-path marker, and the short-list verdict per mode.
reg_CBL37 `f2-len-occ` and `f2-len-occ-thr` are `RefuseBothMsg` with the located CBL-81 text (`22:24`, `26:24`) and the MAIN BE-CPS-WF text; `-thr` runs at `b0 @ b1`. Both pass in my run (CABOL_REVIEW_CLI=HEAD, CABOL_MATRIX_BASE=MAIN 257316527, CABOL_LANE37_F=5a5cb013e). The suite as a whole fails 247/279 in this configuration, identically in r1 and r2 (pre-existing base drift: "MAIN compiles", "MAIN unexpectedly agrees"); it is not a discriminating gate here beyond the two cells.

## (6) `nested` class

Correctly out of scope. Subscripted `INPUT-N(1)` under group H under `G OCCURS` faults `unConstrData((List ...))` on W and S on every compiler, both paths and all budgets (bytes identical HEAD vs MAIN): a pre-existing pasted-path lowering defect, not a capture-set issue, and not the one-line cause. The bare `LENGTH OF INPUT-N` and `LENGTH OF H` in that shape are now located CBL-81 (ruling class). Backlog it.

## Nonblocking notes

N1. test/reg_CBL58_perform_occurs_capture.ml:392-399 still carries the round-1 header text ("The fixed selector keeps every PIC-bearing LINKAGE read a parameter ... pinned Identical by reg_CBL37's f2-len-occ-thr"); it contradicts the round-2 behavior and the cells below it. Update the comment.
N2. Report wording: "tables ... keep a parameter exactly as before" is true relative to R1, not MAIN. A bare PIC-bearing table read (LENGTH OF TBL, `SIGNATORY CONTAINS`) is a raw parameter on HEAD and not on MAIN (bytes differ at budget 0 for CU-061 only); verdicts agree on all probes. Acceptable; record it as a known HEAD-vs-MAIN shared-path shape difference.
N3. Pre-existing, outside the ruling's class (backlog): (a) `LENGTH OF TX-ID` (PIC X(32) leaf under a non-OCCURS LINKAGE group) in a threaded paragraph: default budget unlocated `[BE-CPS-WF] Free variable ... TX-ID` on HEAD and MAIN; at budget 0 both compile and fault `Expected list constant` on a valid datum (q3_sig_len). (b) `SEARCH G ... WHEN INPUT-N(GI) = 7` with `G OCCURS 2 TIMES INDEXED BY GI` on LINKAGE in a shared paragraph: budget 0 unlocated `[BE-CPS-WF] Free variable ... GI` on HEAD and MAIN (the index binder is not captured); at default both return 0 on W where element 2 equals 7 (needs triage: probe form or SEARCH semantics; identical bytes on both compilers).
N4. CBL-81 on a group under OCCURS suggests `H(1)`, which then meets the group-length refusal (CBL-71); the hint is slightly misleading for groups. Minor.

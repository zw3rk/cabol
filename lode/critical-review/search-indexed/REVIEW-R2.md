Reviewer: Claude Fable (subagent), lane 65 review r2, 2026-11-10

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-searchidx, branch family/search-indexed-20261110,
HEAD 5827c6d0b (bd2af2dda B1+B2, cf44d34d7 B3+B4, a23183977 cells, 5827c6d0b USAGE), reviewed against
r1 at 306c7101a and MAIN 7a0dfcc8f (author's main-wt exe, unchanged since r1). Read-only review.
HEAD exe `_build/default/src/cabol.exe` 12:58, no src file newer; `dune build -j 1 @install` plus the
suite executables rebuilt clean (DUNE_CACHE=disabled, under timeout). Evaluator: the exact nix-store
pluc via T/searchidx/review-r2/run.sh (a copy of the r1 runner; HEAD and MAIN, default / b0 / -O1).
Probes: T/searchidx/review-r2/probes/ (all r1 probes copied, plus r2_*); raw results out/r1-rerun.txt,
out/r2-new.txt, out/suites.txt. Datum notation as in r1: `[a,b]` is a 2-element table of one-field groups;
most probes return `R = L*10 + GI` or `L*100 + GI*10 + J`.

# Verdict: REVISE (one new blocking defect in the round-2 VARYING code; B1-B4 themselves are fixed)

B1-B4 all give the COBOL values at default, -O1 and budget 0, pasted and shared. The new cells are
value-level and discriminating. The sweep is byte-identical except for the explained, allowed MAIN value
change. One new code path introduced in round 2 fails: `SEARCH ... VARYING` of a LINKAGE data item.

# BLOCKING

## B5 (new in r2). VARYING a LINKAGE integer item: unlocated `[BE-CPS-WF]` compiler-bug failure on the
pasted path; a non-COBOL value on the shared path

COBOL: identifier-2 in VARYING may be any integer data item; a LINKAGE item is one. Round 2 added
`Transform_expr.search_varying_is_data` (transform_expr.ml, new) and the unwrap branch in `with_entry`
(`src/cps/transform.ml:4916-4936`), which reads the entry value as `TPrimApp (PUnIData, [ mk_var vv ], k)`
(`:4936`). A LINKAGE leaf is not a plain CPS variable, so `mk_var vv` is free.

Probe `probes/r2_vary_link.cbl` (DATUM: `15 JJ PIC 9(3). 15 G OCCURS 2 TIMES INDEXED BY GI ...`;
`SET GI TO 1. SEARCH G VARYING JJ WHEN INPUT-N(GI) = 7 COMPUTE L = 1 END-SEARCH. COMPUTE R = L*100 +
GI*10 + JJ.`), datum `Constr 0 [I 5, List [Constr 0 [I 5], Constr 0 [I 7]]]`:

| | COBOL | HEAD default / b0 / -O1 | r1 (3abfb7286) | MAIN |
|---|---|---|---|---|
| R | 126 (JJ 5 -> 6) | `[BE-CPS-WF] Free variable in CPS (compiler bug): JJ` (all three) | not probed | 15 (compiled; JJ untouched) |

Same program in a twice-performed paragraph (`r2_vary_link_shared`, M: `SET GI TO 1` + the SEARCH; COBOL
127): HEAD default the same BE-CPS-WF failure; HEAD b0 125 (JJ unchanged: LINKAGE names never ride
`results`, and the function body's entry read is a parameter so it does not crash). Inside an inline loop
(`r2_vary_link_loop`, `PERFORM 1 TIMES` around the SEARCH) HEAD gives 126 at every budget, because the
loop accumulator binds JJ before the SEARCH. So the branch works only when something else has already
bound the name; its only direct use crashes.

Resolution is the user's: CABOL treats LINKAGE as read-only (CBL-57), and VARYING writes the item, so a
located refusal ("SEARCH ... VARYING JJ writes the LINKAGE item JJ", CBL-57 family) is the consistent
CABOL answer; the alternative is to read the entry through the lowering's own LINKAGE read and return
the item on the shared path, which contradicts the read-only invariant. Either way the unlocated
compiler-bug exit on a program MAIN compiled must go, and a cell must pin the choice. The analogous
WORKING-STORAGE cases are all correct (B2 table below).

# Round-1 findings: fixed

| finding | probe | COBOL | r1 HEAD | r2 HEAD default / b0 / -O1 | MAIN |
|---|---|---|---|---|---|
| B1 SEARCH ALL ignores entry | q3_sall_start2 `SET GI TO 2`, [7,5] | 11 | 3 | 11 / 11 / 11 | 2 |
| B1 found / miss from 1 | q3_sall [5,7] / [5,5] AT END | 12 / 93 (miss index unpredictable; n+1 pinned) | 12 / 93 | 12 / 93 | 91 / 91 |
| B2 negative offset | q2_varyj_off `J=1, GI=2`, [7,5] | 121 | 33 | 121 | 121 |
| B2 positive offset, WHEN on GI | q2_varyj_par `J=5, GI=1`, [5,7] | 126 | 122 | 126 | 12 |
| B2 other table's index | q2_varyhi `HI=5`, G=[5,7] | 126 | 122 | 126 | 12 |
| B2 zero offset | q2_varyj `J=1, GI=1`, [5,7] | 122 | 122 | 122 | 112 |
| B2 same-table index | q2_varygi | 12 | 12 | 12 | 12 |
| B3 nested SEARCH, no inner SET, shared | q4_nested_search2 | 222 | 222 / b0 221 | 222 / 222 / 222 | 11 / b0 Free variable |
| B4 loop exit, PERFORM VARYING | q1_pv2 | 12 | 11 | 12 / 12 / 12 | 1 |
| B4 loop exit, PERFORM n TIMES | q4_times_search_once | 12 | 11 | 12 | 1 |

B1 and B3 fixes are the one-site changes named in r1 (`transform.ml:4744-4751` `~ignore_entry:true`;
`transform_perform.ml` walker arms now recurse into WHEN/AT END and TIMES/TestAfter bodies). B4 is
`collect_search_stepped_indices` (transform_perform.ml, new) added to `mutated` in all four inline-loop
transforms; loops without SEARCH return `[]`, so their terms are unchanged (sweep below).

# (2) The offset rule in detail (`voff = VARYING_entry - INDEX_entry`, bound once at entry)

| case | probe | COBOL | HEAD d / b0 / -O1 | MAIN |
|---|---|---|---|---|
| exhaustion, data item, `J=1, GI=2`, [5,5] | r2_vary_miss | 32 (GI 3, J 1+(3-2)=2) | 32 | 22 |
| exhaustion, `J=5, GI=1`, [5,5] | r2_vary_miss_par | 37 (J 5+2) | 37 | 12 |
| entry above n, `GI=3, J=1`, [5,7] | r2_vary_above | 31 (nothing examined, J untouched) | 31 | fault headList |
| hit, other table's index `HI=5` | q2_varyhi | 126 | 126 | 12 |
| same-table index | q2_varygi | 12 | 12 | 12 |
| data item inside `PERFORM 1 TIMES`, `J=5` | r2_loop_vary_j | 126 | 126 | 15 |
| LINKAGE data item | r2_vary_link | 126 | BE-CPS-WF (B5) | 15 |

"Unreadable" VARYING names keep the legacy position literal (`search_varying_reads_as_integer` false):
- undeclared name (`r2_vary_undecl`: `SET GI TO 2. SEARCH G VARYING Q WHEN INPUT-N(Q) = 7`, [7,5], R =
  L*10+GI): HEAD 3 (Q bound to the literal, but the scan now starts at GI = 2, so only position 2 is
  examined), MAIN 12. COBOL rejects an undeclared identifier, so there is no COBOL value; it is
  reachable, and it is a MAIN value change on a program COBOL would not compile. Not blocking; a located
  refusal of an undeclared VARYING name on an INDEXED BY table would be cleaner than a silent literal (N1).
- alphanumeric item (`r2_vary_alpha`, `J PIC X`): HEAD 12 = MAIN 12; COBOL rejects a non-integer item.
Tables without INDEXED BY: `q2_noidx_vary` and `q2_noidx_impl` byte-identical to MAIN at default, b0, -O1
(cmp of the r2 HEAD UPLC against the r1 MAIN UPLC).

# (3) B4 threading across loop forms (single call, GI read after END-PERFORM, [5,7], COBOL 12)

| loop form | probe | HEAD d / b0 / -O1 | MAIN |
|---|---|---|---|
| PERFORM VARYING K | q1_pv2 | 12 | 1 |
| PERFORM n TIMES | q4_times_search_once | 12 | 1 |
| PERFORM UNTIL | r2_loop_until | 12 | 1 |
| PERFORM WITH TEST AFTER UNTIL | r2_loop_testafter | 12 | 1 |
| PERFORM VARYING K, V IN map (author's map_loop_search.cbl, datum with `Map [(I 1, I 2)]`) | au_maploop_a | 12 | 1 |
| SEARCH ALL inside TIMES, `GI=2`, [7,5] | r2_loop_sall | 11 | 2 |
| two iterations, AT END resets GI, `ADD GI TO L` | r2_loop_two | 42 | 1 |
| VARYING J (no INDEXED BY) inside TIMES, J=1 | r2_loop_vary_noidx | 12 | 11 (allowed MAIN change, see (4)) |

Non-SEARCH loop variables are unchanged: `r2_genloop` (`PERFORM VARYING K ... COMPUTE X = K + 1 ...
R = X*10+K`) 33 on HEAD and MAIN at every budget; the author's gen_loop_ws.cbl 23 on both. There is no
general loop-write defect; the r1 loss was specific to SEARCH position rebinds, as the author says.

Sweep (author's T/searchidx/r2/sweep.log, 670 tracked files, HEAD 5827c6d0b vs MAIN 7a0dfcc8f, default
and b0, same script and file list as r1): default 666 IDENTICAL + 4 fail identically, b0 648 IDENTICAL +
22 fail identically; no DIFF row. Of the both-fail rows, 3 default and all 22 b0 are the r1 set (negative
fixtures and the pre-existing budget-0 "cannot lower PERFORM ... may halt" refusals; identical file sets
to r1 by name, one b0 row duplicated). The fourth default row is CU-229-scalus-merkle-patricia-forestry
with rc=124 on BOTH sides, i.e. the 300 s sweep bound on a contended host, not a compiler difference;
recompiled here with a 900 s bound (about 6.7 min per side on the loaded host), HEAD and MAIN produce
byte-identical UPLC (1359667 bytes, `cmp` clean; out/cu229-{HEAD,MAIN}.uplc). The 22 b0 both-fail rows are the
same 22 files as in the r1 sweep (recounted: 22 rows, 22 unique names, 648 IDENTICAL, 670 total in both).
So no tracked program's bytes change; the untracked VARYING-in-loop probes are the only MAIN value changes.

# (4) bl_tmv 21 -> 22

`q4_times_vary_shared` (table without INDEXED BY; M: `SET J TO 1. PERFORM 1 TIMES SEARCH G VARYING J WHEN
INPUT-N(J) = 7 ADD 1 TO L END-SEARCH END-PERFORM.`, performed twice, R = L*10+J, [5,7]): MAIN default 21
(J reverted to 1 at loop exit), HEAD default 22 (J = 2, the found position). Under the COBOL rule the
VARYING item keeps its last value after the loop, so 22 is the COBOL reading given CABOL's implicit index
for a table without INDEXED BY; confirmed as the B4 effect (same program without the loop already gave
J = 2 on MAIN). At b0 both compilers still return `(con unit ())` (backlog N2). The analogous
`q4_times_noidx_shared` (no VARYING, `G_IDX` only) stays 21 on both, as expected: the implicit alias is
not threaded.

# (5) Cells and USAGE.md

The 12 new cells use the same forked-compile + pluc harness at default and b0 (28/28 OK on HEAD, sequential
runner). Eight are discriminating against 3abfb7286 by my r1 values of the same programs: search-all-start2
(r1 3, want 11), vary-off (33 / 121), vary-par (122 / 126), vary-miss (r1 would bind J := 3, want 32),
vary-other-index (122 / 126), nested-shared (b0 221 / 222), loop-varying (11 / 12), loop-times (11 / 12).
The other four pin behaviour that was already right (vary-same-index 12, start-above 93, two-tables 21,
when-sets-gi 19). Missing: a LINKAGE VARYING cell (B5), an unreadable-VARYING cell (N1).

USAGE.md (5827c6d0b): the serial-start, offset ("incremented by the same amount and at the same time",
the `GI = 2, J = 1` worked example, exhaustion `J0 + (n + 1 - G0)`), SEARCH ALL ("the initial setting
... is ignored", miss pinned to n+1), nested/loop statements, case-sensitivity and `COMPUTE` stepping
paragraphs all match the probed behaviour and the ISO 2002 14.8.33 / IBM LRM rules as I read them. Two
inaccuracies: "`VARYING` ... a numeric data item" is implemented for WORKING-STORAGE items only (B5), and
"an undeclared ... name keeps the historical position-literal binding" is true of the binding but the
scan still starts at the entry index, so the value differs from MAIN (N1); say so or refuse.

# (6) Diff 306c7101a..5827c6d0b, other checks

Single lowering path kept (SearchAll -> `transform_search_unrolled ~ignore_entry:true`); `bind_at` /
`with_entry` mint binders lazily so non-offset paths stay byte-identical (confirmed by the sweep and the
cmp controls); `.mli` exports the two new predicates with comments; `collect_search_stepped_indices`
mirrors `direct_sites_in_stmts` coverage including THRU and performed paragraphs. `search_varying_is_data`
is the one wrong piece (B5). No Midnight or lane-64 files touched.

Suites on HEAD (CABOL_REVIEW_CLI = HEAD exe, OUNIT_RUNNER=sequential, direct executables, out/suites.txt):
reg_search_indexed 28 OK, test_search 3 OK, reg_CBL37_binder_scope 20 OK, reg_CBL41_loop_boundaries 177
OK, reg_CBL41b_branch_continuations 52 OK, reg_C04_target_walkers 5 OK, reg_C05_typecheck_recursion 4 OK,
reg_CBL58_perform_occurs_capture 10 OK, test_located_cps 45 OK, test_cps_producer_seams 18 OK,
reg_ws_databind_flows 36 OK. Item B and the r1 Q1/Q4/Q5/Q6 probes re-run unchanged on r2 HEAD
(out/r1-rerun.txt: all the r1 "verified" values reproduce; q4_case57 1, q4_case2 11 and q5_idx_read_noset
51 unchanged and now documented).

# Nonblocking notes

N1. Undeclared VARYING name on an INDEXED BY table: silent legacy literal, value changed vs MAIN (3 vs 12,
`r2_vary_undecl`); COBOL rejects it. Suggest a located refusal.
N2. Backlog, pre-existing (MAIN identical): SEARCH inside `PERFORM n TIMES` in a shared paragraph returns
`(con unit ())` at b0 (`bl_tmv`, `bl_tns`); `PERFORM UNTIL` pasted/shared value split (`bl_until` 11 / 21
on both compilers; `q4_until_search` HEAD 12 pasted vs 22 shared, the shared value being the COBOL one).
Not changed by this lane.
N3. The author's sweep bound (300 s) is too short for CU-229 on a loaded host; raise it or re-run the
timeouts, as done here.

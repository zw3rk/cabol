Reviewer: Claude Fable (subagent), lane 65 review r1, 2026-11-10

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-searchidx, branch family/search-indexed-20261110,
base main 7a0dfcc8f, HEAD 3abfb7286 (0ab6dfcee item A, 31e0da076 item B, 3abfb7286 notes/docs/test).
Read-only review. MAIN = the author's detached worktree at 7a0dfcc8f (T/searchidx/r1/main-wt,
`_build/default/src/cabol.exe`, built 11:20). HEAD exe = lane `_build/default/src/cabol.exe` (09:28; no
src file newer). Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc, invoked by
exact path from T/searchidx/review-r1/run.sh. Every value below is a real pluc result on a compiled
UPLC file; "default / b0 / o1" are the ambient budget (pasted), CABOL_DEBUG_PERFORM_CALL_BUDGET=0
(shared) and -O 1. Probes: T/searchidx/review-r1/probes/*.cbl; raw results: out/q1.txt, out/q2-6.txt
and the later out/*.uplc, *.cmp files; suite logs: out/suites*.txt; sweep: sweep.log.

Datum encoding (as in the author's cells): a 2-element table of one-field groups is
`Constr 0 [List [Constr 0 [I a], Constr 0 [I b]]]`, written `[a,b]` below. Most probes return one
integer `R = L*10 + GI` (or `L*100 + GI*10 + J`) so one value shows both the WHEN outcome and the index.

# Verdict: REVISE

Items B and C are correct and complete. Item A is correct on the straight-line pasted and shared paths
for the plain `SEARCH G` forms (all Q1 cells match ISO 2002 / IBM Enterprise COBOL serial SEARCH), but
three value-level defects remain inside the decided contract, and one shared-path capture gap gives a
different value at budget 0 than on the pasted path.

# BLOCKING

## B1. SEARCH ALL on an INDEXED BY table honours the index's entry value (COBOL ignores it)

Standard: ISO/IEC 1989:2002 14.8.33.3 (SEARCH, format 2) and IBM Enterprise COBOL LRM, SEARCH ALL:
"The initial setting of the index-name for identifier-1 is ignored and its setting is varied during the
search operation." HEAD reuses the serial lowering with the entry-value start capture, so `SEARCH ALL`
skips every element below the current index.

Probe `probes/q3_sall_start2.cbl`: `SET GI TO 2. SEARCH ALL G WHEN INPUT-N(GI) = 7 COMPUTE L = 1
END-SEARCH. COMPUTE R = L * 10 + GI.` on `[7,5]`:

| | COBOL | HEAD default / b0 / o1 | MAIN |
|---|---|---|---|
| R | 11 (found at 1, GI = 1) | 3 / 3 / 3 (nothing examined below 2; L = 0, GI = 3) | 2 (ignored GI; GI untouched) |

Cause: `src/cps/transform.ml:4748` lowers `SearchAll` through `transform_search_unrolled ctx table_name
None [when_clause] at_end`, and `transform.ml:4869` (`TLet (start_var, TVar first_idx, rebuild 1)`)
makes the scan start at the entry value for every INDEXED BY table. SEARCH ALL must start at 1 (the
found position still lands in GI, which is what decision (f) asks). One-site fix: pass a flag from the
`SearchAll` arm so the ALL path uses a literal start of 1 (no entry capture; the exhausted path may keep
occurs+1, the standard leaves the index "not predictable" there). The author's `sall`/`sallgi` cells
(SET GI TO 1) cannot see this.

The found and not-found cases from the entry value 1 are right: `q3_sall` `[5,7]` HEAD 12 (MAIN 91),
`[5,5]` with AT END HEAD 93 (MAIN 91).

## B2. SEARCH ... VARYING assigns the VARYING item to the position instead of stepping it in parallel

Standard (ISO 2002 14.8.33.3 format 1 rule for VARYING; IBM LRM "VARYING phrase"): if the VARYING
operand is an index of the searched table it is the search index; if it is an index of another table
or an integer/index data item, "it is incremented by the same amount as, and at the same time as, the
index-name associated with identifier-1 is incremented". SEARCH never initialises or assigns it. HEAD
binds every stepped name, VARYING item included, to the position literal (`transform.ml:4837`,
`fun v acc -> TLet (v, mk_value (VInt index), acc)` over `stepped`), so the VARYING item equals the
table index at each step. That only coincides with COBOL when the two entry values are equal.

| probe | program (table G INDEXED BY GI, 2 elements) | datum | COBOL | HEAD d/b0/o1 | MAIN |
|---|---|---|---|---|---|
| `q2_varyj` | `J VALUE 1. SET GI TO 1. SEARCH G VARYING J WHEN INPUT-N(J) = 7 ... R = L*100+GI*10+J` | [5,7] | 122 | 122 | 112 |
| `q2_varyj_off` | `J VALUE 1. SET GI TO 2. SEARCH G VARYING J WHEN INPUT-N(J) = 7 ...` | [7,5] | 121 (GI=2 examined with J=1: INPUT-N(1)=7 hits) | 33 (L=0, GI=3, J=3) | 121 |
| `q2_varyj_par` | `J VALUE 5. SET GI TO 1. SEARCH G VARYING J WHEN INPUT-N(GI) = 7 ...` | [5,7] | 126 (J stepped once: 5 -> 6) | 122 (J := 2) | 12 |
| `q2_varyhi` | two tables; `SET GI TO 1. SET HI TO 5. SEARCH G VARYING HI WHEN INPUT-N(GI) = 7 ... R = L*100+GI*10+HI` | G=[5,7] | 126 | 122 | 12 |
| `q2_varygi` | `SEARCH G VARYING GI` (same-table index) | [5,7] | 12 | 12 | 12 |

The order said: report any VARYING difference before changing it and do not go beyond what INDEXED BY
requires. The author reported MAIN's difference (only the VARYING name stepped) and replaced it with
another non-COBOL rule described in the report and USAGE.md as "steps it in parallel", which the
values above contradict. This needs the user's decision, not the reviewer's: either (i) implement the
parallel increment (VARYING item = its entry value + (position - GI entry value); for a non-index item
this is a run-time value, no longer a K_element literal), or (ii) keep the HEAD rule and document it
explicitly as a CABOL deviation ("the VARYING item is set to the position", with the `q2_varyj_off`
example), and add a cell either way. The common case (both entry values 1, `q2_varyj`) is right.

## B3. Shared path: a SEARCH nested in another SEARCH's WHEN/AT END body loses its index after the call

`transitive_search_indices` (`src/cps/transform_perform.ml:4489`) says "nested IF/EVALUATE/SEARCH arms
included", but its `SearchBasic`/`SearchAll` arms (`:4497`, `:4501`) add the stepped indices of that
SEARCH and do not walk `when_clauses` or `at_end`; `PerformTimes` and `PerformTestAfter` bodies are not
walked either (only Varying/Until/VaryingMap at `:4504-4506`). A nested SEARCH's index therefore never
rides `results`, and the caller reads the stale pre-call value only on the shared path.

Probe `probes/q4_nested_search2.cbl` (tables G INDEXED BY GI, H INDEXED BY HI; MAIN-LOGIC: `SET HI TO 1.
PERFORM M. PERFORM M. COMPUTE R = L*100 + GI*10 + HI.`; `M. SET GI TO 1. SEARCH G WHEN INPUT-N(GI) = 7
SEARCH H WHEN INPUT-M(HI) = 5 ADD 1 TO L END-SEARCH END-SEARCH.`) on G=[5,7], H=[7,5]:

| | COBOL | HEAD default | HEAD b0 (shared, 3 `__cabol_perf_fn_` sites) | MAIN |
|---|---|---|---|---|
| R | 222 | 222 | 221 (HI stale at 1) | 11 / b0: `[BE-CPS-WF] Free variable GI` |

With `SET HI TO 1` inside the WHEN body instead (`q4_nested_search`), HI is in `writes` and the value is
222 on both paths, which is why the author's cells did not see it. Fix: recurse into the SEARCH arms
(and the two missing PERFORM forms) in the walker; a budget-0 cell with a nested SEARCH.

## B4 (decision needed, inherited design). GI reverts at the exit of an inline PERFORM loop

The decision says GI holds the found position after END-SEARCH. Inside `PERFORM VARYING/UNTIL/TIMES ...
END-PERFORM` the position TLets are iteration rebinds and, by design (`transform_perform.ml:4484-4485`
"never feeds loop-accumulator threading"), are not threaded out of the loop unless the same name is
also written inside the body. So a SEARCH inside an inline loop leaves GI correct inside the body but
restores the entry value after END-PERFORM.

| probe | program | datum | COBOL | HEAD d/b0 | MAIN |
|---|---|---|---|---|---|
| `q1_pv2` | `SET GI TO 1. PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1 SEARCH G WHEN INPUT-N(GI) = 7 ADD 1 TO L END-SEARCH END-PERFORM. R = L*10+GI` | [5,7] | 12 | 11 | 1 |
| `q4_times_search_once` | same with `PERFORM 1 TIMES` | [5,7] | 12 | 11 | 1 |
| `q1_pv` | loop body `SET GI TO K` then SEARCH, `ADD GI TO L` in WHEN | [7,7]/[7,5]/[5,7] | 32/13/42 | 32/13/42 | Free variable GI |

`q1_pv` is right only because the inner `SET GI TO K` makes GI a loop accumulator. The same loss already
exists on MAIN for `SEARCH ... VARYING J` without INDEXED BY (`q4_times_vary_noidx`: J stays 1 on MAIN
and HEAD, bytes identical), so this is inherited, not introduced. It still contradicts the decided
"GI holds that position" for a common COBOL shape. Resolution is the user's: thread stepped INDEXED BY
indices through inline-loop accumulators (restricted to INDEXED BY names, so the no-INDEXED path stays
byte-identical), or document the limitation in USAGE.md with the `q1_pv2` example. I list it as blocking
because the user has not been told.

# Nonblocking notes

N1. Pre-existing shared-path defects exposed by the loop probes (MAIN identical, out of lane scope,
backlog): a SEARCH inside `PERFORM n TIMES` in a paragraph taken by the shared path returns
`(con unit ())` instead of the integer at budget 0 (`q4_times_noidx_shared`, `q4_times_vary_shared`:
HEAD and MAIN both `21` at default and `(con unit ())` at b0); a SEARCH whose WHEN writes L inside
`PERFORM UNTIL` in a twice-performed paragraph gives L=1 pasted and L=2 at b0 (`q4_until_noidx`: 11 vs
21 on both compilers). Serious, but not this lane's.

N2. Mixed-case index spellings. Data names are case-sensitive in the CPS on MAIN as well (`q4_wscase_a`:
`COMPUTE l = 4` with `01 L` leaves L at 0 on both compilers), so the case-sensitive intersection in
`transform_perform.ml:5430-5436` is consistent with the binders, not a new bug, and the function path
already rejects "mixed-case spellings of one variable in parameters" (then pastes: `q4_case57` has no
`__cabol_perf_fn_` at b0). Two consequences of the new top-level init worth a line in USAGE.md or a
located refusal: `SET gi TO 2` with `INDEXED BY GI` and `WHEN INPUT-N(GI)` (`q4_case2`, [7,5]) now
compiles and gives 11 where MAIN refused (`Free variable GI`) and COBOL gives 3; `SET gi`/`WHEN (gi)`
(`q4_case57`) gives 1 on both compilers (COBOL 22) because the position TLets bind the declared
spelling. Suggest refusing an index spelling that differs from the declaration, or canonicalising
SET/read spellings to it.

N3. Top-level init changes acceptance: reading a never-SET index now yields 1 where MAIN refused
(`q5_idx_read_noset`: HEAD 51, MAIN `Free variable GI`). COBOL leaves an un-SET index undefined;
USAGE.md documents the 1. Fine, but it is a new accepted program class, not only a SEARCH fix.

N4. USAGE.md accuracy: the sentence "VARYING another index or item steps it in parallel with the first
INDEXED BY index" does not describe HEAD (B2); the SEARCH ALL paragraph does not say the scan starts at
the entry value (B1). Both need rewording with whichever resolution the user picks. The rest of the
section matches the probed behaviour (start at entry, skip below, occurs+1 after an exhausted scan,
entry untouched when above n, AT END else fall-through, implicit `<table>_IDX` alias).

N5. Grammar limits the Q1 list: `INDEXED BY` takes one name (`src/parser/parser.mly:1500`; `INDEXED BY GI
GI2` is a syntax error at 19:51 on both compilers), `SET` has only `SET id TO operand` (`parser.mly:3247`;
`SET GI UP BY 1` is a syntax error at 24:21), and `NEXT SENTENCE` is not a statement (syntax error at
26:24). `COMPUTE GI = GI + 1` is the available increment and works (`q1_compute_up`, [7,5] with AT END:
HEAD 93 = COBOL; MAIN 92). Not findings, but USAGE.md could say "use COMPUTE to step an index".

N6. The implicit `<table>_IDX` alias stepping alongside on INDEXED BY tables is beyond the decision
(harmless, documented in USAGE.md, costs nothing when unreferenced).

N7. `reg_search_indexed.ml` covers the straight-line cells only. Missing discriminating cells: VARYING
(any form), start above n, two tables, index read in a later paragraph at b0, nested SEARCH at b0, SEARCH
ALL with entry 2. The test calls `pluc` from PATH (as reg_CBL58 does); under `direnv exec` that is the
nix-store pluc (`command -v pluc` resolved to the exact /nix/store path), and the test fails closed
without one. The dune stanza does not pin the evaluator path.

N8. Code: `lane37_pic_is_alpha` accepts any picture containing X/A (also mixed pictures); harmless here
because the gate also requires `declared_type = Some DtByteString` and a non-group, non-OCCURS leaf.

# What I verified (values)

## Q1 serial SEARCH with INDEXED BY (all HEAD values equal the COBOL reading; d/b0/o1 agree unless shown)

| probe | program fragment | datum | HEAD | MAIN | COBOL |
|---|---|---|---|---|---|
| q1_start | `SET GI TO 2.` WHEN =7, R=L*10+GI | [7,7] | 12 | 12 | 12 |
| q1_start | same | [7,5] | 3 (pos 1 skipped, exhausted: L=0, GI=3) | 2 | 3 |
| q1_gt | `SET GI TO 3.` AT END L=9 | [7,7] | 93 (AT END, GI untouched) | fault headList | 93 |
| q1_gt_noatend | `SET GI TO 3.` no AT END, then `COMPUTE L = 5` | [7,7] | 53 | fault headList | 53 |
| q1_hit | `SET GI TO 1.` | [5,7] / [7,5] | 12 / 11 | 1 / 11 | 12 / 11 |
| q1_atend | `SET GI TO 1.` AT END L=9 | [5,5] | 93 (GI = n+1 = 3) | 91 | 93 (index incremented past n, then AT END) |
| q1_multi | WHEN >4 L=1; WHEN =7 L=2; WHEN =5 L=3 | [5,7] / [3,7] | 11 / 12 | 11 / 1 | 11 / 12 |
| q1_multi2 | WHEN =7 L=2; WHEN >4 L=1; WHEN =3 L=3 | [3,7] / [5,7] | 31 / 11 | 31 / 11 | 31 / 11 |
| q1_bodyset | WHEN =7: L=1, `SET GI TO 9` | [5,7] | 19 | 1 | 19 |
| q1_bodyread | WHEN =7: `COMPUTE L = GI` | [5,7] | 22 | 1 | 22 |
| q1_continue | WHEN =7: CONTINUE | [5,7] | 2 | 1 | 2 |
| q1_twotables | G and H each INDEXED BY; two SEARCHes; R=GI*10+HI | G=[5,7], H=[7,5] | 21 | 11 | 21 |
| q1_later | SEARCH, then `PERFORM REPORT-IT` twice reading GI (shared at b0: 7 fn sites) | [5,7] | 1212 | 101 | 1212 |
| q1_pv | PERFORM VARYING K: `SET GI TO K`, SEARCH, `ADD GI TO L` | [7,7]/[7,5]/[5,7] | 32/13/42 | Free variable GI | 32/13/42 |
| q1_pv2 | PERFORM VARYING without inner SET | [5,7] | 11 | 1 | 12 (B4) |
| q1_compute_up | `COMPUTE GI = GI + 1` before SEARCH, AT END | [7,5] | 93 | 92 | 93 |

GI after a hit is the position; after an exhausted scan n+1 (ISO 2002 14.8.33.3: the index is
incremented, the new value "corresponds to a table element outside the permissible range", then AT END);
with entry above n the index is untouched and AT END runs. The author's n+1 reading is the standard's.

## Q2 VARYING: see B2. Byte identity without INDEXED BY: `q2_noidx_vary` (SEARCH G VARYING J, no INDEXED
BY) and `q2_noidx_impl` (G_IDX, AT END) are byte-identical MAIN vs HEAD at default, b0 and -O1 (`cmp`),
values 12 and 92 on both. Suites on HEAD (OUNIT_RUNNER=sequential, CABOL_REVIEW_CLI = HEAD exe):
reg_C04_target_walkers 5 OK, reg_C05_typecheck_recursion 4 OK, reg_CBL41_loop_boundaries 177 OK,
reg_CBL41b_branch_continuations 52 OK, reg_CBL37_binder_scope 20 OK, reg_CBL58_perform_occurs_capture
10 OK, test_search 3 OK, reg_search_indexed 16 OK. No tracked .cbl/.cabol source declares INDEXED BY
(grep over examples/, test/, the corpus translation dir, non-Midnight); the only tracked SEARCH sources
are test/contracts/search_test.cabol and search_all_test.cabol (no INDEXED BY), byte-identical in the
sweep (Q5). reg_C04/C05 compile INDEXED BY VARYING programs in-process and pin diagnostics only.

## Q3 SEARCH ALL: see B1. `q3_sall` [5,7] HEAD 12 (MAIN 91); [5,5] with AT END HEAD 93 (MAIN 91).

## Q4 shared-PERFORM capture (budget 0 forces the shared path; `__cabol_perf_fn_` sites counted in the
b0 UPLC)

| probe | shape | datum | HEAD d/b0/o1 | MAIN |
|---|---|---|---|---|
| q4_nested | MAIN `SET GI TO 1`, PERFORM A twice; A performs B twice; B SEARCHes from the current GI, `ADD 1 TO L` | [5,7] / [7,5] | 42/42/42 / 41 (6 fn sites) | 1 / 41 |
| q4_callee_sets | callee `SET GI TO 1` + SEARCH, `ADD GI TO L`, performed twice | [5,7] | 42 | 1; b0 Free variable GI |
| q4_noset_shared | callee never SETs GI, WHEN on `G_IDX`, performed twice; caller reads GI | [5,7] | 22 | Free variable GI |
| q4_nested_search | nested SEARCH with inner `SET HI TO 1` | G=[5,7],H=[7,5] | 222 | Free variable |
| q4_nested_search2 | nested SEARCH, no inner SET | same | 222 / 221 (B3) | 11; b0 Free variable |
| q4_if_search | SEARCH under IF in a twice-performed paragraph | [5,7] | 22 | 1; b0 Free variable |
| q4_case / q4_case2 / q4_case3 | mixed-case spellings | see N2 | | |

Over-budget behaviour is the same mechanism as b0 (function selection); I did not find a budget value
between 0 and default that selects differently for these 2-call programs, so b0 stands for the shared
path.

## Q5 top-level init and byte sweep

Probes: `q5_idx_nosearch` (`SET GI TO 2. COMPUTE R = INPUT-N(GI)*10 + GI`) value 72 on both, bytes
identical at default/b0/-O1; `q5_idx_unused` (INDEXED BY declared, never referenced) 57 on both, bytes
identical; `q5_idx_read_noset` HEAD 51 vs MAIN refusal (N3). The dead `TLet GI = 1` is removed by the
optimizer whenever the program SETs or never reads the index, so programs that do not SEARCH are
byte-identical.

Tracked-source sweep (sweep.sh: every tracked `examples/**`, `test/**`, corpus-translation `*.cbl|*.cabol`,
non-Midnight, 670 files, compiled with both exes at default and b0, `-I copybooks -I <dir>`, outputs
compared with `cmp`): no differing file. Default: 667 IDENTICAL, 3 fail identically on both compilers
(same log text after stripping direnv lines: test/fixtures/parse_tools_invalid.cabol CABOL-SYNTAX-ERROR,
test/lsp/fixtures/cbl62_unindexed_table.cabol and inspect_all_occurs_leaf.cabol CBL-62, all expected
negative fixtures). Budget 0: 648 IDENTICAL, 22 rows of which 21 fail identically (the 3 above plus 18
corpus/complex programs refused on both compilers with the pre-existing budget-0 "cannot lower PERFORM of
<para>: it may halt and the caller continues" message, e.g. curve_stableswap, CU-044, CU-130, CU-175);
sweep.log holds the per-file rows and sweep-out/ the logs. So the top-level INDEXED BY init changes no
tracked program's bytes; the only programs whose output changes are ones that SEARCH an INDEXED BY table
or read a never-SET index, none of which is tracked.

## Q6 item B (LENGTH OF a PIC X(32) USAGE BYTE-STRING LINKAGE leaf under a non-OCCURS group)

| probe | datum leaf | HEAD default / b0 | MAIN default / b0 |
|---|---|---|---|
| q6_bs_pasted | `B #616263` / `B #6162636465` / `B #` | 3 / 5 / 0 | `[BE-CPS-WF] Free variable TX-ID` (both budgets, all three) |
| q6_bs_shared (PERFORM M twice, R=R*100+L) | same | 30303 / 50505 / 0 | default Free variable; b0 `Type mismatch: Expected list constant` |
| q6_bs_pasted / shared | `I 5` (wrong kind) | reject `unBData((I 5)) failed: expected B` on both budgets | pasted: compile failure; shared b0: same unBData reject |
| q6_bs_pasted / shared | `List [I 1, I 2]` | reject `unBData(... got major type 4 (array)` | as above |
| q6_x_pasted / q6_x_shared (plain PIC X(32), control) | `B #616263` | 3 / 303 | 3 / 303; UPLC byte-identical MAIN vs HEAD at default and b0 |
| q6_x_* | `I 5` | same unBData reject on both compilers | |
| q6_data_pasted / shared (USAGE DATA, control) | `B #616263` | Free variable / b0 `Expected list constant` | identical failures; b0 shared UPLC byte-identical (18259 bytes, cmp) |

So the BYTE-STRING leaf now measures run-time bytes on both paths, rejects a wrong-kind datum exactly as
the plain-X path does, and plain-X and USAGE DATA are unchanged. Note MAIN's pasted BYTE-STRING path was
also broken (compile failure), so the "pasted value" the author verified first was the plain-X one (3),
which HEAD now matches for BYTE-STRING.

Item C: `lenhg.cbl` on HEAD: `[CBL-81] H is a group element of the table G (OCCURS 2 TIMES); use a
subscripted PIC leaf, e.g. INPUT-N(1)`; MAIN suggested `H(1)`. reg_CBL58 header rewritten (read).

## Q7 tests

Value-level: yes, every cell compiles in a forked child and evaluates with pluc, asserting the printed
constant. Discriminating: the MAIN column above shows found-at-2 (MAIN 0 vs 1), gi-after-found (1 vs 2),
gi-after-at-end (1 vs 3), search-all (0 vs 1), shared at b0 (MAIN: Free variable), len-bytes (MAIN:
compile failure) all fail on MAIN. Gaps: N7. Evaluator: `pluc` on PATH (N7). USAGE.md: N4, N5.

## Q8 code

Single lowering path kept (SearchAll still goes through `transform_search_unrolled`; the no-INDEXED
path mints nothing new and is byte-identical). Mirror sites updated consistently with
`search_stepped_indices`: CBL-62 multiply-bound (`transform_expr.ml:588-599`), CBL-77 checker
(`:3768-3795`), lane37 scopes/writes (`:5996`, `:6174-6326`), lane34 binds (`:6347-6358`); `.mli`
exports the two new functions with comments. Comments are thorough; the one inaccurate comment is the
walker's "nested ... SEARCH arms included" (B3). Item B's predicate is narrow and gated
(`lane37_linkage_is_byte_string_leaf`, `transform_expr.ml:6660`). Lane-64 contact: no hunk in
`field_resolver.ml` or the `OpArrayAccess` arms (checked the diff).

# Commands

- probes: `T/searchidx/review-r1/run.sh LABEL probes/X.cbl 'DATUM' [default b0 o1]` (both exes, exact pluc path)
- suites: `CABOL_REVIEW_CLI=<HEAD exe> OUNIT_RUNNER=sequential direnv exec <wt> ./_build/default/test/<suite>.exe`
  after `DUNE_CACHE=disabled timeout 1500 direnv exec <wt> dune build -j 1 test/<suite>.exe ...`
- sweep: `direnv exec <wt> bash T/searchidx/review-r1/sweep.sh > sweep.log`

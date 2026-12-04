Reviewer: Claude Fable (subagent), lane 68 review r1, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-perfloops, branch
family/perform-loops-20261110, HEAD 23054e89e (controller merge of staging
25b018ee2 into lane commits 779e9a678 + 716094dd4, based on 5827c6d0b).
Reviewed diff: `git diff 5827c6d0b 716094dd4` plus the merge result.
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Compilers: MAIN = author's main-wt at 218d230e1 (clean), BASE = author's
base-wt at 5827c6d0b (src clean), HEAD = lane worktree at 23054e89e
(rebuilt in this review: dune reported nothing to do, exe matches the tree),
STAGING = this review's detached worktree at 25b018ee2 under
T/perfloops/review-r1/staging-wt.
Scratch: T/perfloops/review-r1/ (run.sh, probes/, out/, q1.txt, q2.txt,
q2b.txt, q3.txt, q3i.txt, sweep.sh, sweep-result.txt). Datum [5,7] unless
noted; TX envelope as in the author's run.sh.

# Verdict: REVISE

The two matrix defects the lane names are real and fixed for the shapes in
the matrix (Q1 confirmed), the default-budget sweep is byte-identical, the
tests are value-level and 15/16 fail on BASE, and the merge resolution is
right. But both fixes stop one statement short of the claim, and in both
cases HEAD still produces a wrong value at the DEFAULT budget on a one-line
variant of the lane's own regression programs:

- B1: R2 ("rebound_drivers keeps body-write accumulators") holds only when
  the last body write is ADD/SUBTRACT/MOVE. A COMPUTE as the last body
  write is still stripped as a "driver" and the second pasted copy still
  restarts from stale bindings (pasted path, default budget and -O1).
- B2: R1 ("every loop form returns through kc") fails when the statements
  after the loop end in a PERFORM of another paragraph: the shared body
  still returns unit, and the over-budget twin does so at the default
  budget.

Both are pre-existing on MAIN (not regressions), but the lane's correctness
claims and code comments assert they are covered, and both leave HEAD's
pasted and shared paths disagreeing with each other.

# BLOCKING

## B1. rebound_drivers still misclassifies a COMPUTE-written accumulator (R2 incomplete)

Minimal probe (T/perfloops/review-r1/probes/q2r_compute_plus1.cbl): the
lane's own `until-add` cell with `ADD 1 TO L` replaced by
`COMPUTE L = L + 1`:

    MAIN-LOGIC. PERFORM M. PERFORM M. COMPUTE R = L * 100 + S. GOBACK RETURNING R.
    M. MOVE 0 TO K.
       PERFORM UNTIL K > 2  ADD 1 TO K  COMPUTE L = L + 1  END-PERFORM.
       COMPUTE S = L * 10 + K.

COBOL: M1 K=3,L=3,S=33; M2 K=3,L=6,S=63; R = 663.

| probe (last body write)          | COBOL | MAIN def | HEAD def | HEAD b0 | HEAD -O1 |
|----------------------------------|------:|---------:|---------:|--------:|---------:|
| q2r  COMPUTE L = L + 1           |   663 |      333 |  **333** |     663 |          |
| q2a  COMPUTE L = L * 2 + 1       |  6933 |      773 |  **773** |    6933 |  **773** |
| q2c  COMPUTE L = (L + 10) / 2    |   993 |      883 |  **883** |     993 |          |
| q2v  COMPUTE L = L + K           |  1323 |      663 |  **663** |    1323 |          |
| q2a_big (1500 pads, shares @def) |  6933 |     unit |     6933 |    6933 |          |
| p02  ADD 1 TO L (lane cell)      |   663 |      333 |      663 |     663 |          |
| q2t  SUBTRACT 1 FROM L           |  -657 |     -327 |     -657 |    -657 |          |
| q2u  ADD K TO L                  |  1323 |      663 |     1323 |    1323 |          |
| q2b  MOVE L TO S (last)          |   606 |      606 |      606 |     606 |          |
| q2w  COMPUTE first, ADD K last   |  6933 |     6933 |     6933 |    6933 |          |

The wrong values are exactly the stale-restart values (second copy runs
zero iterations). Only the LAST write before the recursive call matters
(q2w passes), and only COMPUTE triggers it, which tracks the new criterion:
src/cps/transform_perform.ml:761-764 counts `TLet (p, TLetCont _, self-app)`
as machinery; the COMPUTE lowering binds its result through a continuation
too, so a COMPUTE-written accumulator is stripped from the gate's name set
(loop_push_needed, :919) and the second copy is sequenced outside the first
copy's scope. The comment at :740-746 ("a body write rebound by [TLet]
around the same call rebinds an already-computed variable ... so only the
continuation-computed shape counts") is therefore false as stated.

HEAD at default disagrees with HEAD at b0 and with the over-budget twin
(773 vs 6933), so the lane's "shared path equals pasted path and COBOL"
goal is not met for this shape. A shape test on the term cannot separate
"machinery increment" from "accumulator write"; the loop lowering knows its
own counter name (kernel_params position 1 for VARYING/TIMES; UNTIL has
none) and should classify by construction, or the gate should be given the
counter explicitly.

Values: T/perfloops/review-r1/q2.txt, q2b.txt.

## B2. Loop followed by PERFORM N in a shared paragraph still drops kc (R1 incomplete)

Minimal probe (probes/q3i_loop_then_para.cbl): the lane's `until-add` cell
with the tail COMPUTE moved into a performed paragraph:

    MAIN-LOGIC. PERFORM M. PERFORM M. COMPUTE R = L * 100 + S. GOBACK RETURNING R.
    M. MOVE 0 TO K.
       PERFORM UNTIL K > 2  ADD 1 TO K  ADD 1 TO L  END-PERFORM.
       PERFORM N.
    N. COMPUTE S = L * 10 + K.

COBOL: 663.

| probe                                   | COBOL | MAIN def / b0 | HEAD def / b0 |
|-----------------------------------------|------:|--------------:|--------------:|
| q3i  UNTIL loop; PERFORM N              |   663 |  333 / unit   | 663 / **unit** |
| q3i  -O1                                |   663 |  333          | 663           |
| q3i_big (1500 pads, shares at default)  |   663 | unit / unit   | **unit** / **unit** |
| q3i2 N also performed from MAIN (shared)|   663 |  333 / unit   | 663 / **unit** |
| q3i4 3 TIMES loop; PERFORM N            |   606 |  606 / unit   | 606 / **unit** |
| q3i4_big                                |   606 | unit / unit   | **unit** / **unit** |
| q3i5 VARYING loop; PERFORM N            |   664 |  664 / unit   | 664 / **unit** |
| q3i3 UNTIL loop; PERFORM N; ADD 1 TO S  |   664 |  334 / unit   | 664 / 664     |

So R1 is fixed when something follows the paragraph call (q3i3) and when
the paragraph call is inside the loop (lane cell loop-calls-para, 504), but
not when the rest after the loop ENDS in a paragraph call, for UNTIL, TIMES
and VARYING alike. The over-budget twins return unit at the default budget
on HEAD: the script's return type is lost in a shipped configuration.

Cause: src/cps/transform_perform.ml:2040-2045 `thread_tail_kapp` threads k
only `if has_terminal_unit rest_term`; its comment (:2033-2036) says a
trailing paragraph call "resolved with [k] as its hole ... keeps today's
shape". Today's shape is the defect: the pasted N (or the marker) is in
argument position of the fix spine, the chunk-level splice never sees it,
and k is dropped, exactly as for a terminal unit. The author's matrix has
no row for this shape.

Values: T/perfloops/review-r1/q3.txt, q3i.txt.

# Nonblocking notes

N1. test/reg_CBL58_perform_occurs_capture.ml `require_pluc` resolves pluc
from PATH (`command -v pluc`), and the lane 68 doc comment repeats "the real
[pluc] on PATH". The common rules name the exact store path for tests and
evidence; the helper predates this lane (lane 62), so a follow-up, not a
blocker. Under direnv the PATH pluc is the store one.

N2. The b0 sweep diffs (CU-039, CU-103, CU-160) are explained only by shape
("exactly the fix"), not by a value run, because no ScriptContext mocks
exist for those files. The matrix proves the same shape at value level, so
this is acceptable, but if B2 is fixed the same three files need re-diffing
(a trailing PERFORM after a loop in a shared body may now change too).

N3. The fix threads `k` after `rest_term` only when `rest_stmts <> []`; the
single-statement tail for TIMES/TEST AFTER goes through
transform_perform_stmt_with_rest with `rest_stmts:[]`, where the loop
lowering uses `cps_rest` directly as rest_term (transform_perform.ml:4103).
Two mechanisms for one concept; a comment at the transform.ml:7121 site
saying which case each handles would help the next lane.

N4. Author report claims "EXIT PERFORM (p12) is unaffected: its loop is
not in tail position". Checked: tail-position EXIT PERFORM (q3b, q3c, q3k)
already returned correctly on MAIN b0 and still does on HEAD; EXIT PERFORM
CYCLE in tail position (q3d) was unit on MAIN b0 and is fixed (506).

N5. The new tests assert the b0 shared leg takes the function path by
marker count and the ambient leg takes the pasted path; good. They do not
cover B1/B2 shapes (COMPUTE-last; loop then PERFORM N); add those when
fixing.

# What I verified

Q1 COBOL truth (hand traces, then real pluc; T/perfloops/review-r1/q1.txt):
- p02 UNTIL K>2 [K+1, L+1], S=L*10+K, twice: M1 S=33, M2 L=6 S=63 -> 663.
  MAIN/BASE default 333 (M2 zero iterations: 300+33), b0 unit; HEAD 663/663.
- p08 UNTIL K=1 [K+1; SEARCH G WHEN INPUT-N(G_IDX)=7 ADD 1 TO L]: serial
  SEARCH starts at the current index (ISO 1989 14.8.35; lane 65 decision),
  M1 finds 7 at 2 (L=1, S=11), M2 resumes at 2 and finds it (L=2, S=21)
  -> 221. MAIN/BASE 111/unit; HEAD 221/221.
- p17 ADD 10: M1 L=30 S=303, M2 L=60 S=603 -> 6603. MAIN 3303; HEAD 6603.
- p18 MOVE 5 TO K, UNTIL K>8: 4 iterations each, M1 L=4 S=49, M2 L=8 S=89
  -> 889. MAIN 449; HEAD 889.
All four expected values are right; no blocking finding on Q1.

Q2 collateral (q2.txt, q2b.txt; MAIN vs HEAD, default and b0; COBOL by
hand): HEAD matches COBOL on both paths for: UNTIL condition variable also
written in the body (p02), VARYING counter written in the body (q2d, 667),
UNTIL on the accumulator itself (q2e, 336), EXIT PERFORM in UNTIL (q2f,
443), EXIT PERFORM CYCLE in UNTIL (q2g, 664; MAIN default 334), nested
UNTIL writing the outer accumulator (q2h, 882), paragraph performed once
(333), twice (663), three times (q2i, 993; MAIN 333), PERFORM THRU (q2k,
663; MAIN default 333), group leaf writes GA/GB (q2m, 675), REDEFINES alias
written then read through the alias (q2n, 663; MAIN 333), TIMES body writing
K (q2o, 666), UNTIL whose only body write is the condition variable (q2p,
663), IF-arm write as last body statement (q2q, 1543; MAIN 773),
SUBTRACT-last (q2t), ADD K TO L-last (q2u), MOVE-last (q2b). GO TO is not
in the grammar. Failing shapes: B1 above. Criterion soundness: unsound in
the accumulator->driver direction (COMPUTE); I found no case of machinery
classified as accumulator (VARYING/TIMES counters all correct, CBL41/37
suites below).

Q3 R1 (q3.txt, q3i.txt): tail-only VARYING (604), tail UNTIL with EXIT
PERFORM (403), tail TIMES with EXIT PERFORM (7), tail TIMES with EXIT
PERFORM CYCLE (506; MAIN b0 unit), tail WITH TEST AFTER VARYING (603: body,
test, then augment per ISO; MAIN b0 unit), shared paragraph performed from
inside a TIMES loop plus once more (q3f, 993), loop then GOBACK RETURNING
(3), loop then conditional GOBACK then fall-through (6), nested shared N
with its own tail loop (q3j, 10), tail TIMES with EXIT PERFORM then counter
write (q3k, 402). Over-budget twins at the default budget: q3a 604, q3b
403, q3c 7, q3e 603 (MAIN unit), p03 664, p04 2206, p10 1212, p13 5506
(MAIN unit on all four). Failing shape: B2 above (loop then PERFORM N).

Q4 sweep (my own, T/perfloops/review-r1/sweep.sh via heavy.sh, RC=0):
merge HEAD 23054e89e vs STAGING 25b018ee2 over the lane-65 list, 670 files x
{default, b0} = 1340 rows. Default: 665 IDENTICAL, 5 BOTHFAIL-SAME (same rc
and message both sides), 0 DIFF, 0 RCDIFF: the merge result is
byte-identical to staging at the shipped budget on every compiling file. b0:
643 IDENTICAL, 24 BOTHFAIL-SAME, 3 DIFF: CU-039 (112910 -> 113499 B), CU-103
(61385 -> 61488 B), CU-160 (36827 -> 37709 B), the same three files the
author found vs BASE. Pretty-diff (pluc --echo --indent; *-b0.pretty in the
review dir): CU-103 is exactly `(con unit ())` ->
`[__cabol_perf_ret_86_27207 WS_POLICY_HITS_27210]`; CU-160 is two such
sites (`__cabol_perf_ret_56_14664` with WS_CRED_HASH/TAG/W_FOUND/W_STEP/
W_TARGET); CU-039 one site (`__cabol_perf_ret_444_74267 WS_FOUND_74282 ...`)
plus re-indentation of the surrounding unConstrData/headList term. All
three are the kc-threading shape; no other delta.

Q5 tests: the 16 lane68 cells are value-level (real pluc on stdout/stderr,
forced b0 + ambient + over-budget twins, not-found and short-datum twins
for SEARCH rows). Discriminating: I rebuilt the lane's test file against
BASE 5827c6d0b in the author's base-wt and ran it: 15 of the 16 lane68
cells fail on BASE ("not equal"), exit-perform passes as expected (707 on
all sides); lane 62 cells pass. Merge resolution of
test/reg_CBL58_perform_occurs_capture.ml: `git diff 716094dd4 23054e89e`
adds only lane 64's `test_combo_nested_flat` and its registration;
`git diff 25b018ee2 23054e89e` adds only lane 68's block and registration;
both are registered in the suite list. Kept-both is correct. On the merge
HEAD: reg_CBL58 27/27 OK (58.6 s). Other focused suites on the merge HEAD
(direct exes, -j 1 build, OUNIT_RUNNER=sequential, direnv): reg_D9_perform_calls
27/27 OK (293.6 s, run from test/), reg_search_indexed 34/34 OK,
reg_CBL37_binder_scope 20/20 OK, reg_CBL41_loop_boundaries 177/177 OK (73.2 s),
reg_CBL41b_branch_continuations 52/52 OK (the last three need
CABOL_REVIEW_CLI=<HEAD exe>; they fail closed without it), test_located_cps
45/45 OK, test_cps_producer_seams 18/18 OK when run from test/backend (from
the repo root it errors 11/18 on fixture paths; pre-existing cwd dependence,
not this lane). dune build @install on HEAD: clean. Not run: full dune test,
golden/sourcemap/register make targets (author ran them; no codegen change
at default per the sweep).

Q6 code quality: single lowering path kept (thread_tail_kapp is one helper
called from the four loop lowerings; the transform.ml:7121 case routes
TIMES/TEST AFTER tails through the existing transform_perform_stmt_with_rest
rather than a new path). No .mli change needed: thread_tail_kapp and
rebound_drivers are internal; transform_perform_stmt_with_rest already
exported ?cps_rest. Comments are extensive but two are wrong on the facts
(B1 at :740-746, B2 at :2033-2036) and must be corrected with the fixes.

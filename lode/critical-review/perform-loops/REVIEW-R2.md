Reviewer: Claude Fable (subagent), lane 68 review r2, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-perfloops, branch
family/perform-loops-20261110, HEAD 219c46780. Reviewed diff:
`git diff e8306965a 219c46780` (5bc50acce B1, dd92d99a4 B2, 8bf270253
cells, 219c46780 follow-up). Evaluator:
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Compilers: HEAD = lane worktree rebuilt at 219c46780 in this review (dune
build @install, -j 1, clean); BASE = author's T/perfloops/r2/base-wt at
staging 25b018ee2 (verified by rev-parse); MAIN = author's r1 main-wt at
218d230e1. Scratch: T/perfloops/review-r2/ (run.sh/run2.sh, probes/, out/,
r1-probes.txt, lane70.txt, r2-probes.txt, sweep.sh, sweep-result.txt,
sweep-out/). Datum [5,7] unless noted; R = L*100+S unless noted.

# Verdict: ACCEPT

Both r1 blockers are fixed by construction rather than by shape, every
probe I could build against the new mechanisms equals the hand-traced COBOL
value on the pasted, forced-shared and over-budget paths, the default-budget
sweep is byte-identical to staging on all 665 compiling files, the three b0
deltas are byte-identical to r1's, and the new cells are value-level and
fail on BASE. No BLOCKING findings.

# BLOCKING

None.

# Nonblocking notes

N1. Pasted-path value changes at the default budget beyond the two blockers,
all from wrong to COBOL-correct, none in the tracked corpus (sweep
default-identical): a once-performed paragraph whose tail is an UNTIL loop
followed by `GOBACK RETURNING L` in the caller (t13b: BASE 0, HEAD 3; lane
70's LUU1/LUU1_const/LUU1_flat: BASE 0, HEAD 12/14/12), a loop followed by a
nested tail loop writing S (t8: BASE 0, HEAD 604), and two UNTIL loops in one
paragraph with COMPUTE-last bodies (o7: BASE 2532, HEAD 5062). These follow
from B1: UNTIL spines now strip nothing, so the dataflow gate pushes the
caller rest for them. Worth one line in the lane's report so the behaviour
change is on record.

N2. `completes_through` (transform_perform.ml, new) decides "already
returns through k" by a free-variable occurrence of the return
continuation's head anywhere in the rest. Its soundness rests on the comment's
premise that branch arms lower without a tail continuation and markers are
bare variables; probes with a nested loop in only one IF arm (t15 untaken
arm, t16 taken arm, t19 loop arm vs call arm) and with EXIT PERFORM / a
one-path GOBACK inside a nested tail loop (t17, t18) show neither a lost nor
a double return. If a later lane ever hands IF/EVALUATE arms the chunk tail,
this test becomes wrong silently; a one-line guard comment at the IF
lowering would protect it.

N3. `restore_var_counter` (transform_utils.ml:189) rewinds the fresh-name
counter without clearing `loop_machinery_names`. Today it is only called
from src/cabol.ml:316-319 around the optimizer/codegen variants, after the
CPS transform, so no PERFORM lowering can re-issue a registered `self_N`
name; the table is populated and read only inside one transform run, which
starts with `reset_var_counter` (transform.ml:10768, compile.ml:32). Safe,
but the .ml comment's "the counter resets only alongside this table" is not
literally true; say "rewinds only after the transform" there.

N4. Lane 70's two BASE observations both reproduce on BASE and are both this
lane's class, and both are fixed on HEAD (see Q4 below). Not blocking.

N5. (carried from r1) `require_pluc` resolves pluc from PATH.

# What I verified

## (1) r1 probes (T/perfloops/review-r2/r1-probes.txt)

B1 — last body write a COMPUTE, paragraph performed twice:

| probe                         | COBOL | BASE/MAIN def | HEAD def | HEAD -O1 | HEAD b0 |
|-------------------------------|------:|--------------:|---------:|---------:|--------:|
| q2r  COMPUTE L = L + 1        |   663 |           333 |      663 |      663 |     663 |
| q2a  COMPUTE L = L * 2 + 1    |  6933 |           773 |     6933 |     6933 |    6933 |
| q2c  COMPUTE L = (L + 10) / 2 |   993 |           883 |      993 |      993 |     993 |
| q2v  COMPUTE L = L + K        |  1323 |           663 |     1323 |     1323 |    1323 |
| q2a_big (shares at default)   |  6933 |          unit |     6933 |          |         |

B2 — loop followed by `PERFORM N` at the paragraph tail:

| probe                       | COBOL | BASE def / b0 | HEAD def / b0 |
|-----------------------------|------:|--------------:|--------------:|
| q3i  UNTIL; PERFORM N       |   663 |  333 / unit   |   663 / 663   |
| q3i2 N also shared          |   663 |  333 / unit   |   663 / 663   |
| q3i4 TIMES; PERFORM N       |   606 |  606 / unit   |   606 / 606   |
| q3i5 VARYING; PERFORM N     |   664 |  664 / unit   |   664 / 664   |
| q3i3 PERFORM N; ADD 1 TO S  |   664 |  334 / unit   |   664 / 664   |
| q3i_big (default)           |   663 |  unit         |   663         |
| q3i4_big (default)          |   606 |  unit         |   606         |

## (2) Origin table (r2-probes.txt, o1-o7; BASE vs HEAD, default and b0)

Code: `Utils.mark_loop_machinery self_v [...]` in the four lowerings
(VARYING :3342 registers the user counter, TIMES :4082 the fresh `times_N`,
UNTIL :3586 and MAP :3996 register nothing); `rebound_drivers` :761-770
strips exactly the registered names and keeps the old TLetCont rule only for
spines with no entry (non-PERFORM fix builders in transform_expr.ml /
transform_v3_helpers.ml, whose `self` names are fresh and never registered).
Keyed by the fresh self binder; cleared in `reset_var_counter`
(transform_utils.ml:170), which every transform run calls first
(transform.ml:10768; compile.ml:32; the in-process test compiles go through
it). Nested loops each get their own self, and the walk matches only
`TVar s when s = self`, so an inner spine's registration cannot leak into the
outer classification. A stale entry needs a re-issued `self_N` inside a
transform run, which the monotone counter rules out (N3 for the rewind).

| probe                                              | COBOL | BASE def/b0  | HEAD def/b0 |
|----------------------------------------------------|------:|-------------:|------------:|
| o1 VARYING K in VARYING J, L+1                     |  1323 | 1323 / unit  | 1323 / 1323 |
| o2 TIMES in TIMES, COMPUTE-last                    |  1212 | 1212 / unit  | 1212 / 1212 |
| o3 TIMES loop performs N; N has UNTIL+COMPUTE      |  1323 | 1323 / unit  | 1323 / 1323 |
| o3_big (default)                                   |  1323 | unit         | 1323        |
| o4 UNTIL, COMPUTE K and COMPUTE L                  |   663 |  333 / unit  |  663 /  663 |
| o5 performed 3 times, COMPUTE-last                 |   993 |  333 / unit  |  993 /  993 |
| o6 VARYING, body COMPUTEs the counter              |   667 |  667 / unit  |  667 /  667 |
| o7 two UNTIL loops, COMPUTE-last each              |  5062 | 2532 / unit  | 5062 / 5062 |
| q2d (r1) VARYING, body ADDs the counter            |   667 |  667 / unit  |  667 /  667 |

The VARYING/TIMES counter is still stripped (lane 41 r8 semantics kept:
reg_CBL41 177/177, reg_CBL41b 52/52, reg_CBL37 20/20 on HEAD), and no body
write is stripped any more, whatever its lowering. Recursion of paragraphs
is not a CABOL construct; nesting depth 2 (loop in paragraph in loop, o3)
and 3 lowerings in one paragraph (o7) behave.

## (3) B2 threading (r2-probes.txt, t1-t19)

Code: `thread_tail_kapp` :2085-2097 now threads k after every rest unless
the rest already applies k (`completes_through`, free-variable test on the
head of `TApp (k, results)`) or halts on every path (`branch_halts` :568).

| probe (rest after the loop)                                   | COBOL | BASE def/b0 | HEAD def/b0 |
|---------------------------------------------------------------|------:|------------:|------------:|
| t1  IF K>2 PERFORM N ELSE PERFORM O                           |   663 | 333 / unit  | 663 / 663   |
| t1_big (default)                                              |   663 | unit        | 663         |
| t2  EVALUATE K WHEN 3 PERFORM N WHEN OTHER PERFORM O          |   663 | 333 / unit  | 663 / 663   |
| t3  IF L>4 GOBACK RETURNING L ELSE PERFORM N                  |     6 |   6 / 6     |   6 / 6     |
| t4  IF L>4 GOBACK RETURNING L (no else, nothing after)        |     6 |   6 / 6     |   6 / 6     |
| t5  PERFORM N; N ends in GOBACK on all paths                  |   103 | 103 / 103   | 103 / 103   |
| t6  PERFORM N; N has a one-path GOBACK then COMPUTE           |     6 |   6 / 6     |   6 / 6     |
| t7  loop with EXIT PERFORM; PERFORM N                         |   443 | 443 / 443   | 443 / 443   |
| t7_big (default)                                              |   443 | 443         | 443         |
| t8  nested UNTIL tail writing S                               |   604 |   0 / 604   | 604 / 604   |
| t9  nested TIMES; PERFORM N                                   |   804 | 804 / unit  | 804 / 804   |
| t10 SEARCH at the tail (WHEN writes S)                        |   663 | 663 / unit  | 663 / 663   |
| t10_big (default)                                             |   663 | unit        | 663         |
| t11 PERFORM N; PERFORM O                                      |   763 | 433 / unit  | 763 / 763   |
| t12 M performed from inside a TIMES loop plus once            |   993 | 993 / unit  | 993 / 993   |
| t13 VARYING tail-only, caller GOBACK RETURNING L              |     6 |   6 / 6     |   6 / 6     |
| t13b UNTIL tail-only once, caller GOBACK RETURNING L          |     3 |   0 / 0     |   3 / 3     |
| t14 PERFORM N; N is a tail TIMES loop                         |   604 | 604 / unit  | 604 / 604   |
| t14_big (default)                                             |   604 | unit        | 604         |
| t15 IF K=99 (nested loop, untaken) ELSE COMPUTE S             |   663 | 663 / unit  | 663 / 663   |
| t16 IF K=3 (nested loop, taken) ELSE COMPUTE S = 999          |   604 | 604 / unit  | 604 / 604   |
| t17 nested UNTIL tail with EXIT PERFORM                       |   602 | 602 / 602   | 602 / 602   |
| t18 nested UNTIL tail with one-path GOBACK                    |     6 |   6 / 6     |   6 / 6     |
| t19 IF K=99 (nested loop) ELSE PERFORM N                      |   663 | 663 / unit  | 663 / 663   |

No double return (every value is the single-resumption COBOL value; a second
resumption would re-read stale bindings and show as the BASE-style numbers),
no lost return (no unit anywhere on HEAD), and programs whose tail already
completed through k are unchanged (sweep below; t3-t7, t13, t17, t18
identical BASE/HEAD).

## (4) Lane 70's BASE observations (lane70.txt; their probes and datums)

- LUU1 / LUU (`PERFORM UNTIL K = 2 / ADD 1 TO K / ADD INPUT-N(K) TO L` as a
  paragraph tail; caller `GOBACK RETURNING L`): BASE LUU1 0 at def/-O1/b0
  (COBOL 12), LUU 0/0/24 (COBOL 24). HEAD: 12/12/12 and 24/24/24. Bisect:
  the datum read is irrelevant (LUU1_const `ADD 7 TO L`: BASE 0, HEAD 14;
  LUU1_flat with a flat OCCURS: BASE 0, HEAD 12; MAIN also 0 on the const
  and flat forms, faults on the nested-OCCURS form only because lane 64 is
  absent there). Class: the pasted-path dataflow gate losing a loop
  accumulator (this lane's B1 area); fixed by r2.
- LTU / LAU (`PERFORM 3 TIMES` / `PERFORM WITH TEST AFTER UNTIL` as a
  shared paragraph tail at b0): BASE unit at b0, 132 at def/-O1 (COBOL
  132). HEAD 132 at all three. LTU_const (no datum read) and LTU_viaR
  (return through R) behave the same. Class: the shared-body return drop
  (this lane's R1/B2 area); fixed by r2.
Neither needs a separate owner; both are covered by this lane's fixes and by
the new cells (times/testafter tail shapes, until-then-* shapes).

## Sweep (sweep.sh, sweep-result.txt; heavy.sh RC=0)

HEAD 219c46780 compiled fresh over the 670-file list at default and b0 and
compared byte-for-byte with the STAGING 25b018ee2 outputs saved by my r1
sweep: default 665 IDENTICAL, 5 BOTHFAIL-SAME, 0 DIFF/RCDIFF; b0 643
IDENTICAL, 24 BOTHFAIL-SAME, 3 DIFF (CU-039, CU-103, CU-160). The three
HEAD b0 outputs are byte-identical to my r1 HEAD b0 outputs (cmp), so r2
adds no new delta anywhere in the corpus; the r1 pretty-diffs (kc threading
only) still describe them.

## Tests (8bf270253; merge-free lane commits)

20 new cells in test/reg_CBL58_perform_occurs_capture.ml: until-compute
(663), -mul (6933), -div (993), -k (1323), varying-compute (664),
times-compute (606), until-move (333), until-ifarm-compute (1111003),
until-search-compute (221, not-found 1, short-datum fault), until-then-para
(663), -shared (663), times-then-para (670), varying-then-para (664),
testafter-then-para (2206), until-then-thru (763), until-then-nested (604),
until-then-ifpara (663), until-setcond (663), plus two MAP cells. I
re-traced 1111003 (IF K>1 L*10 ELSE L+1), 763, 604, 670, 333 by hand; all
agree. Each cell runs forced-b0 shared, ambient pasted and (where lbig) the
over-budget twin at O3 and O1 with the real pluc. BASE fails the B1/B2 rows
at default or b0 (my r1-probes.txt and lane70.txt reproduce the BASE values
for the same programs). reg_CBL58 on HEAD: 47/47 OK (82.2 s).

## Checks on HEAD 219c46780 (direct exes, -j 1, OUNIT_RUNNER=sequential)

dune build @install clean. reg_CBL58 47/47, reg_CBL41_loop_boundaries
177/177, reg_CBL41b_branch_continuations 52/52, reg_CBL37_binder_scope
20/20 (the last three with CABOL_REVIEW_CLI=<HEAD exe>), reg_D9_perform_calls
27/27 (153 s, from test/), reg_search_indexed 34/34, reg_ws_databind_flows
36/36, test_located_cps 45/45, test_cps_producer_seams 18/18 (from
test/backend). All OK. Not run: full dune test, golden/sourcemap/register make targets (author ran
them; the sweep shows no default-budget codegen change).

## Code quality

Single lowering path kept: the origin table is written at the one place
each loop form creates its spine and read at the one gate; B2 is one
predicate change in the one helper. .mli updated for the three new
Transform_utils values. The two r1 comments are corrected (:740-756,
:2076-2084) and now state the mechanism accurately; see N2/N3 for two
wording points.

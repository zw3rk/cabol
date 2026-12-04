Reviewer: Claude Fable (subagent), lane 75 review r2, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-testinfra2, branch
family/test-infra2-20261111. Reviewed `git diff 5f2668c72 2e114e7a2`
(ab3e930f9 item C, 314b85623 B1 helper, 2e114e7a2 N1 note + three
sensitized cells). Read-only on the lane; suites run from a detached
worktree at 2e114e7a2 (removed afterwards); evaluator
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.

# Verdict: REVISE (narrow)

r1 B1 is closed (cases A and B now exit 0, no regressions, real ranges
unchanged), item C does not weaken the timeout assertion, and the three
sensitized cells are operand-dependent with reg_CBL37 at 279/0. One
false "unaffected" remains in the helper's own domain (B2 below): the
source modules of two of the three gated suites are not in any path
rule. The fix is two path patterns and one test case; everything else
in the diff is accepted as is.

# BLOCKING

## B2 (Q1) The helper still reads an edit to a gated suite's own module
## as unaffected

The three suites the gate skips on exit 1 are test_midnight,
reg_M49_bounded_tool_invocations and test_generated_properties. Their
sources: test/test_midnight*.ml (covered by `test/test_midnight*`),
test/reg_M49_bounded_tool_invocations.ml (NOT covered: `test/test_midnight*`
does not match it), test/property/generated_model.ml and
generated_renderer.ml (covered since 314b85623), and
test/property/test_generated_properties.ml (NOT covered:
`test/property/generated_*.ml` does not match a name starting with
`test_`). Scratch repo (T/testinfra2/review-r2/helper-adv2):

| Edit | helper exit | correct |
|---|---|---|
| test/reg_M49_bounded_tool_invocations.ml | 1 (unaffected) | 0 |
| test/property/test_generated_properties.ml | 1 (unaffected) | 0 |

A batch editing one of these files would skip exactly the suite it
edits. Pre-existing (the lane-66 helper had the same gap) and not in my
r1 N5 list, so the author closed what was listed; it is nonetheless a
false "unaffected" of the kind the order marks BLOCKING, and it sits in
the helper's core purpose rather than at the periphery. Fix: add
`test/reg_M49*|test/property/test_generated_properties.ml` to the path
case (or the general form `test/property/*.ml`), plus a test case.

Root dune / dune-project (also exit 1 in the scratch repo, see
helper-adv2): NOT blocking. Both files act on the whole build (flags,
dune lang/menhir versions); an edit that broke Midnight would break the
gate's `dune build @install` step, which runs regardless of the skip, and
neither file changes what the three suites test. Record in the backlog
as a known exclusion; a one-line fail-closed rule (`dune|dune-project`
-> affected) is cheap if the controller prefers zero exclusions.

# Nonblocking notes

N1 USAGE.md:1696-1710 ("Midnight gate skip") is stale after 314b85623:
it still says "edits to other stanzas (e.g. the CABOL regression suites)
do not mark the batch Midnight-affected" and lists neither
scripts/test/skip_unless.sh nor test/property/generated_*.ml. The diff
touches no USAGE.md. Project rule: keep USAGE current when behaviour
changes; fold into the B2 commit.

N2 (Q2, item C design). The fix keeps the race, with a 5x margin: the
child must still write child.pid before the wall expires, or the group
is killed, the file never appears and wait_for_file fails after 30 s.
The order's alternative (start the clock after the pid file, or a ready
file) was not taken; acceptable because the asserted end state is
identical and no case measures elapsed time, but the margin is a host
assumption. Suite cost: +16 s (two walls of 10 s instead of 2 s).

N3 (Q2) No other d2 case can flake the same way: every other `hold`
user (signal probes :984, :1104 and the parallel probe :1059) runs at
wall 30 and waits for the pid file before acting; the `grandchild` cases
(test_descendant_outlives_child, early-supervisor-failure) have the
child write its pid before forking and exiting, so the route cannot
finish before the file exists, and the early-failure case already
carries a 5 s pre-failure grace. d1 has no wall; d3 uses wall 30 and
tests no timeout. The default policy wall is 30 s (lane 66).

N4 (Q3 cell data). l07 now distinguishes G.T (OCCURS 2 -> L=2) from
H.T (OCCURS 3 -> L=3); j-mapK-X-src distinguishes the binder read
("ABC" #414243) from a WS read ("QQQ" #515151); x02 returns N (0 on
both; removing the `01 N PIC 9(.` line refuses `[BE-CPS-WF] Free
variable in CPS (compiler bug): N` on both). All identical on HEAD and
MAIN 618f03406 at default and -O 1 (T/testinfra2/review-r2/probes.log;
the first `-O 1` block in that file is a zsh word-splitting artifact of
my probe loop and is superseded by the explicit `-O1` rows).

N5 (helper code). The head regex `^\([A-Za-z0-9_.@+-]+` leaves `head`
empty for `( test` (space after the paren) -> class O -> affected: fail
closed, fine. `executables` (plural) is also O: fail closed. Class T
("known non-Midnight test") does not follow a test stanza's libraries
to a same-file library that links cabol.midnight; such a test is not one
of the three gated suites, so this is not a false unaffected for the
helper's purpose.

N6 (process hygiene, mine). My first d2 run from the detached worktree
had not built d2_helper.exe; the fixture raised, every case errored,
and the fork-based probe cases' children kept running the OUnit suite,
briefly loading the host (load ~33). All processes were mine and were
stopped; no lane or other-user process was touched. The valid d2 run is
d2-ambient.log.

# What I verified

Q1 helper (new helper at 2e114e7a2):
- scripts/test/midnight_affected_test.sh: 10/10 PASS.
- r1 adversarial repo (T/testinfra2/review-r1/helper-adv): A (linked
  library edit) exit 0 (was 1), B (env flags edit) exit 0 (was 1);
  C delete test_midnight stanza 0, D plain stanza with `(`/`;` in a
  string 1, E comment line inside Midnight stanza 0, F0/F block-comment
  file 0 (fail closed) — all unchanged from r1.
- Real ranges: a8e5dff6e..c81482db2 -> 1; 59ac7b286^..59ac7b286 -> 0;
  c81482db2..a3d1ceeac -> 1; 5f2668c72..2e114e7a2 -> 1;
  c81482db2..2e114e7a2 -> 1. Same as r1 where comparable.
- Remaining false unaffected: B2 (two suite modules); root dune and
  dune-project (judged nonblocking). cabol.midnight's own libraries
  (src/midnight/dune: cabol.common, cabol.parser, cabol.validation,
  yojson, unix, zarith, digestif) and midnight_test_support
  (src/midnight/dune:45) are covered by the src/ path rules.
  test/midnight_product/*/dune stanzas carry no skip wrapper, so they
  run regardless of the helper and are out of its scope.

Q2 item C: test_driver_d2 from the detached worktree, direct exe,
OUNIT_RUNNER=sequential, TMPDIR=/tmp, at ambient host load (load
average 9.75 before, 14.18 after; other users' work, no burners added on
the contended host): Ran 50, OK, 56 s. Both timeout cases pass with the
10 s wall; the asserted end state (route-timeout at r000, group absent,
root removed) is unchanged in the diff. I did not repeat the author's
5+5 burner runs; their report's numbers (before: 5/5 pass, 4-10 s;
after: 5/5 pass, 20-25 s) are consistent with the one run I made.

Q3: reg_CBL37_unknown_is_main built and run from the detached worktree
(CABOL_REVIEW_CLI = worktree cabol.exe, bases from ~/.cache/cabol-ref):
Ran 279, OK, 38.76 s. Cell probes as in N4.

Q4: the diff touches only the four files in the stat (helper, helper
test, test_driver_d2.ml, reg_CBL37 suite); no src/ change; no other
cell, hook, datum or budget changed (only ws_b1t_diffH/ws_b1x_diffH
added, ws_mapK_X VALUE, l07 cws, x02 cbody, two crule strings, and the
header note).

Scratch: T/testinfra2/review-r2/{probes.log,cells/,helper-adv2/,
reg37-suite.log,d2-ambient.log}. The failed first d2 run's log
(d2-unloaded.log from the stopped job) is not evidence. Detached
worktree removed; lane worktree clean at 2e114e7a2.

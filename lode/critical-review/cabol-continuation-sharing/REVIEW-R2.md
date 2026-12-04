# Lane 42 round 2 review (focused): continuation sharing, round-3 delta

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user
decision. Worktree /Users/angerman/Projects/zw3rk/cabol-contshare, HEAD 961e7805d,
delta `git diff e618619ae..HEAD` (src/cps/transform_perform.ml alpha_equal_terms,
test/reg_CBL42_continuation_sharing.ml). Exes: L41 287c5346..., HEADL
51caac559e060a49c3ce8363073fdfe3 (== worktree _build/default/src/cabol.exe),
L42R2 5b432914..., R13 for the matrix. pluc: the fixed
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc. Probe dir:
.../codex/eq/contshare-probes/r2 (gen.py/gen2.py/gen3.py copied from r1, gen4.py
new, run.sh, survey2.sh, r2chain.sh, e4time.sh, e4scale.sh; outputs in out/,
survey/, checks/, probe*.log, e4*.log, e4sample.txt). Worktree not modified.

## Verdict: ACCEPT

Round-1 B1 is fixed: `same_at` makes the matcher an exact alpha-equivalence over
the only three binder forms of the CPS term type, every near-miss I could build
is rejected at value level, the eight new reg_CBL42 cells are value-level and
fail exactly as reported on L42R2, and the regression battery is clean (0 growth,
identical pluc outcomes, 0 failures/0 skips). Two NONBLOCKING findings: a
pre-existing compile-time blow-up of the sweep on long nested loop bodies (not
introduced by this delta, but it makes the sweep the dominant compile cost), and
a cosmetic occurrence over-count.

## 1. Round-1 B1 fixed (item 1)

`./run.sh 1,2,3 a80.cabol a500.cabol` with EXES="L41 HEADL L42R2" (probeA.log):

```
a80  L41   [O1] flat=2575 sweeps=0 | f1 1680 | f2 1680 | f3 480
a80  HEADL [O1] flat=1908 sweeps=1 | f1 1680 | f2 1680 | f3 480      (fixed)
a80  L42R2 [O1] flat=1351 sweeps=1 | f1 1680 | f2 1680 | f3 1680     (round-1 bug)
a80  all   [default] flat=992 sweeps=0, 1680/1680/480 identical
a500 L41   [default] 10500/10500/3000 ; HEADL [default] flat=2267 sweeps=1 identical ; L42R2 [default] 10500/10500/10500 (round-1 bug)
a500 [O1]  both: "Term nesting too deep (max 1024)" (pre-existing, identical)
```

Probe B (b80/b500, flags 1+0, 1+2, 3+0, 2+2, probeB.log): all cells identical
L41 vs HEADL, including `Division by zero` only under flags 1/2 and 2520/15750/5;
HEADL sweeps=1 at b80 -O 1 and b500 default. Probe D (gen3 nested accumulators,
d40/d300, probeD.log): flags 1/2 identical (3000242 / 3001802); flag 3 is
inconclusive on both compilers: pluc exits 139 (segfault) with no output for L41
and HEADL at both levels (d40f3*.out), default outputs byte-identical
(md5 fa057eae...). Not lane-related.

## 2. Trying to break the matcher (item 2)

Code: transform_perform.ml:752-835. `pairs` is consed at every binder (TLet,
TLetCont params via `ppairs @ pairs` with the last parameter first, lambda), so
the first pair spelling a name IS its innermost binder on that side;
`pos_fst`/`pos_snd` compute each side's de Bruijn index independently and
`same_at` accepts only equal indices or both-free-and-same-spelling. The term
type (cps_ast.ml) has exactly three binding forms, TLet, TLetCont (k and params)
and the `TApp (lambda, [TVar v; inner])` convention (fix binds through that
lambda; SEARCH indices, MATCHING names, loop counters/accumulators and WS
threading all lower to TLet or loop lambdas, mk_var is a bare TVar); all three
are paired by `eq`, hashed by `scan_subtrees`, and excluded by `free_cps_vars`
consistently. Literals: `TValue v1 = v2` is structural (VInt 1, VInteger 1,
VByteString "1", VBool are different constructors; only the hash could collide
and the matcher rejects). TPrimApp/TContApp arguments are compared positionally
(`for_all2`, arity mismatch -> false); free continuation names must spell
equal and `outer_cont_refs` still refuses any group with an unbound one.
Located wrappers: binders are strings, so a TLocated cannot hide a TLet/TLetCont
binder; a located lambda parameter would be treated as a non-binder by all three
functions alike (sound: literal name identity is then required, and the inner
lambda still rebinds the name in the shared body; worst case an unresolvable
call-site argument fails the compile, never a wrong value). Argument scope: the
`None, None -> x = y` rule means every replaced occurrence has the pattern's
free names spelled identically, and `replace_occurrences` (923) substitutes
`TContApp (shared_k, [TVar v...])` at the occurrence's own position, so each
argument resolves in the occurrence's scope (probe e5 below confirms at value
level, 7 vs 50).

Value probes (gen4.py; WHEN 1/WHEN 2 alpha-equal so a group forms, WHEN OTHER a
near-miss that a wrong matcher would also rewrite, since replace_occurrences is
matcher-driven over the whole body). `./run.sh 1,2,3 e*_80 e*_500` (probeE.log):

| probe (near-miss) | L41 f1/f2/f3 | HEADL -O 1 (80) | HEADL default (500) |
|---|---|---|---|
| e1 reverse-B1: pattern binds I, candidate reads free WS I | 480/480/1680 | identical, sweeps=1 | identical, sweeps=1 |
| e2 same name bound twice (outer I, inner I) vs inner J reading outer I | 1680/1680/480 | identical, sweeps=1 | identical, sweeps=1 |
| e3 reverse of e2 | 480/480/1680 | identical, sweeps=1 | identical, sweeps=1 |
| e4 swapped binder names, uses not swapped (N*1e6+S) | 480003360/.../3360000480 | identical, sweeps=0 (depth cap) | HEADL rc=124 timeout, see N1 |
| e5 free I read under a shadowing counter I=50 | 1680/1680/12000 (500: 10500/10500/75000) | identical, sweeps=1 | identical, sweeps=1 |

The sweep stats confirm the near-miss is never absorbed: every firing probe
reports `sweep occ=4 nodes=518` like a80 (two real copies, see N2), delta of
about one copy. No false match found.

## 3. Cells (item 3)

test/reg_CBL42_continuation_sharing.ml:602 `check_firing_equal`: per case it
compiles HEAD with CABOL_DEBUG_CONT_STATS=1, asserts rc 0, asserts a
`cont-stats sweep occ=` line (>= 1 share), evaluates with the real pluc and
requires the pinned HEAD first line and HEAD == L41 outcome (refusal lines
compared too; SKIP without L41, never pass). Eight cells (c42_b1, two_versions,
para_tail, divz at O1/80 and default/500), 24 (level, datum) cases, all
value-level. Runs with the worktree test exe (built 13:17 from the committed
source, no later edits; HEAD exe = HEADL md5), pluc on PATH, CABOL_CBL42_L41=L41:

```
checks/cbl42-head.log  : Ran: 18 tests in: 358.48 s  OK   (0 skips)
checks/cbl42-l42r2.log : FAILED Cases 18, Failures 4, Skip 0:
  c42_b1_o1-o1-f3        HEAD 1680  wants 480
  c42_b1_dflt-dflt-f3    HEAD 10500 wants 3000
  c42_para_tail_o1-o1-f3 HEAD 3360  wants 960
  c42_para_tail_dflt-f3  HEAD 21000 wants 6000
```

Exactly the four cells and values the author reports.

## 4. Regressions (item 4)

- Survey (survey2.sh, seed 4243, 40 random tracked .cabol excluding
  locked_fc01/midnight, -O 1 and default, L41 vs HEADL, flat bytes + pluc first
  line with the standard spending context): 80 program-levels, grown=0,
  shrunk=2 (cardano_lst_pool -O 1 5885->2933, name_registry -O 1 8640->5416),
  same=68, 10 fail on both with identical rc (family-expose seeds), value
  differences 0 (survey.log).
- checks/: golden 97 pass / 0 fail / 18 sourceless skips; matrix with
  CABOL_MATRIX_BASE=R13 Ran 3244 OK (0 failures, 0 skips, 210.9 s); table Ran
  70 OK; test_o3_optimizer_differential default Ran 4 OK.
- Protected files: `git diff e618619ae..HEAD -- 'src/midnight*' test/golden/midnight
  'examples/midnight*' '*.compact' test/family/locked_fc01
  test/golden/sourcemaps/evaluate_range_test` is empty (0 bytes); the delta
  touches only the two lane files.

## BLOCKING

None.

## NONBLOCKING

### N1. Sweep compile time is super-linear on long nested loop bodies, and trial shares run with a zero depth budget

transform_perform.ml:1046-1062 (`try_groups`): for every hash group above the
floor the loop calls `share_after_at_top body g.sample1 occ` (1053), which runs
`replace_occurrences` and therefore `alpha_equal_terms` against every node of
the whole body, BEFORE testing `!remaining > 0` (1056). At -O 1 the budget is
`max 0 (427 - depth)`, which is 0 for any deep tree, so on such programs all
trials are wasted; the per-trial cost is O(body x pattern x pairs) because a
suffix of a long TLet chain partially matches every other suffix before failing.
Input e4_n (gen4.py: two nested loops with 2n statements, WHEN 1/2/OTHER),
`-O 1`, host shared with the matrix suite (e4scale.log, e4time.log):

```
            L41    L42R2   HEADL   shares  depth_before (cap 427 -> budget 0)
e4_150      1 s    12 s    19 s    0       736
e4_250      5 s    70 s    74 s    0       1136
e4_350      9 s    135 s   174 s   0       1536
e4_500      <300 s  -      >597 s aborted (-O 1); default rc=124 at 300 s after one share
```

A 3 s `sample` of the e4_500 HEADL -O 1 process (e4sample.txt) is 98733 frames
in `Transform_perform.eq` under `replace_occurrences`. This is pre-existing from
round 2 (L42R2 shows the same order; the round-3 `same_at` adds only a constant
factor, 135 -> 174 s), it changes no value, byte or verdict, and no tracked
program is affected (survey rc-identical both sides; the author's 792-program
survey likewise), hence NONBLOCKING under the severity rule. Suggested fix, small
and value-neutral: skip the trial when `!remaining = 0` (return `body` before
any group work when the budget is 0), and restrict `replace_occurrences`
candidates to subtrees whose hash equals the group's hash (the table already
has it) so a trial costs O(occurrences x pattern) instead of O(body x pattern).

### N2. `scan_subtrees` records a located subterm twice, inflating `occ`

transform_perform.ml:679: `TLocated (_, t) -> scan ... t` returns the inner
hash after the inner call already registered `t`, then the wrapper is
registered again with the same hash. Every located copy counts twice: the a80 /
e1-e5 / b80 shares log `occ=4` for two real copies and `delta` of one copy.
Only the profit estimate in `share_after_at_top` sees the inflated count; the
actual `delta < 0` test guards the decision, so no byte or value effect.
Cosmetic; worth fixing with N1 (it also doubles the group list the trials walk).

## Checks run (exact)

- probes: `EXES="L41 HEADL L42R2" ./run.sh 1,2,3 a80.cabol a500.cabol`;
  `./run.sh 1+0,1+2,3+0,2+2 b80.cabol b500.cabol`; `./run.sh 1,2,3 d40.cabol d300.cabol`;
  `./run.sh 1,2,3 e{1..5}_80.cabol e{1..5}_500.cabol`; `./e4time.sh`; `./e4scale.sh`.
- `./survey2.sh` (survey.log; summary script inline in the session).
- `./r2chain.sh`: reg_CBL42 with CABOL_REVIEW_CLI=worktree cabol.exe and with
  L42R2, CABOL_CBL42_L41=L41, OUNIT_RUNNER=sequential, fixed pluc first on PATH;
  then via `direnv exec`: scripts/check_golden_uplc.sh, reg_CBL62_operand_matrix
  and reg_CBL62_table_field with CABOL_MATRIX_BASE=R13, test_o3_optimizer_differential.
- No build, no lake/Lean, no dune test, no edits or git state changes in the
  worktree. No background processes left running (the aborted e4_500 compile
  was my own timed probe, killed after 9:57).

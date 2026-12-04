Reviewer: Claude Fable (subagent), lane 75 review r1, 2026-11-12

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-testinfra2, branch
family/test-infra2-20261111, base c81482db2, HEAD a3d1ceeac
(2054458df item A helper; a3d1ceeac item B reg_CBL37 re-scope).
Scope: read-only on the lane; mutants built in a detached worktree under
T/testinfra2/review-r1/mutwork (removed afterwards); evaluator
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.

# Verdict: REVISE

One BLOCKING finding, in item A (the helper), not in item B. Item B does
not weaken any assertion that was live before the lane: every re-scoped
cell still fails on a realizable break of the "unknown is main" property
(details and mutants below), the f2-len-occ-thr pin is more precise than
the one it replaces, and the 19 Identical cells are untouched.

# BLOCKING

## B1 (Q5) midnight_affected.sh reports "unaffected" for an edit to a
## non-Midnight-named stanza that a Midnight stanza depends on

The stanza parser decides "Midnight" per stanza by regex
(`test_midnight|reg_M49_bounded_tool_invocations|test_generated_properties|
cabol\.midnight|midnight_test_support`). It does not follow intra-file
dependencies or directory-wide stanzas. Synthetic repo
(T/testinfra2/review-r1/helper-adv, test/dune with a `(library (name
helper_lib))`, an `(env ...)` stanza, and `test_midnight` whose
`(libraries ...)` lists `helper_lib`):

| Edit | helper exit | correct |
|---|---|---|
| A: `(modules helper_lib)` -> `(modules helper_lib helper_extra)` in the library stanza that test_midnight links | 1 (unaffected) | 0 |
| B: flags change inside `(env (_ (flags ...)))` (applies to every stanza in the directory, test_midnight included) | 1 (unaffected) | 0 |

Both are exactly the examples the order names ("a change to a shared
(library) stanza that test_midnight depends on"). In the tree today
test/dune has one `(library ...)` (ref_exe, linked by no Midnight stanza)
and no `(env ...)`, so no present-day range is misclassified (the real
ranges below are right). The gate is forward-looking, so the gap must be
closed before the helper is trusted to skip the 20-minute suites.

Minimal fix (keeps the lane's win): treat every touched stanza whose head
is not `test`/`tests` (library, env, include, rule, copy_files, subdir,
data_only_dirs, ...) as Midnight-affected (fail closed), or resolve
`(libraries ...)` names against same-file `(library (name ...))` stanzas
transitively. Add cases A and B to scripts/test/midnight_affected_test.sh.

# Nonblocking notes

N1 (Q4/report accuracy). All 19 cells that keep `Identical` refuse on
both compilers at both levels (instrumented baseline: 38 `kind=Identical`
events, 38 REFUSE, 0 reaching the byte compare). The byte-identity leg
(`check_bytes` in check_value_same and the J3 "UPLC bytes differ" leg) is
therefore never exercised any more; "19 Identical cells keep byte
identity" in the report is nominal. The suite no longer pins any UPLC
bytes against MAIN. State this in the header/report.

N2 (drift provenance). Byte drift is global, not per cell: every compiled
probe (HEAD with CABOL_DEBUG_UPLC_DISABLE=totprec) differs from MAIN
618f03406, L36F 88ab611f4, L37F 5a5cb013e, and from every newer cached
pin (6bc8f3e79, 9f2f437af, 28097b952, 296e470ee, 3b46a4858, 859baa83d),
at default and -O 1 (T/testinfra2/review-r1/probes.log). Consistent with
the lane-74 finding (lane-48 V3 preamble). No pin re-selection could have
kept Identical, so the value-level re-scope was the only honest route.

N3 (Q2 value sensitivity; three cells whose value does not depend on the
resolved declaration, none a lane-75 weakening):
- l07-b1-move-qual: `MOVE T OF G TO X` and `MOVE T OF H TO X` compile to
  byte-identical UPLC on HEAD and on MAIN (both levels) and evaluate to
  L=2 on both. The cell never discriminated the qualifier, with bytes or
  values (pre-existing). Suggest giving H.T a different VALUE/width.
- j-mapK-X-src: WS K VALUE "ABC" equals the map key #414243, so a WS read
  and the binder read give the same value. Binder shadowing is structural
  (binders are installed as same-spelling overrides
  `(key_var, (key_var, K_element))`, transform_expr.ml:3924/5377;
  SEARCH likewise), so no lowering-side break reaches it; the live content
  is the rc leg (check-side misfire), as before. Hygiene: change
  ws_mapK_X's VALUE (e.g. "QQQ").
- x02-syntax-ws: HEAD bytes are identical with and without the `01 N PIC
  9(.` line, so N never influenced the old byte assertion either; rc is the
  property. Both compilers read N as 0 (`GOBACK RETURNING N` probe); the
  cell could return N to make the parse observable.

N4 (fault-valued cells). Several ValueSame cells agree on a runtime fault
rather than a value on the cell datum: j-sel-* (8 cells, "Expected
bytestring/list constant": the default datum has no reference inputs),
j-loopK-* (STRING of an integer index), l08-redefines and sh-fun-g, and
f2-len-occgrp (datum shape mismatch `unListData((I 0))`). Each fault
still depends on the operand: the WS-homonym twins (`*-ALT` in
T/testinfra2/review-r1/cells) refuse (CBL-69/70) or yield a distinct
value (j-sel-S9-len: 3 vs fault; l08-ALT: 3 vs fault; sh-fun-g-ALT:
"Expected integer constant" vs "Expected bytestring constant"), so the
leg is not vacuous. Pre-existing cell design; shaped datums would pin real
values.

N5 (pre-existing helper gaps, outside this lane). Not in any path rule,
old or new: scripts/test/skip_unless.sh (a `(deps ...)` entry of all
three Midnight stanzas), test/property/generated_model.ml and
generated_renderer.ml (modules of test_generated_properties), the root
dune/dune-project. Record in the backlog.

N6 (report mutation table). 27 cells were listed as "shared branch" only.
Mutants MUT-2a/2b below add specific kills for sh-goback-g, sh-fun-g,
w-usrc-ptr-g, f1-arith-g, f1-cmp-g, f1b-arith-g, f1b-arith-t. For the
j-mapK/j-mapV/j-loopK/j-sel cells the realizable break is check-side
(rc leg), which the author's mutants A/B exercise; a lowering-side
shadow break is not expressible (N3).

N7 (Q6 code quality, minor). `contains_sub` duplicates two local
`contains` closures (BothFault arm, refusal_text); share one.
check_value_same does not call log_eval, so ValueSame values never appear
in the run log (Accept/Decided do log) — add the two log_eval calls. The
HeadRefusesMainMixed `Some _` arm means "budget 0" (the only non-None
budget in use); say so in the comment. awk parser: `#| ... |#` block
comments are unsupported but fail closed (verified: exit 0); the regex
also matches any stanza text carrying those tokens (superset, safe
direction).

# What I verified

Q1/Q2 property and mutants (detached worktree at a3d1ceeac, compiler
built with DUNE_CACHE=disabled, dune -j 1, under direnv exec of the lane
worktree; suite run as the direct exe with -runner sequential and
CABOL_REVIEW_CLI pointing at the worktree exe; bases via the
~/.cache/cabol-ref cache):
- Header: the property is "an Unknown-classified operand keeps MAIN's
  outcome": hook pin (classifier answer), then HEAD == MAIN at both levels
  (Identical: rc + bytes/refusal; ValueSame: rc + pluc eval rc/value or
  D4-aware refusal), then HEAD == L37F (lane-36 leniency, no CBL-66/67).
- Baseline (unmutated, instrumented test): 279 ran, 0 failures
  (T/testinfra2/review-r1/baseline-suite.log).
- MUT-1 (lowering-only: R_override read redirected to the WS homonym,
  transform_expr.ml:9755): compiled bytes identical to HEAD for
  j-mapK-S9-src/j-mapK-X-src, suite 279/0 — a no-op, because binders are
  same-spelling overrides (see N3). Retracted as a probe of binder cells.
- MUT-2a (ws_qualified_chain ignores the qualifier, last bare match =>
  H.*): 10 cells fail: re-scoped sh-fun-g (ValueSame `eval value`:
  "Expected integer constant" vs MAIN "Expected bytestring constant"),
  w-usrc-ptr-g (`eval value` #4142434445464748494a4b4c vs #414243),
  sh-goback-g (hook pin "TGT OF G"), plus untouched sh-src/del/usrc/udel/
  cmp/arith-g and s18-dup-g. l07-b1-move-qual passes (value 2 on both,
  N3).
- MUT-2b (first bare match => top-level N): 12 cells fail: re-scoped
  f1-arith-g, f1-cmp-g (hook pin "N OF G"; HEAD also refuses
  `[BE-CPS-WF] Free variable in CPS (compiler bug): N_q_N` where MAIN
  compiles, so the ValueSame `compile rc` leg fires as backup),
  f1b-arith-g, f1b-arith-t, plus d13-wsqual-shadow and sh-*-h.
- Twin probes (`*-ALT`, T/testinfra2/review-r1/probes.log): reading the
  WS homonym instead of the binder/SELECT/qualified item gives a refusal
  (CBL-69 j-mapK-S9-src/j-sel-S9-src, CBL-70 j-mapK-S9-del/udel,
  j-sel-S9-del) or a distinct value (j-mapK-9-src #303432.. vs #414243..,
  j-loopK-X-src "ABC" vs fault, j-sel-S9-len 3 vs fault, sh-goback-g int 0
  vs #2d*8, w-usrc-ptr-g 12 bytes vs 3, f1-arith-g 0 vs 42) on the cell
  datum, so the rc/value legs bite for every sampled cell except the
  three in N3.

Q3 f2-len-occ-thr (probes.log and direct runs): HEAD refuses
`26:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2
TIMES); use a subscript, e.g. INPUT-N(1)` at default and -O 1, at full
unrolling and at CABOL_DEBUG_PERFORM_CALL_BUDGET=0. MAIN 618f03406
refuses `error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N`
at full unrolling (both levels) and compiles at budget 0 (both levels),
faulting `Type mismatch: unConstrData() failed: empty Data` on the cell
datum. The old RefuseBothMsg pin was false at budget 0 (MAIN compiles
there); HeadRefusesMainMixed asserts HEAD's code and exact message at all
four combos (unchanged strictness) and MAIN's behaviour exactly per
budget. Accurate pin, not a loosening.

Q4: `git diff -U0 c81482db2..a3d1ceeac -- test/reg_CBL37_unknown_is_main.ml`
changes only `cout`/`crule` lines for 32 cells (32 `Identical` removed,
32 `ValueSame` added) and the f2-len-occ-thr record; no cdatum, cbody,
chook, ckind, cws, clinkage or cbudgets edits anywhere. The 19 Identical
cells are untouched (and all refuse on both sides, N1).

Q5 helper: scripts/test/midnight_affected_test.sh 6/6 pass. Direct runs:
a8e5dff6e..c81482db2 exit 1 (test/dune hunks at +529,17 new
reg_CBL_data_array_remainder stanza, +828,3 and +833 in the ref_exe /
reg_CBL40 region: all non-Midnight), 59ac7b286^..59ac7b286 exit 0
(test/dune and test/property/dune Midnight stanzas), c81482db2..a3d1ceeac
exit 1. Fail-closed paths read: `git show` failure, unbalanced parens,
`#|` block comment all exit 0 (block comment verified). Adversarial:
deleting the whole test_midnight stanza -> 0 (removed lines map to BASE);
comment-only line added inside a Midnight stanza -> 0; edit inside a
stanza whose string literal contains `(` and `;` -> 1 (parsed correctly).
False negatives: B1.

Not run: lake/Lean, full dune test, test-pluc-integration, the author's
mutants A/B/C (accepted as reported; consistent with the code read),
`make test-register-numbers` (author reports pass; not a lane-changed
surface).

Scratch: T/testinfra2/review-r1/{gen_cells.sh,run_probes.sh,probes.log,
cells/,helper-adv/,baseline-suite.log,mut1-suite.log,mut2a-suite.log,
mut2b-suite.log,apply_mut2.py}. Detached worktree removed; lane worktree
clean at a3d1ceeac.

Reviewer: Claude Fable (subagent), lane 67 review r2, 2026-11-11

Lane: worktree /Users/angerman/Projects/zw3rk/cabol-txinfoenv, branch
family/txinfo-envelope-20261110, HEAD dd7c3da2d (r2 commits 699b435b6,
05e52ced1, 50116e52e, f9ba8206d, dd7c3da2d on top of my r1 review
12065abdb). MAIN = author's detached worktree T/txinfoenv/r1/main-wt at
218d230e1. `dune build @install -j 1` on HEAD: nothing to rebuild.
Evaluator: /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Scratch: T/txinfoenv/review-r2/ (locked/, fc05/, adv/, survey/, map/).

# Verdict: ACCEPT

B1 is closed on every artifact that failed in r1, the body is emitted
once at every level, the gap closure and the no-collateral results are
unchanged, and the new `shared_k_clog_join_` producer is sound. Two
findings below (N8 depth margin at -O0/-O1, N9 undisclosed FC05 byte
change) are nonblocking; N8 should land in the backlog with the
author's (b) recipe before the lane merges, because the declined (b) is
what would restore MAIN's nesting headroom.

# (1) B1 closed

Own compile of the FC01 fixture, the 7 boundary_id vesting variants,
rewarding.clog and cardalog-unused-spending at default/-O0/-O1/-O2 with
`--blueprint` on MAIN and HEAD (T/txinfoenv/review-r2/locked/summary.txt):

| program (HEAD) | default | -O0 | -O1 | -O2 |
|---|---|---|---|---|
| FC01 vesting + 7 variants, flat B | 827 -> 992 | 4613 -> 2986 | 2545 -> 2956 (+411) | 2180 -> 2538 |
| same, blueprint | yes | yes | yes | yes |
| same, body builtins (addInt/unI/unB/unList/eqB) | 1/2/2/1/1 at every level (MAIN -O0 had 2/4/4/2/2) |
| rewarding.clog | 511 -> 657 | 2328 -> 1729 | 1312 -> 1719 (+407) | 1129 -> 1481 |
| cardalog-unused-spending | 338 -> 495 | 1518 -> 1438 | 1498 -> 1428 (-70) | 1276 -> 1226 |

All 8 previously failing -O1 artifacts (and the -O0 ones) now flat-
encode and produce a blueprint; -O1 is exactly MAIN + the walk (+411 =
1 unConstrData + 16 head/tail + the strict null tests). The body is
emitted once everywhere: every HEAD text carries exactly one
`k_shared_k_clog_join_*` lambda binder with two applications (count 3)
and single body builtins. The author's 191-module sweep
(T/txinfoenv/r2/sweep/summary.txt) re-parsed: 92/92 compiling modules
encode with blueprint at all four levels, no compile-status change, no
MAIN-encodable module lost; -O1 deltas are -78..-70 (19 modules, the
join now beats MAIN's duplicated body), 0 (39), +99 (1), +407..+414
(31); -O0 deltas are negative on 51 modules, 0 on 39, +91/+411 on 4.

# (2) `shared_k_` prefix reuse

Sound, with one caveat recorded under N8.

- Codegen (src/uplc/codegen_textual.ml:336-358) gates emit-once on
  `String.sub k 0 9 = "shared_k_"` plus `uses > 1` plus the UPLC node
  profit test; the join names are `shared_k_clog_join_<n>` (disjoint
  from the sweep's `shared_k_<n>`, both checked against `taken`). A
  single-use or unprofitable join just falls back to the inlined
  shape, which is still correct.
- Scoping: `join k rest` (purpose_shape_gate.ml:242-246) binds the
  `TLetCont` at the current position; `k ()`'s free variables are the
  binders already in scope there (ctx, fields_n, si fields), never a
  binder introduced inside the alternatives (`is_just`, `_datum`, `ok`),
  so hoisting the body to the join site is lexically safe. The
  continuation takes a unit parameter and both entries pass `unit`.
- Other consumers: `grep -rn shared_k` over src/, scripts/, test/,
  *.lean, *.py finds only codegen and the compile.ml artifact-gate
  comment (src/backend/compile.ml:371, whose S2 wording "sweep-only
  prefix / plain pipeline byte-identical to main" is now false for
  CardaLog gate programs; the gate itself compares exact flat bytes of
  swept vs plain and both variants carry the join, so its decision is
  unaffected). No Blaster/proof tooling matches the prefix. The CPS
  optimizer has no prefix-specific rule; O3 keeps the `TLetCont` (the
  default output carries the join lambda: joins=3, body once), the
  sweep's `scan_subtrees` only groups alpha-equal repeats, and CSE
  cannot merge across the lambda boundary (which is why default costs
  +6 B on vesting vs r1, see (5)).
- Source map: `cardalog map` on the locked fixture succeeds on both
  sides; HEAD's map lists the join binder (`k_shared_k_clog_join_191`)
  among its names and the mappings are regenerated from the kept
  variant (whole outcomes are swapped, compile.ml artifact gate), so
  map and UPLC stay consistent. `make test-example-sourcemaps` PASS
  (83 pairs). FC05/FC06 `map` refuse with CLOG-LC2-E-SHAPE on both
  sides (pre-existing route refusal); their `gate_locs` only cover
  `clog_psg_` names, so the join binder has no site entry there, which
  is a missing loc, not an inconsistent one.
- Verified by value: all six lane suites pass (below), survey and
  adversarial rows identical to r1 on every verdict/kind.

# (3) Declined (b)

Reasoning sound as far as it goes: a skip must be conditioned on every
entry clause decoding `tx_info` (a mixed `Tx`/`_` program must keep the
walk), which needs per-clause tracking the session did not have time
for. The 2 remaining N3 moves (locked-cardalog default txinfo:15 and
txinfo:0 check -> evaluator; guard rows locked-fc01-cardalog and
rewarding-cardalog root.0:missing_field) are D2-direction: `headList`
faults on the same short list, verdict unchanged, -O1 keeps the named
check. Allowed, diagnostics only, NOT blocking. But see N8: the margin
evidence makes (b) more than a fee nicety.

# (4) Survey and adversarial rows

- Own survey run HEAD r2 vs MAIN (T/txinfoenv/review-r2/survey/
  results.json, 212 records, 40 unchecked refusals identical both
  sides): 178 row changes, exactly the r1 set (80 accept->reject/check,
  60 evaluator->check, 36 accept->reject/evaluator D2 default, 2 N3
  check->evaluator); every valid control accepts; no other row differs.
  Row-for-row against my r1 HEAD run: zero verdict/kind differences;
  only valid-row cpu/mem moved (join overhead +96k cpu at -O1 on the
  Spending routes, -96k..-176k cpu at default on fc05/fc06/vesting).
- Adversarial rerun (my probe.py, 9 programs x default/-O1/unchecked x
  19 rows, HEAD r2 artifacts vs the r1 MAIN artifacts): identical to
  r1 — the only MAIN!=HEAD rows are txinfo_tag_huge accept ->
  reject/check on the gap programs; all valid rows accept; unchecked
  outputs byte-identical where the route honours the flag.

# (5) Fees (fee = 44*flat + 0.0577*mem + 0.0000721*cpu, valid row, my survey)

| program | default MAIN->r2 (delta; vs r1) | -O1 MAIN->r2 (delta; vs r1) |
|---|---|---|
| cardalog-unused-spending | 17302.98->25672.64 (+8369.66; -88) | 74469.87->75479.82 (+1009.95; -21122) |
| cardalog-unused-minting/voting/certifying | +8552.58/+8552.58/+8545.66 (=r1) | +22132.41 each (=r1) |
| cardalog-unused-rewarding | +8216.89 (-241) | +8445.95 (-13686) |
| cardalog-unused-proposing | +8020.12 (-438) | +3297.95 (-18834) |
| locked vesting (FC01) | 42103.14->50783.26 (+8680.12; +222) | 133394.86->155527.27 (+22132.41; r1 none) |
| port-karda/adabasic-fc04 | +9745.88 (=r1) | +25909.80 (=r1) |
| port-cardalog-fc06 (checked = unchecked) | +4974.87 (-3420) | +22088.41 (=r1) |
| port-cardalog-fc05 (outside gap set) | 58876.81->55815.57 (-3061.24) | -44.00 |

Inherent vs avoidable:
- Inherent for the unused-* and fc04 routes: proving "exactly 16" with
  no length builtin costs 16 head/tail steps plus a final null test
  (default, D2) or 16 null/head/tail steps (-O1, every named check);
  that is the +8.0k..+9.7k default and +22k -O1 on minting/voting/
  certifying/fc04 and there is no cheaper walk in UPLC.
- Avoidable, still present: on every program whose body already walks
  TxInfo (vesting family, rewarding.clog, CU-125 and the 46 TxInfo-
  binding locked modules) the gate walk duplicates a walk the body
  performs with named checks on MAIN. That is the declined (b): about
  +146..+197 flat B default and +407..+414 B at -O1 per such program,
  plus the N3 kind moves and the depth cost in N8.
- The join itself is a net win at -O0/-O1/-O2 and on fc05/fc06/
  unused-spending at default, and a small net cost (+6 B, +222
  lovelace) on the vesting family at default where O3 had already
  produced a single body without a lambda boundary.

# (6) Re-pins and the rest of the diff

- FC06 F1 counts: O0 (29,4,62) -> (17,2,43) and O0 Nothing tests
  2 -> 1 are exactly "body once at O0" (the O1/O2/O3 pins are
  untouched); the suite's own value cells (valid accept, dual-invalid
  order, 8 TxInfo rejects at default and -O1) pass. Value-backed.
- N5 pins: `assert_named_check` (error term, no `Type mismatch`) on
  every -O1 Reject cell in the cardalog-unused, karda-fc04 and
  adabasic-fc04 suites. Correct direction, no assertion weakened.
- N7 comment and N1 USAGE.md disclosure: accurate (checked = unchecked
  byte identity on FC06 holds on HEAD: `cmp` equal; numbers match my
  survey).
- Suites run directly on HEAD (-j 1, OUNIT_RUNNER=sequential, dune env
  reproduced): cardalog ledgershape 17/17, fc06 4/4, karda 46/46,
  adabasic 48/48, adabasic eq_total_decode 7/7, pascard 10/10.
- `git diff 12065abdb dd7c3da2d`: 8 files, 168/-58 lines; the only
  behavioural source change is the join (purpose_shape_gate.ml:209-246,
  285-299, 353-371); codegen_textual.ml is comment-only. Nothing
  blocking.

# Nonblocking notes (new in r2)

N8. pluc nesting headroom at -O0/-O1 is now thin on the TxInfo-binding
    locked programs. Measured by wrapping the real artifact in extra
    `[(lam z BODY) (con integer 1)]` layers until pluc refuses
    (T/txinfoenv/review-r2 wrap probe): FC01 vesting HEAD -O0 has
    **1** layer of headroom (MAIN -O0: 70), HEAD -O1 has 12 (MAIN -O1:
    170), -O2 169, default 337. The 7 boundary variants are the same
    shape; CU-125 is 15 levels shallower. A locked program one clause
    or one check larger than the fixture will fail to flat-encode at
    -O0 where MAIN succeeded, and -O1 has room for roughly six more
    gate binds. Cause: the strict 16-field walk adds ~130-300 UPLC
    nesting levels at -O0/-O1 (no loops in this lowering), on top of a
    body that already walks TxInfo. The declined (b) removes exactly
    this on the binding programs. Ask: record (b) with the author's
    recipe and these margins in lode/DEBT.md or GAPS.md (the r2 diff
    touches no backlog file), and add a cheap regression guard that
    compiles the FC01 fixture at -O0/-O1 and pluc-flat-encodes it (no
    shipped test does; r1's B1 escaped every gate for that reason).
N9. port-cardalog-fc05 (FC05 dispatch, outside the gap set) changes
    bytes: default 1147 -> 1079 flat (fee -3061.24), -O1 2428 -> 2427,
    -O0 3918 -> 2432, all verdicts/kinds identical on 68 rows, body
    builtins single. It is the join applied to the FC05 gate's Maybe/
    Credential alternatives and is a strict improvement, but the r2
    report lists it nowhere ("39 modules byte-identical" is the locked
    sweep only). Disclose it in the lane summary.
N10. compile.ml:365-375 artifact-gate comment still says the plain
    pipeline is byte-identical to main because `shared_k_` is sweep-
    only; update the sentence (comment only).
N11. FC05/FC06 `gate_locs` give the join binders no source site
    (`binder_names` records `clog_psg_` names only); harmless today
    because those routes refuse `cardalog map`, but worth one line in
    `binder_names` if a map route ever opens.

# Carried from r1, unchanged status

N1 disclosed (USAGE.md); N2 the -O1 fee rises are now in the author's
table; N3 retained (D2-allowed, see (3)); N4 fixed by the same join;
N5 fixed; N6 unchanged (acceptable); N7 fixed.

# Not run

Full dune test, heavy.sh, lake/Lean (rules). Reused with independent
re-diff: the author's 191-module sweep and guard matrices; not re-run:
cost-fixture/unchecked matrices, family portfolio, golden-uplc.

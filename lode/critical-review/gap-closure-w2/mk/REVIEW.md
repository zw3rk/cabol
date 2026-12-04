# LANE REVIEW — M-K (karda arithmetic: `*` / `/` / `mod`)

Lane M-K, worktree `/Users/angerman/Projects/zw3rk/cabol-mk-gap01`, branch
`family/mk-gap01`, range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
(4 commits: `07fee622f`, `ae8a9f578`, `f2424b600`, `0aaaf64fd`).
Reviewer: independent, fresh context (see identity line at the end).
Date: 2026-10-04.

## Verdict: REVISE

The implementation is otherwise strong — real value-level semantics tests
(sign-law boundaries that discriminate truncation vs floor), fail-closed
runtime zero guards that are empirically exercised, located check-time
zero-divisor refusals with pinned spans, the locked-fixture baseline
restored byte-identically after a self-caught regression, and a report that
is honest about seven separate findings. But the lane breaks the
additive-only law on one existing-shape program class and does not report
it: a view comparison against an integer literal outside the host `int`
domain was REJECTED at the base (located `KARD-E2704`) and is ACCEPTED at
HEAD. That is a fixable, local defect (restore the domain guard in the
view-route literal acceptance, or get the liberalization documented and
authorized by the controller) — hence REVISE, not REJECT.

## Findings

### F1 (BLOCKING) — additive-only violation: out-of-host-int-range literal bounds flipped reject→accept, undisclosed

- Where: `src/karda/value_view.ml:163` — the new `arith_of` accepts any
  literal: `| T.Checked_integer_literal n -> Ok (ALit n)`, and `emit_arith`
  lowers it at `src/karda/value_view.ml:551` as
  `C.TLet (v, C.TValue (C.VInteger n), k v)` (arbitrary precision, full
  range). The code it replaced — the old `integer_literal` (removed hunk,
  base `value_view.ml:140-147`) — required
  `T.Checked_integer_literal n when Z.fits_int n` and emitted
  `C.TValue (C.VInt (Z.to_int bound))`; a literal failing `fits_int` made
  the bound `None` and the route refused with a located `KARD-E2704`
  ("this bound is neither"). The guard was dropped in the generalization,
  not mentioned anywhere in `MK-REPORT.md` (§2 claims the typing extension
  is "strictly additive"; §6 lists seven findings, none of them this).
- Empirical proof (both run by me this session), program
  `purpose: spending / paid: tx[`outputs;`lovelace_at("aa…")]} / require["x"] paid >= 99999999999999999999999999999999`
  (no new-form syntax anywhere — plain `view >= literal`):
  - at base `ac04a625e` (scratch checkout `/tmp/mk-base-verify`, since
    removed): `dune exec karda -- compile … ` → **exit 1**,
    `KARD-E2704 line 3, column 22-line 3, column 54: a tx[...] view compares
    against an integer literal (or a name bound to one); this bound is
    neither`.
  - at HEAD (lane worktree): same command → **exit 0**,
    `stamp=[RESIDUAL-SC] ok`, and the residual contains full-precision
    `con integer 99999999999999999999999999999999` (grep-verified, 1 hit).
- Why this matters beyond the lane law: the substrate's own documented
  narrowing discipline (`src/karda/typed.ml:851-856`: integers are
  arbitrary precision in typing, and narrowing "happens later at lowering,
  guarded by fits_int with a located 'outside the host integer domain'
  error, so an out-of-range literal is refused with a diagnostic") is what
  the old guard implemented for this route; HEAD's view route now silently
  accepts the class instead of refusing it located.
- Fix sketch for the revise round (author/controller): gate ALit
  acceptance in `arith_of` on `Z.fits_int` (refusing located, exactly the
  old behavior), OR keep `VInteger` precision but make the acceptance of
  out-of-domain bounds an explicit, controller-authorized, documented
  amendment to the narrowing law recorded in the report. Note the
  interaction to decide consciously: constant folding (`fold_arith`,
  `value_view.ml:190`; `const_value`, `typed.ml:124-151`) can produce
  out-of-range constants from in-range literals (`price * qty`), which did
  not exist before this lane — decide whether those refuse or emit `VInteger`.
- Also undisclosed in the report — the report's §2 sentence "no behavior
  change for existing programs" is contradicted by this class.

### F2 (minor) — existing-program artifacts are not byte-identical (alpha-level drift + sourcemap span move)

`tx[...] >= 5000` (pure pre-existing syntax), compiled at base vs HEAD:
both 15,006 bytes, but 11 differing byte positions — all fresh-variable
renames (`vv_sc_pair_107_1863` → `vv_sc_pair_108_1863` etc.), caused by the
new `ALit` let-binding consuming one fresh name before the walk
(`value_view.ml:549-551`), plus the require's `locate` moving from the
view's span to the comparison's own span (`value_view.ml:597-601`,
`locate a.span` vs the old `locate a.view_span`). Structure is
alpha-equivalent and semantics unchanged; no existing test pins the text
(karda scope green) and karda has no `.uplc` goldens (report F8, verified
by the green run). I did not diff `.uplc.map` outputs (map emission not run
at base) — the span move is asserted from the code. Recording this so the
controller's merge-time golden/manifest checks are not surprised.

### F3 (minor) — line-opening `*` changed its rejection diagnostic (rejection preserved)

`src/karda/syntax.ml:203` tokenizes `*` unconditionally (`| '*' -> one
Star`), without the infix-position guard `/` received at
`syntax.ml:196`. A line-opening `*` was a lex error at base and is now a
parse refusal — still rejected (verified: `x: 5\n* 3\n` → HEAD exit 1,
`karda syntax line 2, column 1-line 2, column 1: expected a binding name`,
same position), so the additive-only law holds, and nothing pins that
diagnostic (the locked fixture opens with `/`; 11 corpus spot-checks below
all match their recorded baselines). Asymmetry worth one line in a revise
round or a controller note: `/` keeps the pre-arithmetic lex error
byte-identically, `*` does not.

### F4 (minor) — sign coverage misses negative divisors

The pinned sign tests cover the discriminating dividend-sign cases
(`-7 / 2 = -3`, `-7 mod 2 = -1` — genuinely floor-vs-trunc
discriminating; `test/karda/test_kar_arith_mk.ml:268-311`).
Negative-divisor combinations (`-7 / -2 = 3`, `-7 mod -2 = -1`) are
untested. The WO's "test the sign behavior explicitly" is satisfied; this
is a coverage suggestion, not a defect.

### F5 (observation, not a defect) — runtime zero-guard error text is static; located via the sourcemap

The fail-closed guard (`value_view.ml:565-590`) emits a fixed
`TError "karda division by zero at runtime: the transaction rejects
(fail-closed)"` wrapped in `locate span` — the position reaches the user
through the CPS span/.uplc.map, not the message text. The WO's "located
diagnostic" for runtime zero division is satisfied via the map; noting it
so nobody later reads the flat message as a missing location.

## Checks run (all by me, this session, in the lane worktree unless noted)

1. **Lane scope tests** (dimension D):
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` →
   **exit 0** (green; dune prints per-test output only on failure).
   Direct: `dune exec test/karda/test_kar_arith_mk.exe` →
   `Ran: 12 tests in: 0.15 seconds. OK`, exit 0 — matches the report's §3
   claim exactly.
2. **Fixture pin check** (dimension A), at HEAD:
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` — all
   five digests equal the report's table AND equal the digests of the blobs
   at base `ac04a625e` (verified via `git show base:path | shasum`):
   `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…`.
   Route exits: cabol parse → 1 (`[CABOL-SYNTAX-ERROR] …:10:36`);
   pascard parse → 1 (`[PASC-E2001] …:2:5`); adabasic parse → 1
   (`[ABAS-E2101] …:2:1`); karda check → 1 with the byte-identical
   baseline `karda syntax line 1, column 1-line 1, column 1: unexpected
   character`; cardalog check → 1 (`CLOG-LC2-E-PARSE …:1:33-1:33: invalid
   character '['`).
3. **Corpus spot-checks** (dimension B): 11 units from
   `examples/corpus-idiomatic/cardano-2026-08-29/` (read-only), `karda
   check` at HEAD, all exit 1 with exactly the recorded VERIFICATION.md
   diagnostic: CU-111, CU-146, CU-116, CU-108 ("karda vector: empty"),
   CU-045, plus the six artifacts that actually contain the newly
   tokenized characters — CU-005, CU-010, CU-023, CU-043, CU-056
   (line-1-col-1 class) and CU-001 ("karda vector: empty"). The `*`//`
   `mod` occurrences all live inside q-slash comment lines behind the
   line-1 rejection, so nothing shifts.
4. **Base-vs-HEAD acceptance probe** (F1): base scratch worktree at
   `ac04a625e` (created via `git worktree add --detach /tmp/mk-base-verify`,
   removed after) vs HEAD, commands and outputs quoted in F1. Control with
   in-range literal (`paid >= 5000`): exit 0 at both.
5. **Law hygiene**: `git log --format='%H%n%B' base..HEAD` grep for
   `co-authored|generated-by|assisted-by` → none. `git branch -vv` →
   `family/mk-gap01` has no upstream; `git remote -v` → empty (no push
   possible). Diff paths outside `src/karda/`, `test/karda/`,
   `lanes/MK-REPORT.md` → none (ACL clean; no amendments claimed, none
   needed: worktree WO copy is byte-identical to
   `integration/corpus-idiomatic-translation-20260917:…/WO-M-K.md`).
   No `test/family/locked_fc01/`, no `corpus-idiomatic/`, no ledger paths
   in the diff.
6. **Code verification of report claims**: `src/uplc/codegen_textual.ml:112-122`
   (PDiv and PQuotient both → `quotientInteger`, PRemainder →
   `remainderInteger`, PMul → `multiplyInteger` — the report's F4 account
   of the WO's builtin-naming error is correct); minting-array fusion
   catch-all refusal `KARD-E2620` at `src/karda/array_live_impl.ml:611,804`
   (an `Arith` node falls to `unsupported op` — fail-closed, as claimed);
   `TLetCont` is the established house pattern (`value_view.ml:310,324,…`);
   CLI `karda eval` on an arithmetic view program → exit 3 with the
   honesty message (pre-existing class, report F6, verified).
7. **Not run by me**: the full-tree `dune test -j 1` (reviewer
   instructions: the controller runs the serialized suite at merge). The
   report's claim of "exactly the pre-existing 11 failures, demonstrated at
   base in a clean checkout" is author-claimed with a described method; I
   did not reproduce it. The karda scope, which is what this lane can
   affect, is green under my own run.

## Report honesty assessment

`MK-REPORT.md` is present, follows the seven-section contract, and is
unusually candid: it discloses a self-caught locked-fixture regression
(F2), a cache-staleness operational issue, a flake with isolation
evidence, the WO's builtin-naming error, and the route-landing limits
(F5/F6) — the admitted limitations are genuinely true and scoped (I
verified the eval exit-3 class and the no-view-program `Unsupported` class
is structurally the same as before). The one dishonesty is by omission:
the `fits_int` acceptance flip (F1) is in the diff, demonstrable, and
nowhere in the report, while §2 explicitly claims "no behavior change for
existing programs". Under COMMON-LAWS ("an admitted limitation is a revise
round; a hidden one is a REJECT") this sits between the two: the flip is a
hidden behavior change rather than a hidden limitation, in an overlooked
corner (literals beyond 2^62), in a lane whose reporting is otherwise
scrupulous. I grade it blocking-with-revise: fix the guard or get the
liberalization authorized and documented, then this lane merges.

## Required for the next round

1. F1: restore the located refusal for out-of-host-domain literal bounds
   in the view route (or a controller-authorized, in-report amendment of
   the narrowing law, covering the folded-constant interaction
   consciously). Add a pin test for whichever behavior is chosen
   (`tx[...] >= <literal beyond int range>`), and state the outcome in the
   report.
2. (Optional, recommended) F3 symmetry note or guard; F4 negative-divisor
   cases.

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

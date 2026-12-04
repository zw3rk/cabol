verdict: REVISE

# R2 lane CO review — `IS [NOT] OMITTED` lowering (CBL-33 boundary (a))

reviewer: GLM-5.3 (residual-closure r2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-co-res01`, branch `family/co-res01`,
range `fc599bb93..HEAD` (4 commits: bd655c16a, 0770111b9, 552ac8bb2, 52dbfcf93).
Claimed outcome: **shipped**. The core capability is genuinely shipped with real
value-level evidence, and every process law checked out; one substantive
correctness defect at the dispatch edge (empirically demonstrated below) plus a
matching honesty gap in the semantics table / register proposal require one
revise round. Not REJECT: no dishonesty about the core, nothing patched around,
the failure-set gate and all protection laws pass.

## Findings

### 1. HIGH — the root-depth probe reads the wrong data's tag; silently-wrong answers (not fail-closed) on compile-accepted programs

`transform_omitted_probe`'s root-depth branch (`src/cps/transform_expr.ml:2496-2516`)
probes `TVar param_name` for the exploded roots (`pieces.txinfo`, `pieces.redeemer`,
`pieces.datum`). Two of those roots do not hold a Maybe wrapper at body time:

- **SPENDING purpose payload**: the S-02A preamble (`src/cps/transform.ml:5446-5466`)
  validates the Maybe tag (`P.Maybe.just_tag`, rejects `"S-02A: Spending datum is
  not Just"`) and binds **field 0 of the Just — the unwrapped payload** — to the
  datum root var (`~fields:[(0, datum_var)]`, `datum_var = pieces.datum`,
  `src/cps/transform.ml:5427/5464`). So `IF VESTING-DATUM IS [NOT] OMITTED` (the
  LOCK spelling, the actual CBL-33 DO form) reads the **payload's own Constr tag**,
  not the Just/Nothing wrapper. Correct only because the locked shape declares
  `TAG 0` (`test/family/locked_fc01/family_vesting_claim.cabol:40`).
- **REDEEMER**: an always-present script argument holding arbitrary user Data.

Empirically demonstrated (reviewer probe — a /tmp copy of the lane HEAD with a
throwaway `test/co_review_probe.ml`; the lane worktree was not modified; the full
pipeline parse → CPS → backend → reference CEK, same harness as the lane's own
CEK tests):

```
case1 TAG1-payload IS-NOT-OMITTED (present datum): REJECT error term
case1b TAG0-payload IS-NOT-OMITTED (present datum): ACCEPT
case2 REDEEMER Constr-1 IS-NOT-OMITTED: REJECT error term
case3 REDEEMER integer IS-NOT-OMITTED: REJECT unConstrData: expected Constr Data
case4 TX-INFO IS-NOT-OMITTED: ACCEPT
```

- case1: `03 VESTING-DATUM USAGE DATA TAG 1 OPTIONAL.` with datum PRESENT
  (`Just (Constr 1 [B 28×0])`), `IF VESTING-DATUM IS NOT OMITTED ACCEPT ELSE
  REJECT` → **REJECT**. A present datum answered "omitted" — the ELSE branch ran.
  case1b is the identical program with a TAG 0 payload and ACCEPTs: the only
  delta is the payload's own tag, isolating the mechanism. (`REJECT error term`
  is how the reference evaluator renders any UPLC Error term, including
  `REJECT BECAUSE` — `src/backend/eval_reference.ml:929` — so this is the branch,
  not an incidental failure.)
- case2: `IF REDEEMER IS NOT OMITTED` with redeemer `Constr 1 [I 7]` (a
  Maybe-shaped, perfectly valid redeemer) → **REJECT** — an always-present
  argument answered "omitted".
- case3: same spelling with an integer redeemer (`I 5`) → runtime evaluator error
  (`unConstrData: expected Constr Data`) on a compile-accepted valid program.
  Pre-lane, ALL these shapes were compile-refused (`UndefinedCondition`,
  base `src/cps/transform_expr.ml:2346-2347`); post-lane they compile and answer
  wrongly or error at runtime.

The lane's own CEK tests cannot catch this: the fixture payload is TAG 0, so
wrapper-read and payload-tag-read are observationally identical there
(`test/test_call_cps.ml` `test_co_lock_form_omission_gate_semantics`; the qr
counterpart likewise).

Fix directions for round 2 (all within the lane's ACL): refuse the
always-present roots the way the argument record is refused (the
"…is always present" class already exists at `src/cps/transform_expr.ml:2517-2524`)
— REDEEMER/TX-INFO outright; for the SPENDING payload root either refuse or
answer the constant "not omitted" (its presence is preamble-enforced — which is
exactly what the report *says* the top-level semantics is, see finding 2); add
value tests for TAG≠0 payloads and Constr-1/integer redeemers; update report +
register proposal accordingly.

### 2. MEDIUM — semantics table and register proposal overstate the mechanism at the top level (honesty gap, same root cause)

- CO-REPORT.md semantics table (lines 69-75) row 5 presents the LOCK spelling's
  Just-cell as "probe answers present", and the REGISTER PROPOSAL (lines 277-288)
  says the form "lowers to the Maybe Constr-tag presence probe — Nothing =
  Constr 1 [] is omitted, Just = Constr 0 [payload] present". For the top-level
  payload that is not what executes: the wrapper is consumed by the preamble and
  the probe reads the payload's own tag (right for TAG 0, wrong for TAG 1, a
  runtime error for non-Constr payloads). The proposal's sanctioned field — "a
  LINKAGE USAGE DATA entry with no OCCURS and no MAP-OF, not the argument
  record" — includes REDEEMER and TAG≠0 payload roots, i.e. admits the unsound
  shapes of finding 1, and its DON'T list does not cover them.
- Uncertainty 3 (CO-REPORT.md:253-261) does disclose the mechanics ("the S-02A
  preamble consumes the Maybe wrapper … binding the payload to the datum root")
  and scopes full evaluation to nested optionals — so this is not a hidden
  limitation — but it never states the wrong-answer/runtime-error consequence,
  and the fail-closed refusals table (CO-REPORT.md:84-90) omits the
  REDEEMER/TX-INFO/payload-root shapes entirely. A design record that claims
  "Just = present" must either enforce it or record where it does not hold.

### 3. LOW — qr flip's local evaluator mapping folds Unsupported into reject

`qr_omission_eval` in `test/test_qr_route_landing.ml` (flipped file) maps
`Eval_reference.Unsupported msg -> Qr_reject msg`, so an evaluator gap could pass
an `qr_expect_reject` cell without a real rejection. Mitigated: every reject-cell
in the flipped truth table has accept-cell counterparts in the same table that
would fail on Unsupported, and the `test_call_cps.ml` CEK helpers used for the
four-cell table treat Unsupported as a failure
(`test/test_call_cps.ml:10745-10749`, "An evaluator gap must never count as a
rejection"). Prefer the xr convention in the qr file too when next touched.

### 4. NOTE — OCCURS DYNAMIC (admitted, acceptable as recorded)

Report uncertainty 1 (CO-REPORT.md:238-247) honestly records that
`OCCURS DYNAMIC` is invisible at CPS (`occurs = None`, parser.mly:930-938) so an
omission test on such a field compiles and fails closed at runtime
(unConstrData on a list). Correctly surfaced with a register DON'T. The same
"compile-refused pre-lane → runtime error post-lane" conversion class also
covers finding 1's case3, where it is NOT recorded.

## Dimension A — law compliance: PASS

- Diff touches exactly 7 files: `CO-REPORT.md`, `CO-dispositions.json` (both
  required by COMMON-LAWS return contract §"Return contract"),
  `src/cps/transform_expr.ml` (ACL), `test/test_call_cps.ml`,
  `test/test_features.ml` (ACL), plus the amendment-scoped
  `test/test_qr_route_landing.ml` and `test/dune`. Parser untouched (claim
  "The parser is untouched" verified: no `src/parser/` file in the diff).
- ACL amendment honored exactly: the qr diff has 3 hunks — header-comment
  rewrite, the flip of exactly `test_omitted_condition_fails_closed_at_compile`
  (replaced, not weakened: three value-level tests — CPS probe-count diffing,
  CEK truth table, located refusal classes), and suite registration
  (24 → 26 tests, matching my run). No other assertion in the file touched.
  `test/dune` adds exactly one library (`cabol_backend`) to that test's stanza
  only, comment citing ruling `dwfq-1805e798-1`. The report carries a
  clearly-marked section `## ACL AMENDMENTS (ruling dwfq-1805e798-1, 2026-10-08)`
  (CO-REPORT.md:198-223) citing the ruling id.
- Fixture pins: `shasum -a 256` ×5 at HEAD matches the report's table
  byte-for-byte (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…);
  `git diff fc599bb93..HEAD -- test/family/locked_fc01/` is empty.
- Five locked routes, run by me at BOTH ends: exit 0 ×5 at base
  `fc599bb93` (built in a /tmp clone) and exit 0 ×5 at HEAD.
- No attribution trailers in any of the 4 lane commits (grep for
  co-authored/generated-by/assisted-by/signed-off: none). No push: no upstream
  configured for `family/co-res01`; no remote origin. Corpus ledgers, register
  files, migration-ledger, locked fixtures: untouched (not in the diff).
- Historical 88-level lowering "moved verbatim" claim verified: the old
  `CondIdentifier` body and the new `transform_condition_identifier` body are
  byte-identical over the 72 moved lines (diff empty).
- Report file:line citations spot-checked accurate: parser.mly:2641-2667 and the
  "honest posture" comment (~2649-2656), parser.mly:930-955 (OCCURS DYNAMIC
  carrier note; TAG/OPTIONAL "checked and dropped"), base
  transform_expr.ml:2275/2346-2347, transform.ml:5155-5160 (FstPair raw-Integer
  note), transform.ml:1987-1990 (statement TLocated),
  sc_fixture.ml:73-86, fixture :39-43.

## Dimension B — outcome honesty: shipped claim TRUE for the core, with finding 1/2 caveats

Value-level evidence run by me (the real routes/tests, not a substitute):

```
$ _build/default/test/test_features.exe
Ran: 40 tests in: 0.12 seconds. OK
$ _build/default/test/test_call_cps.exe
Ran: 196 tests in: 0.22 seconds. OK
$ _build/default/test/test_qr_route_landing.exe
Ran: 26 tests in: 0.12 seconds. OK
```

The 13 new/flipped cases individually via `-only-test` (qr-route-landing:7/8/9;
CALL Statement CPS Tests:192-195; CABOL Tests:20-25): all OK. The OMITTED
presence probe on concrete fixtures — both spellings × present/absent — is
genuinely evaluated through the reference CEK on the nested optional
(CLAIM-WINDOW), the four truth-table cells are real evaluations, the LOCK
spelling's Nothing-cell fails closed in the S-02A preamble, the sourcemap
artifact is asserted populated, and the located refusals assert message class +
exact IF line. This is a real gate closure, not a structural smoke. The caveat
is finding 1: at the root-depth edge the claimed semantics is not what executes,
and the lane's tests cannot see it (TAG 0 fixture).

**Failure-set gate (executable-diff lane, required): PASS.**
`DUNE_CACHE=enabled direnv exec . dune test -j 1` at HEAD (my run, exit 1):
extracted failing signatures are **set-identical to the 17 recorded base
signatures** — 0 NEW, 0 missing (`diff` of the two sorted sets: empty; see
`/tmp/co-rev-fulltest.log`). No flake discrimination needed (deterministic set);
the load-sensitive driver-d2/d3 route-timeout class did not appear.

## Dimension C — implementation correctness: one defect (finding 1), otherwise clean

Fail-closed on malformed *declared* shapes is real and located
(`Error.raise_located !Utils.current_stmt_loc`, exact-line tests): wrong usage,
OCCURS n TIMES, MAP-OF, argument record, unknown name (pre-lane
UndefinedCondition class preserved, verified by test + my probe build).
Additive-only holds where it was claimed: declared-88 OMITTED keeps the
condition-name path (probe-count test with/without the WS IF), and programs that
compiled keep their terms (the only rerouting is the `"OMITTED"` spelling, which
previously never compiled — with the finding-1 exception that this rerouting now
*accepts* shapes it should have kept refusing). The
`var_declares_omitted` per-variable check is case-insensitive (`same_ident`,
`src/cps/transform_expr.ml:22-23`) and correctly scoped to the target variable.
The defect is the root-depth branch's generalization to always-present roots
(finding 1).

## Dimension D — test quality + report honesty: strong, with finding 2's gap

Tests are value-level and green (run above); report claims match the diff in
every spot-checkable particular (test counts 40/196/26, the runs 1-2 "17+1 new
pre-flip" story, fixture pins, sweep numbers, 24→26 qr tests). Admitted
limitations (OCCURS DYNAMIC, OPTIONAL-spelling carrier) are true and scoped.
REGISTER PROPOSAL: an amendment to the existing CBL-33 row — no new id, so no
collision with the register tails (cabol CBL-38 at
`sections/cabol.md:1085`, karda KRD-26, cardalog CLG-24, adabasic ABA-29 — CO
takes none). Proposal content matches the WO's definition of done (boundary (a)
first sentence replaced, level-family sentence kept, DON'T extended) — but see
finding 2: the proposal text itself needs the round-2 correction.
Dispositions `[]` is honest (the WO names no corpus rows).

## Checks I ran (commands and outcomes)

1. `git log/--stat/diff fc599bb93..HEAD` — 4 commits, 7 files (list above).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}` — matches report table.
3. Five routes at HEAD via `_build/install/default/bin/<lang> <route> <fixture>` — exit 0 ×5.
4. Five routes at base `fc599bb93` (clone at /tmp/co-review-base, `dune build -j 1` of the five mains with DUNE_CACHE=enabled) — exit 0 ×5.
5. Three scoped suites + 13 `-only-test` runs — all OK (tails above).
6. `DUNE_CACHE=enabled direnv exec . dune test -j 1` — 17/17 base signatures, 0 NEW (`SETS-IDENTICAL-17/17`).
7. `python3 scripts/test/family/route_sweep.py --langs cabol --out /tmp/co-rev-sweep.jsonl` — `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`.
8. Reviewer probe (finding 1): /tmp copy of HEAD + `test/co_review_probe.ml` (five cases) — output above.
9. Verbatim-move diff of the historical CondIdentifier body vs
   `transform_condition_identifier` — byte-identical (72 lines).
10. Trailer/remote/ledger greps — clean (dimension A).

Not run: nothing the WO/ask names beyond the above; `pluc` measurements (not
ready per AGENTS.md); no lake/lean commands (none required by this lane).

## Verdict rationale

REVISE, not REJECT: the capability the WO orders — lowering `IS [NOT] OMITTED`
on optional datum fields with value-level semantics, located refusals, sourcemap,
fail-closed posture — is genuinely shipped and independently reproduced by this
review; the process record (ACL amendment, ruling, honest gate history, register
proposal) is exemplary. But the shipped dispatch admits compile-accepted
programs that answer the omission test wrongly on present data (empirical cases
1 and 2), which violates the campaign's own "never a silently-true or
silently-false test" bar at that edge, and the semantics table / register
proposal describe a mechanism (wrapper-tag read) that the top-level lowering
does not implement. One bounded round fixes it: narrow or constant-answer the
root-depth branch (reusing the existing "always present" refusal class), add
value tests for the edge shapes (TAG≠0 payload, Constr-1 and integer redeemers),
and correct the report's semantics table + the CBL-33 amendment text.

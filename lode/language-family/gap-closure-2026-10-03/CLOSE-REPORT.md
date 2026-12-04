# GAP-CLOSURE 2026-10-03 — close report

Authority: `GAP-CLOSURE-2026-10-03.goal` §0. Campaign dir:
`lode/language-family/gap-closure-2026-10-03/`. Period: 2026-10-03 →
2026-10-05. HEAD at close: `dc16389fb` (boundary-sweep commit).

## §0 verdict table (goal success definition, item by item)

| # | Criterion | Verdict | Evidence |
|---|-----------|---------|----------|
| 1 | Every P0–P2 item shipped; P3 shipped or explicitly deferred with record | **MET** | 41 lanes merged: W1 ×9 (P0: value/multi-asset, redeemer payload), W2 ×21 (P1/P2: identity, output-datum, fences, arithmetic, datum-schema), Q-R ×5 (route landing), W3 ×6 (P3: rewarding boundary ×5 + CC-0100 bitwise carrier). One P3 sub-item recorded-deferred: karda's conditional minting combinator (below). |
| 2 | Additive-only; five locked fixtures byte-exact | **MET** | 5/5 sha256 pins verified at every one of the 41 serial merges (`lane-merge.sh` gate output); fixtures unchanged. |
| 3 | No-regression sweep green (770 artifacts, hold-or-improve) | **MET** | Stage boundaries: W1 770/770 HOLD (`sweep-w1-boundary.jsonl`), W2 770/770 HOLD (`sweep-w2-boundary.jsonl`); Q-R's route flips are the sanctioned improve direction (618-row re-verification: 516 → `accepted`, 102 honest residuals, `sweep-qr-final-reverification.jsonl`, 2dd36f6f8); W3 per-merge 154×5 HOLD + final boundary **770/770 HOLD, 0 IMPROVE, 0 REGRESS** at close HEAD (`sweep-w3-boundary.jsonl`, dc16389fb). |
| 4 | Independent GLM-5.3 review per lane, reviewer ≠ author, ACCEPT with dossier | **MET** | Dossiers under `lode/critical-review/gap-closure-{w1,w2,qr,w3}/`. Round-1 → revise → round-2 loops wherever findings demanded; one W3 REJECT (xr-adabasic round 1: missing shape arms + false gate claims) fixed by a gated Flash round and re-reviewed ACCEPT by a focused fresh-context GLM-5.3 round-2 (dossier REVIEW-R2.md; zero new findings). |
| 5 | Readiness + coverage updated at stage exits | **MET** | W1/W2 at their exits; Q-R at 616d7ce0a (deferred-registers process gap recorded in the status ledger); W3 at 3721cb4cf (+ befdbb280 for ABA-28) — registers applied 23cf25885 with controller numbering rulings. |
| 6 | Build + tests green at each merge; close report committed | **MET** | `dune build -j 1` + failure-set test gate vs the confirmed 13-signature base (flake discrimination one-rerun) at every merge; this file is the close report. |

## Capability delta (what the family can do now that it could not on 2026-10-03)

By workstream (register rows in `corpus-translation-2026-09-17/sections/*.md`):

- **Value / multi-asset reads (P0)** — all five languages (W1, 9 lanes).
- **Redeemer payload binding (P0)** — all five (W1).
- **Own-script identity + credential equality (P1)** — all five (W2);
  adabasic's round-1 spoofing bug (index-only own-input match) caught by
  review, fixed, regression-proven.
- **Output-datum / continuation reads (P1)** — all five + D-S datum-schema
  library (135 mined modules, 122 recorded shapes).
- **Validity upper bounds, strict/non-strict fences, infinite-bound
  fail-closure (P2)** — all five (T-K NegInf code/doc mismatch fixed in
  code).
- **Arithmetic mul/div/mod (P2)** — all five, check-time literal-zero
  refusals, runtime zero-divisor fail-closed; M-K host-domain guard
  restored.
- **Route landing (P1/P2)** — the locked FC01 surface parses/checks on the
  shipped base routes in all five (Q-R; CBL-33, KRD-22, CLG-21, ABA-27,
  PAS-05-amended); 516 accepted-pending-route corpus rows flipped to
  `accepted`; 102 honest residuals with first-error classes.
- **Rewarding purpose boundary (P3)** — all five (W3): cabol CBL-35
  (`reward-credential` + withdrawal CALL probes), karda KRD-23
  (`rewardingValidator` with datum-declared credential), pascard PAS-24
  (`RewardCredIs` family), adabasic ABA-28 (`REWARDING CONTEXT` + typed
  rewarding predicates), cardalog CLG-22 (reserved rewarding relation
  family, checked-route).
- **Bitwise word policies (P3)** — cabol CBL-34: `BYTESTRING-XOR/AND/OR`
  fail-closed equal-length policy spellings + width-honest
  `INTEGER-TO-BYTESTRING` (CC-0100 shape); legacy zero-extension spellings
  kept theorem-corpus-only.
- **Cross-lane unifications** — karda's Atom model (arith + cmp + fences
  on one record), pascard route composition rulings, adabasic shape
  walkers extended per merge (the cross-lane test surface).

## Gap census (recorded-limitation surface; the honest before/after)

`scripts/test/family/gap_census.py`: stage 0 = 7,873 bullets; final HEAD =
**7,882** (+9, all cardalog, attributed line-by-line to H-4's F-1
reconciliation notes in CU-083/129/133 LIMITATIONS — the census measures
*recorded* corpus LIMITATIONS, which the campaign deliberately did not
rewrite: the capability delta above is the shipped before/after, and the
516-row route re-verification is the corpus-side proof). Corpus
re-expression (updating the 770 artifacts' LIMITATIONS to the new
capability) is follow-on work outside this goal's additive-only law.

## H-4 consistency one-shot — verdicts folded in

- F-1: unit-level reconciliation notes appended to CU-083 / CU-129 /
  CU-133 LIMITATIONS (the T-31 CU-214 precedent class; splits ENDORSED,
  harmonization declined) — 44870ee94.
- F-2: cardalog CU-083 posture corrected to fail-open in corpus
  STATUS.md with H-4 provenance — 8e1f7dd9a.

## Recorded rulings and honest residuals (open items at close)

1. **Karda minting combinator — recorded-deferred (controller ruling
   2026-10-05).** The X-R WO's conditional second item: a minting
   parameter has no expressible policy leg on the locked surface;
   shipping it would be surface without semantics (KRD-17 posture
   ladder). Reviewer ACCEPTed the primary charter (rewarding) fully
   delivered and requested a controller ruling: **accepted as recorded**
   — direct the combinator in a future goal if a policy leg exists.
2. **GB no-new-goldens** — the bitwise lane validated against the
   existing goldens + value-level tests only; no new golden files
   (recorded scope note).
3. **CU-045 / CU-057 stale VERIFICATION baselines** — controller-side,
   predate the campaign; unchanged (corpus re-expression scope).
4. **N-1 VERIFICATION.md staleness** — divided: script-owned sections
   update mechanically; narrative sections ride corpus re-expression.
5. **N-2 empty-vector** — intentional posture, recorded as such.
6. **N-3 CU-128 karda fence flag** — open at close, recorded in the
   lane dossier.
7. **CU-134 unscored naming** — H-4 classified it unscored (naming-only,
   no semantic divergence); no action in scope.
8. **H-3 conventions --apply** — 118 padding / 76 separators / 103 dates
   censused (`h3-census.txt`); apply gated as a provenance decision
   (re-writing recorded corpus text is not additive-only) — user
   decision, open.
9. **102 route residuals** — first-error classes recorded in
   `sweep-qr-final-reverification.jsonl`; each is an honest
   capability gap (not a regression).

## Process record (incidents, all resolved with evidence)

- Four swallowed-staged-merge incidents (T-C, QR-cabol, QR-pascard, plus
  the midnight-session parallel commit) — provenance records 418143456,
  3c79d8ab2, ee4edbf3b; fix: path-limited commits only.
- Verdict-parser evolution (prose verdicts → heading anchor → bold
  line-start) — each fix commit-reasoned.
- Cache-masked installed-client failures (ox-h11, pc03, fl-w2) —
  forced-run demand codified in rulings; digest re-pins per test
  convention.
- Q-R stage-exit registers deferred (W3 dispatched directly) — recovered
  at the W3 exit with combined application + numbering rulings
  (23cf25885); recorded as a process gap in the status ledger.
- Register numbering collisions recorded honestly: two PAS-23 rows
  (I-P/D-P), two CLG-20 rows (IL/I-L) — controller notes at application;
  cite by title or lane.
- `_build-mre/` (129 MB) — agent-created isolated dune build root,
  disposable scratch, left in place during the campaign.

## Stage ledger

| Stage | Lanes | Merged | Reviews |
|-------|-------|--------|---------|
| W1 | 9 | f66e366c7, 1e7120d5c, 2c237a8d3, c1fdcb4a1, d3393b183, 1e9aeaa55, 04f989dff, 037217bbc, ac04a625e | 3A/5R→6/6 A r2 |
| W2 | 21 | 1eab2999a→3fc3c3473 (17 wave + 5 controller-resolved) | 11A/10R→10/10 A(+M-A r3) |
| Q-R | 5 | 1562d6ebe, e6f328697, 95d17a01c, 0b985d58d†, a948f1cb8† | 3A/2R→2/2 A r2 (+2 karda micro-fixes) |
| W3 | 6 | e93c8e8c7, 6ff714e86, 5d2846681, c799e21b9, 3a2fc2620, 18f0f2186 | 5A/1 REJECT→fix→R2 ACCEPT |

† mislabelled commits; provenance records 3c79d8ab2, ee4edbf3b.

Provider law held throughout: implementation GLM-5.3-Flash via workflow
`subagent_model`; reviews GLM-5.3 fresh-context; every workflow script
passed a pre-submission GLM-5.3 script-review gate.

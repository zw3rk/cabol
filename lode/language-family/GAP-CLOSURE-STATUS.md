# GAP-CLOSURE 2026-10-03 — living status

Authority: `GAP-CLOSURE-2026-10-03.goal` (§4: updated at every stage boundary).
Campaign dir: `gap-closure-2026-10-03/`. Reviews:
`lode/critical-review/gap-closure-<stage>/<lane>/`.

## Stage 0 — baseline (2026-10-03, HEAD 28895d532) — COMPLETE

Success criteria for the goal are the goal §0 items; this section pins the
starting numbers every later stage is measured against.

### Route sweep baseline (no-regression denominator)

`python3 scripts/test/family/route_sweep.py --out …/sweep-stage0-baseline.jsonl`
(durable replacement for the ad-hoc T-22/T-30 wave gates; H-1 deliverable —
committed, no 200-char diagnostic truncation):

- **770/770 HOLD, 0 IMPROVE, 0 REGRESS** — every recorded parse state in
  `coverage.jsonl` reproduces exactly at HEAD (618 accepted-pending-route
  rows still route-rejected; 152 pascard rows + 0 others parse clean;
  adabasic/cabol/karda/cardalog rows all route-prelock as recorded).
- Locked fixtures: all five sha256 pins match the campaign plan §5
  (`fixture-pins-stage0.txt`); all five routes still reject them (pre-lock
  surface at HEAD — HARNESS.md baseline unchanged).

### Gap census baseline (before/after denominator for the close report)

`python3 scripts/test/family/gap_census.py --json …/census-stage0.json`
(durable replacement for the 2026-10-02 ad-hoc census; same method — regex
classes over LIMITATIONS.md bullets, overlapping, frequency signal):

- 154 units, **7,873 bullets** (2026-10-02 GAP recorded 7,854 — the durable
  script also counts numbered-list bullets in cabol sections; delta +19,
  method difference recorded here once).
- Top classes (total hits): credential-identity-equality 391,
  output-datum-continuation 375, value-multi-asset 364,
  redeemer-payload-binding 318, non-spending-purposes 297,
  script-parameterization 222, mint-field-views 213, withdrawals-rewarding
  212, validity-upper-bound 122, list-traversal 122, reference-input-access
  122, strict-upper-infinite-fences 108, arithmetic-beyond-addsub 77, …
  (full table in `census-stage0.json`).

### Tooling shipped (H-1 items 1)

- `scripts/test/family/route_sweep.py` — the no-regression sweep + the
  future 618-row re-verification sweep (verdict classification
  HOLD/IMPROVE/REGRESS against `coverage.jsonl`; exit 1 on any REGRESS).
- `scripts/test/family/gap_census.py` — the gap census (re-run at close for
  the retired-class before/after evidence).

## Stage W1 (P0: value algebra ×5 + redeemer binding ×4) — COMPLETE 2026-10-03

**Authoring complete 2026-10-03: 9/9 lanes done, 0 blocked, every branch
verified (3–8 commits each; ACL audit clean across all nine diffs;
controller-repo status delta during the run = the controller's own
mid-run commits + a parallel midnight-session commit fc2a4c785, not
worker writes).** One escalation ruled on (R-P substrate tag combinator,
ACL amendment dwfq-a796225f-1, recorded in WO-RP). Lane reports:
`lanes/*-REPORT.md` on each branch. Notable cross-lane findings feeding
W2: three lanes recorded `src/backend/residual_sc_fragment` combinators
as ACL-blocked follow-ups (V-P leg composition, V-A CONTEXT mixing,
R-K/R-P bound integer compares) → new S-C substrate lane added to W2.

Review run `dwfrun-9006a697` (nine fresh-context GLM-5.3 reviewers)
dispatched after two gate passes (full gate: 4 findings; focused re-gate
of the ACL-amendment delta: 3 findings, incl. a run-blocking
nested-backtick syntax error — all applied). Merges proceed serially per
ACCEPT via `lane-merge.sh`.

H-3 census (committed `h3-census.txt`): 118 lane-id zero-padding
mismatches, 76 purpose-separator drifts, 103 date drifts, 3 stale
catalogue-map rows — apply is provenance-gated (see
`scripts/test/family/convention_normalize.py` header note).

| Lane | Mission | State |
|---|---|---|
| V-C | cabol CALL value catalogue | dispatched |
| V-P | pascard value/token predicates | dispatched |
| V-A | adabasic value predicates | dispatched |
| V-K | karda checked value views | dispatched |
| V-L | cardalog value relations | dispatched |
| R-P | pascard redeemer field binds | dispatched |
| R-A | adabasic SELECT CASE binds | dispatched |
| R-K | karda redeemer dispatch | dispatched |
| R-L | cardalog redeemer clause heads | dispatched |
| H-1 | sweep+census scripts (controller) | shipped at stage 0 |

## Later stages (queued)

**W2 (21 lanes: I-*, D-S, D-*, T-*, M-*, S-C) — dispatch right after the
W1 wave completes** (user directive 2026-10-03: "Dispatched right after W1
is done"): worktrees fork from the post-W1-merge HEAD so same-language
lanes stack; authoring script gated pre-dispatch. Then H-2 full sweep at
the W1/W2 boundaries; H-4 consistency one-shot and register/status exits at
stage boundaries. Q-R (route landing) merges after feature-lane forms
stabilize; final gate: 618-row re-verification sweep, gap re-census, close
report.

### W1 close-out record (2026-10-03)

- **All nine lanes merged**: va f66e366c7, ra 1e7120d5c, rk 2c237a8d3,
  vc c1fdcb4a1, vp d3393b183, vl 1e9aeaa55, rl 04f989dff, vp(+rp
  integration) 037217bbc, vk ac04a625e. R-P merged as an ancestor of the
  integrated vp merge; its PC-03 re-pin landed deliberately (e09c16cdf).
- Review trail: round-1 3 ACCEPT / 5 REVISE / 1 REJECT → revise round 6/6
  → round-2 6/6 ACCEPT; two merge-gate catches (V-K fl-w2 client+baseline,
  V-P×R-P type-level integration) fixed by gated Flash micro-lanes with
  focused reviews ACCEPT. Dossiers: lode/critical-review/gap-closure-w1/.
- Gates: every merge serial (build -j 1; failure-set test gate vs the
  confirmed 13-signature base record with flake discrimination; 5/5
  fixture pins; per-language sweep 154/154 HOLD). **Boundary sweep:
  770/770 HOLD, 0 IMPROVE, 0 REGRESS** (sweep-w1-boundary.jsonl) —
  additive-only holds corpus-wide.
- Register amendments applied verbatim to sections/*.md (0c8c3dc17).
- Process incidents, all resolved with evidence: ungated accidental
  V-A commit (tree-identity surgery), verdict-parser shapes (heading
  anchor), gate flake class (reg-c07 build-state; bisect-proven),
  c07/PC-03/OX-H11 pin recomputes, stash-pop misfire (tree reset, old
  stashes intact).

### W2 (21 lanes: I-*, D-S, D-*, T-*, M-*, S-C) — COMPLETE 2026-10-04

Dispatched from the W1-final HEAD (dwfrun-623550eb) per the user
directive ("right after W1 is done").

### W2 close-out record (2026-10-04)

- **All 21 lanes merged** (wave 1eab2999a→3fc3c3473): ik da il ml ip
  tp mp ia dp dk dl ta tk tl mk ds ma + PC-03 re-pin (6dba0d8d5) +
  cardalog register cleanup (c1a17c04b). Wave log: 17 lane merges —
  10 by the wave agent, 5 controller-resolved (tp, mp, ia, dk, tk), 2
  by dedicated merge agents under controller rulings (mk, and T-C's
  test reconstruction).
- Review trail: round-1 11 ACCEPT/10 REVISE → revise 10/10 → round-2
  9/10 ACCEPT + M-A's round-3 (LET-bind breach found by its own
  round-2 reviewer, fixed with a COMPUTE-only binding kind, focused
  re-review ACCEPT). Dossiers: lode/critical-review/gap-closure-w2/.
- Merge resolutions codified as recipes (a)-(h) through the wave;
  deepest unifications: karda's arith-left Atom model (mk) and
  pascard's Option-A refuse-located integration (mp).
- **Boundary: 770/770 HOLD, 0 REGRESS** (sweep-w2-boundary.jsonl);
  build green; census unchanged at 7,873 bullets (the census measures
  the recorded corpus LIMITATIONS, not shipped capability — the close
  re-census after Q-R + corpus re-expression is the true before/after).
- Registers: 21 proposals applied verbatim (996b18dc7); readiness and
  coverage docs updated.

### Q-R (route landing, 5 lanes) — COMPLETE 2026-10-04

The locked FC01 surface lands on the shipped base routes
per-language-additively. **Success criterion change by design**: these
lanes flip route states (expected IMPROVE on the target rows), so the
no-regression gate is not HOLD-only — it is the 618-row
accepted-pending-route re-verification sweep.

- **All five lanes merged**: qr-adabasic 1562d6ebe, qr-cardalog
  e6f328697, qr-karda 95d17a01c, QR-cabol 0b985d58d (mislabelled —
  record 3c79d8ab2, resolution 866c88f8e), QR-pascard a948f1cb8
  (mislabelled by the parallel midnight session — record ee4edbf3b;
  verified post-hoc).
- Review trail: round-1 3 ACCEPT (qr-adabasic, qr-cabol, qr-pascard) /
  2 REVISE (qr-cardalog: new failing test signature; qr-karda: three
  checker findings) → round-2 2/2 ACCEPT; qr-karda additionally took
  two gated Flash micro-fixes (NF1 decode-at-use, item-11) with focused
  re-reviews ACCEPT. Dossiers: `lode/critical-review/gap-closure-qr/`.
- Route landing per language (register rows applied at 23cf25885):
  cabol CBL-33 (parse route; `IS OMITTED` compile-gated by design),
  karda KRD-22 (check/compile/plan/audit-normalize), cardalog CLG-21
  (check accepts, `compile` still CLOG-LOCKED-ROUTE), adabasic ABA-27
  (parse route; DIM compile-gated on datum modules), pascard PAS-05
  amended (binding spellings parse).
- **618-row re-verification** (2dd36f6f8): 516 accepted-pending-route
  rows flipped to `accepted` (scripted coverage.jsonl update, QR note
  per row); 102 honest residuals kept their state with first-error
  classes recorded (`sweep-qr-final-reverification.jsonl`).
- Stage-exit registers were deferred when W3 dispatched directly off the
  Q-R merges (recorded here as a process gap); both stages' register
  rows were applied together at the W3 stage exit (23cf25885) with
  controller numbering rulings — Q-R rows take stage order (CBL-33,
  KRD-22, CLG-21, ABA-27, PAS-05), W3 rows follow (CBL-34/35 renumbered,
  KRD-23 as drafted, CLG-22, PAS-24; ABA-28 with the XR-adabasic merge).

### W3 (P3: X-R rewarding ×5 + G-B bitwise) — COMPLETE 2026-10-05

- **All six lanes merged**: gb-cabol e93c8e8c7, xr-cabol 6ff714e86,
  xr-pascard 5d2846681, xr-karda c799e21b9, xr-cardalog 3a2fc2620,
  xr-adabasic 18f0f2186. Every merge: build -j 1 green, 0 failing
  signatures vs the 13-signature base (xr-karda's one new signature
  `Midnight backend:251` discriminated as flake on the mandatory rerun),
  5/5 fixture pins, 154-row per-language sweep HOLD.
- Review trail: round-1 5 ACCEPT + 1 REJECT (xr-adabasic: missing
  shape-walker arms so the suite did not build + false gate claims).
  Fix round (Flash worker): the four a3a_core_expr_shape arms, exact
  {0,1} reward-tag membership (proven load-bearing by the round-2
  reviewer against the round-1 code), honest beyond-host-range bound
  message, explicit report withdrawals. Focused round-2 review (GLM-5.3,
  fresh context, script-gated dispatch) ACCEPT, zero new findings —
  dossier REVIEW-R2.md merged with the lane. Dossiers:
  `lode/critical-review/gap-closure-w3/`.
- Registers: applied with the Q-R rows in one pass (23cf25885 +
  befdbb280 for ABA-28) — numbering rulings recorded there (GB drafted
  CBL-33 → landed CBL-34; XR-cabol drafted CBL-34 → CBL-35; XR-karda
  KRD-23 as drafted once QR's KRD-22 landed; CLG-22, PAS-24, ABA-28 as
  drafted).
- **Controller ruling (karda minting, 2026-10-05)**: the X-R WO's
  conditional second item — the minting combinator — is **accepted as
  recorded-declined**. A minting parameter with no expressible policy leg
  on the locked surface would be surface without semantics (KRD-17
  posture ladder); the primary charter (rewarding) is fully delivered;
  the reviewer ACCEPTed with the ruling request. Direct the combinator
  in a future goal only if a policy leg exists.
- Capability: rewarding boundary live in all five languages; CC-0100
  bitwise policies live in cabol (fail-closed equal-length carrier).

### Remaining to goal close (P2/P3)

Final gate only: 770-row boundary sweep at close HEAD, close report
committed, readiness final update.

## Coverage-report notes (moved 2026-10-13)

These notes were appended by hand to the generated `FAMILY-CONTRACT-COVERAGE.md`, which `--check-generated` requires byte-equal to the generator output. They are moved here verbatim (heading level lowered).

### Gap-closure note (2026-10-03, W1 stage)

The gap-closure campaign superseded this file's I-3-style updates for its
own scope (goal §0): capability coverage now derives from the gap census
(`scripts/test/family/gap_census.py`, baseline
`gap-closure-2026-10-03/census-stage0.json`) versus the shipped stage
lanes. After W1: value/multi-asset reads and redeemer payload binding are
sanctioned+implemented in all five languages (register amendments in
`corpus-translation-2026-09-17/sections/*.md`); identity, output-datum,
fences, arithmetic follow in W2. The 770 corpus artifacts' parse states
are unchanged (770/770 HOLD at the boundary — the new forms are
additive-only; corpus re-expression is follow-on work).

### Gap-closure W2 note (2026-10-04)

After W2: identity (own-script credential equality, role-token reads),
output-datum/continuation reads, validity upper bounds with strict
fences and infinite-bound fail-closure, and mul/div/mod arithmetic are
sanctioned + implemented in the family languages (registers amended,
21 proposals applied). The corpus artifacts' parse states remain
unchanged (770/770 HOLD at the W2 boundary) — the new forms are
additive-only; corpus re-expression is follow-on work with Q-R.

### Gap-closure Q-R note (2026-10-04)

After Q-R: the locked FC01 surface is accepted on the shipped base
routes in all five languages (register rows CBL-33, KRD-22, CLG-21,
ABA-27, PAS-05-amended — applied 23cf25885). The 618-row
accepted-pending-route backlog is resolved: **516 rows flipped to
`accepted`** by the scripted coverage.jsonl update, 102 honest residuals
keep their recorded state with first-error classes
(`gap-closure-2026-10-03/sweep-qr-final-reverification.jsonl`, commit
2dd36f6f8). CardaLog remains `accepted-pending-route` for *lowering*
(CLOG-LOCKED-ROUTE on `compile`), and the compile-gated sub-forms
(cabol `IS OMITTED`, adabasic initialized DIM) are recorded as such in
their register rows.

### Gap-closure W3 note (2026-10-05)

After W3: the rewarding purpose boundary is sanctioned + implemented in
all five family languages (CBL-35, PAS-24, ABA-28, KRD-23, CLG-22) and
cabol carries fail-closed bitwise word policies (CBL-34) — registers
applied 23cf25885 + befdbb280. Per-merge sweeps held 154 rows per
language (0 REGRESS); the final 770-row boundary sweep at close HEAD is
the goal §0 no-regression gate. Karda's conditional minting combinator
is declined-with-record (no expressible policy leg on the locked surface
— KRD-17 posture ladder; controller ruling 2026-10-05, recorded in the
status ledger). Remaining honest residuals at close: 102 route residuals
(first-error classes recorded), cardalog lowering (CLOG-LOCKED-ROUTE),
compile-gated sub-forms as recorded in their register rows.

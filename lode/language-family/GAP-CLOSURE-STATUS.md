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

## Stage W1 (P0: value algebra ×5 + redeemer binding ×4) — IN FLIGHT

Lanes dispatched (worktrees `../cabol-<lane>-gap01`, branches
`family/<lane>-gap01`): V-C, V-P, V-A, V-K, V-L, R-P, R-A, R-K, R-L.
Work orders: `work-orders/`. H-1 remainder (T-30-style full matrix re-run)
runs at stage boundaries via the committed sweep script.

Authoring run `dwfrun-a796225f-d846-49a6-a225-1727ff6177a8` (GLM-5.3-Flash
workers, nine parallel lanes; both pre-submission script-review gates ran:
authoring REVISE→fixed (vacuous commit predicate + WO citations), review
REVISE→fixed (dossier-verification phase + mandatory-report law)).
`w1-review.dwf.ts` (GLM-5.3 reviewers) is gated and submission-ready;
`lane-merge.sh` is the controller serial merge gate. W2 (20 lanes:
I-*, D-S, D-*, T-*, M-*) work orders + authoring script are drafted and
committed; dispatch follows the W1 merge wave (worktrees fork from merged
HEAD so same-language lanes stack).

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

## Later stages (planned, not dispatched)

W2: I-* (own-script identity), D-* (output-datum/continuation + datum
products), T-* (validity upper bound/strict fences), M-* (arithmetic),
H-3/H-4. Q-R (route landing) merges after feature-lane forms stabilize.

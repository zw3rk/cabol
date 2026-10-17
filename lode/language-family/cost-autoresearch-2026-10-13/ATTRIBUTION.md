# Cost attribution at the O3 default

Measured 2026-10-17 on branch `family/cost-attribution` (merge
`fe1344a6d` of integration `e16c7d903`), compilers from
`_build/install/default/bin`, evaluator the fixed
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
Full JSON: `measure-o3.json` (201 rows: 84 accepting, 112 rejecting,
5 declared gaps, 0 errors), `campaign-o3-attr.json` (61 attributed
acceptors), `validate-o3.json`, `analysis-o3.json`, all in the lane
scratch (`cost-attribution-o3/`), with traces, maps, and logs.

## Method

`scripts/cost/attribute.py`: the cost tracer (default-off CEK step
and builtin observer) counts steps by kind per enclosing binding and
every builtin call with argument sizes; the pinned Plutus V3 model
costs the trace; `scripts/cost/regions.py` groups costs by
generated binding-name stacks (context/decode, datum decode,
signatory walk, validity check, value/mint, program logic, other);
totals are cross-checked against fixed pluc. Region groups are
DATA-SOURCE-rooted (prior lane report). New in this lane
(`0a70228ab`): binders carry optimizer numbering at every level
(`TX_INFO_29480`) while the map keeps the unrenamed stem
(`TX_INFO`), so an exact map miss falls back to the stem (exact
wins; per-scope `span_via` recorded). Before the fix the join
resolved 0 scopes at every level.

## Exactness at O3

All 11 re-validation rows (five locked fixtures on `vesting_claim`
plus the six prior-lane family pairs): outcome unit, pluc accept,
instrument-vs-pluc residuals 0/0. O1 builds of the same sources
reproduce the prior lane's O1 totals exactly (e.g. 58459223 /
56176786 / 54414490 / 55008134 / 55669950 CPU).

Locked fixtures at O3 (accept `vesting_claim`; reject
`vesting_unsigned` rejects by explicit check in all five):

| fixture | cpu O3 | mem O3 | cpu O1 | flat bytes | fee lovelace |
|---|---|---|---|---|---|
| cabol | 49323223 | 173002 | 58459223 | 1699 | 88558.42 |
| pascard | 46240786 | 161841 | 56176786 | 1610 | 83776.19 |
| adabasic | 44746157 | 156688 | 54414490 | 1451 | 76375.10 |
| karda | 45480036 | 159040 | 55008134 | 1515 | 79379.72 |
| cardalog | 46805950 | 166519 | 55669950 | 1659 | 86242.86 |

## Coverage: attributed vs unattributed per language

Binding-name regions account for 100% of cost at both levels
(residual 0 everywhere). Span coverage (scopes with ≥1 map span;
cost-weighted share of CPU under those scopes):

| language | O3 scopes | O3 cost share | O1 scopes | O1 cost share |
|---|---|---|---|---|
| cabol | 92/113 | 0.93 | 158/225 | 0.82 |
| pascard | 87/99 | 0.92 | 179/226 | 0.84 |
| adabasic | 84/101 | 0.45 | 150/221 | 0.82 |
| karda | 83/97 | 0.94 | 172/216 | 0.86 |
| cardalog | 103/112 | 0.94 | 171/217 | 0.92 |

Two systematic gaps. AdaBasic at O3 leaves 55% of cost span-less:
47% sits in the single anonymous context-root scope `ctx_0` (21.0M
CPU), which has no source name, plus `ep_pure_*` runtime helpers.
Karda's map mixes coordinate spaces under the fixture path: span
lines 100/102/109 (81.6% of cost) exceed the 15-line fixture and
coincide with the context library's `spendingValidatorApply`
(`src/karda/lib/PlutusV3.karda:96-116`), i.e. context/datum decode
mislabeled, not program code; line 4 (12.3%) is coordinate-ambiguous
(fixture signatory-`require` vs library comment) with context-root
deciders either way. No map at either level names the context
libraries in `sources`; `fc07-karda-port` emits no map at all
(binding names only). Span reads of other languages' hot lines stay
inside their fixture lengths.

## Region table (locked fixtures, CPU %)

| language | context | datum | signatory | validity | logic | other |
|---|---|---|---|---|---|---|
| cabol O3 (O1) | 49.7 (50.2) | 19.1 (14.4) | 0.0 (4.7) | 30.6 (30.7) | 0.0 | 0.7 |
| pascard O3 (O1) | 98.9 (99.9) | 0 | 0 | 0.4 (0) | 0 | 0.8 |
| adabasic O3 (O1) | 64.6 (65.0) | 0 | 34.1 (33.3) | 0.5 (0) | 0 (1.6) | 0.8 |
| karda O3 (O1) | 98.7 (99.9) | 0 | 0 | 0.5 (0) | 0 | 0.8 |
| cardalog O3 (O1) | 98.9 (99.9) | 0 | 0 | 0.4 (0) | 0 | 0.8 |

Hot span sites (share of fixture CPU): cabol `ref:47` 86% (CLAIM
paragraph), pascard `port:1` 92% (program header = context binding
site), adabasic `port:5` 42% (VALIDATOR Claim line; the rest is the
span-less root), karda lib-coordinate `109` 66% + `102` 13%
(decode), cardalog `port:10` 47% + `port:15` 40% (nested
`script_context` destructure levels of one claim head).

## Top cost centres across the family (O3)

Family totals (first accepting context each): cabol 313.3M / 9
cases, cardalog 318.7M / 14, karda 311.9M / 14, pascard 283.0M / 13,
adabasic 293.4M / 11. Family-wide top builtins by CPU: `sndPair`
44.2M, `equalsData` 18.1M, `fstPair` 4.7M, `sha2_256` 1.9M. Dearest
programs: `fc03-cabol-ref` 85.8M (datum 81% = 69.5M for the 5-key
datum list; karda/pascard do the same multisig for ~21M),
`fc05-adabasic-port` 62.0M, `fc05-pascard-vault` 56.4M,
`fc05-cardalog-dispatch` / `fc05-karda-port` 54.1M (dispatch premium
+28.2M over the 25.9M claim-only path),
`fc06-adabasic-port` refund 46.1M vs claim 35.8M. Cross-language
isomorphs cost identically to the unit (karda/pascard FC01 claim
24535051; all four FC00 ports 7745846), confirmed by direct pluc.
Signer slope at O3 (measured 1/2/3 signers): +2.92M CPU per extra
signer (adabasic), +3.29M (karda); adabasic's 1-signer walk is
15.3M, so ≈12.3M is fixed walk overhead. `chooseData` fires exactly
17 times on every locked vesting path (all five languages), paired
with 10–11 `unConstrData` (exact pair spend ≈1.85M/fixture).

## Plan candidates vs measurement; ranked hypotheses

Row 1 (O3 on mapped routes) is done by the landing this lane
measures. Row 2 (reuse a decoded field/tail) is confirmed: the
CardaLog claim head destructures the same context at four
line-sites (43.9M), Karda decodes at three (41.4M). Row 4 (branch
on the data-kind test) is confirmed: 17 `chooseData` on every
vesting path. Row 7 (decode once for all entry clauses) is
confirmed: the FC05 dispatch premium (+28.2M cardalog) matches the
known ≈19.6M clause-miss scale. Row 3 (hoist a forced builtin) is
marginal: the largest observed repeat is 6 identical `sndPair`
calls in one scope (≈0.85M). Row 6 (fold a repeated TxInfo tag
test) is unmeasurable here: no isolated repeat found in traces.
Row 8 (Z combinator) is dropped: family lists are 1–5 elements and
no combinator overhead isolates. Row 9 (`case`/`constr`/`dropList`)
is unmeasurable: needs evaluator/protocol proof. New from
measurement: the CABOL FC03 datum-list outlier, the AdaBasic
signatory fixed overhead, and validity-fence weight (cabol 30.6% /
15.1M against one time-range VALIDATE; cardalog-claim 34.2% /
11.5M). The FC06 refund-vs-claim gap (+10.2M pascard) is the
legitimate deadline fence, not a target.

Ranked hypotheses (`hypotheses.jsonl` in the lane scratch, loop.py
format; bounds are ceilings from the stated shares):

1. `cabol-fc03-datum-list` — 69.5M datum decode for the 5-key list;
   bound 64.8M (excess over the 21M karda family norm).
2. `cardalog-dispatch-decode-once` — +28.2M dispatch premium, four
   destructure sites; bound 28.2M.
3. `karda-validator-decode-once` — three decode passes over 41.4M
   lib-coordinate sites; bound 27.6M (2 redundant of 3, equal-pass
   assumption).
4. `adabasic-signatory-fixed` — 12.3M fixed walk overhead above the
   2.92M/element slope; bound 12.3M.
5. `validity-fence-share` (cabol, cardalog) — one shared range
   decode for the checks that re-read it; bound 7.5M (half the
   15.1M cabol validity share).
6. `kind-test-unwrap-pairs` (all five) — fuse the 17 `chooseData` +
   10–11 `unConstrData` pairs; bound 1.9M/fixture (exact pair
   spend).
7. `hoist-forced-builtin` — CSE the repeated identical builtin
   calls (≤6× observed); bound ≈0.9M/fixture.

Out-of-bounds for every experiment (no exceptions): no removed
check, no builtin fault in place of an explicit test, no dropped
check of unread data; the five fixture matrices stay one.

## Open points

- Karda map line numbers past the fixture length coincide with
  `PlutusV3.karda` lines but are labeled with the fixture path;
  the compiler should emit the library in `sources` (or real
  fixture lines). Until then, line-4-class readings stay
  coordinate-ambiguous (flagged per scope, never silently merged).
- AdaBasic's 47% span-less context root (`ctx_0`, 21.0M) has no
  finer signal than the binding-name region; sub-root attribution
  needs root-child spans or a rebuild.
- `fc07-karda-port` emits no source map (binding names only).
- Cold `dune build -j 1` exceeds the 25-min timeout on this host;
  its one surfaced error was the documented transient dune
  private-module alias flake (merge-untouched test file); the warm
  full rebuild is green (BUILD_EXIT=0).
- The `make test-cost-unit` gate passes 296/296 on rerun; its first
  run showed one transient failure (same flaky shape the prior lane
  recorded as environmental).

# Cost attribution at the O3 default

Measured 2026-10-17 on branch `family/cost-attribution` (merge
`fe1344a6d` of integration `e16c7d903`), compilers from
`_build/install/default/bin`, evaluator the fixed
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
Full JSON: `measure-o3.json` (201 rows: 84 accepting, 112 rejecting,
5 declared gaps, 0 errors), `campaign-o3-attr.json` (61 attributed
acceptors), `validate-o3.json`, `analysis-fix1.json`,
`fc03-walk.json`, all in the lane scratch (`attribution-fix1/`;
prior-lane inputs reused read-only from `cost-attribution-o3/`:
61 campaign traces, O3/O1 uplc + maps), with logs.

Corrections after round-1 review (R1–R5): `scripts/cost/regions.py`
accumulates the source-map name-index delta (was: absolute index);
`attribute_trace` aggregates every builtin call by name before any
ranking (was: top-10 individual calls); the scratch analysis keys
builtin CPU to the innermost scope `stack[0]` (was: `stack[-1]`);
O1 locked traces were re-run with the same tracer (the prior lane
kept no O1 traces). Region grouping is unchanged, so region CPU
splits below match the prior report; span joins, coverage, hot
sites, builtin ranking, root-floor labels, and all hypothesis
bounds are recomputed.

## Method

`scripts/cost/attribute.py`: the cost tracer (default-off CEK step
and builtin observer) counts steps by kind per enclosing binding and
every builtin call with argument sizes; the pinned Plutus V3 model
costs the trace; `scripts/cost/regions.py` groups costs by
generated binding-name stacks (context/decode, datum decode,
signatory walk, validity check, value/mint, program logic, other);
totals are cross-checked against fixed pluc. Region groups are
DATA-SOURCE-rooted (prior lane report). New in this lane: binders
carry optimizer numbering at every level (`TX_INFO_29480`) while
the map keeps the unrenamed stem (`TX_INFO`), so an exact map miss
falls back to the stem (exact wins; per-scope `span_via`
recorded). At O3 effectively every join resolves via the stem, not
exact: 112/98/100/96/111 stem vs 0 exact across the five locked
fixtures (one scope each has no map name at all).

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

## Coverage: three different things, kept apart

Accounting completeness: binding-name regions account for 100% of
cost at both levels (residual 0 everywhere). That is complete
cost accounting, not correct separation of decode, signature,
validity, and program logic.

Span coverage (scopes with ≥1 map span; cost-weighted CPU share
under those scopes, innermost-scope weights, corrected delta
decoding):

| language | O3 scopes | O3 cost share | O1 scopes | O1 cost share |
|---|---|---|---|---|
| cabol | 112/113 | 99.8052% | 224/225 | 99.9177% |
| pascard | 98/99 | 99.7922% | 225/226 | 99.9144% |
| adabasic | 100/101 | 99.7852% | 220/221 | 99.9116% |
| karda | 96/97 | 99.7887% | 215/216 | 99.9126% |
| cardalog | 111/112 | 99.7947% | 216/217 | 99.9136% |

The prior report's AdaBasic gap explanation is withdrawn as an
analysis defect: `ctx_0` does have a mapped span
(`family_vesting_claim.abas:5:2`), and the scope `ctx_0` itself is
directly charged only 627,012 CPU (432,000 steps + 195,012 keyed
builtins), not 21.0M. The 21.0M was span-less only because the
decoder discarded the negative name delta.

Semantic region coverage is coarser than either figure above.
Line granularity collapses whole programs: PasCard's single line 1
carries 46,144,686 CPU (99.8% of the fixture) and AdaBasic's line
5 carries 43,263,244 CPU (96.7%), so hot lines do not isolate
decode from logic there. Karda's map still mixes coordinate spaces
under the fixture path: span lines 100 (1,527,367 CPU), 102
(9,301,894) and 109 (23,537,579) exceed the 15-line fixture and coincide with the context
library's `spendingValidatorApply`
(`src/karda/lib/PlutusV3.karda:96-116`), i.e. context/datum decode
mislabeled, not program code; line 4 (11.0M) is
coordinate-ambiguous (fixture signatory-`require` vs library
comment) with context-root deciders either way. That provenance
ambiguity stays explicit. No map at either level names the
context libraries in `sources`; `fc07-karda-port` emits no map at
all (binding names only).

## Region table (locked fixtures, CPU %)

| language | context | datum | signatory | validity | logic | other |
|---|---|---|---|---|---|---|
| cabol O3 (O1) | 49.7 (50.2) | 19.1 (14.4) | 0.0 (4.7) | 30.6 (30.7) | 0.0 | 0.7 |
| pascard O3 (O1) | 98.9 (99.9) | 0 | 0 | 0.4 (0) | 0 | 0.8 |
| adabasic O3 (O1) | 64.6 (65.0) | 0 | 34.1 (33.3) | 0.5 (0) | 0 (1.6) | 0.8 |
| karda O3 (O1) | 98.7 (99.9) | 0 | 0 | 0.5 (0) | 0 | 0.8 |
| cardalog O3 (O1) | 98.9 (99.9) | 0 | 0 | 0.4 (0) | 0 | 0.8 |

Coarse attribution floors (unresolved sub-root cost, NOT measured
decode cost): the context-root decider `ctx_0` — bare opaque
stacks falling through to the program root — carries 45,712,686
CPU / 158,441 mem (98.9% / 97.9%) on PasCard, 44,903,936 /
155,340 (98.7% / 97.7%) on Karda, 46,277,850 / 163,119 (98.9% /
98.0%) on CardaLog, and 28,924,420 / 98,517 (64.6% / 62.9%) on
AdaBasic. Descendant contract work runs under that root; a
program-header span does not make all of it context decoding.
AdaBasic's `ep_pure_sig_done_*` (12,758,812 CPU / 43,764 mem, the
largest such decider) is the post-walk continuation built in
`src/adabasic/basic_ctx_decode.ml` (`with_signers`: `lambda
done_ (body xs_list)` runs after the `fix` shape walk), not an
exclusive signatory-walk phase; naming it does not measure
removable fixed walk overhead.

Hot span sites (share of fixture CPU, corrected joins): cabol
`family_vesting_claim.cabol:47` 43.4M (88.1%, CLAIM paragraph);
pascard line 1 46.1M (99.8%, whole one-line program — line
granularity, not a finding); adabasic line 5 43.3M (96.7%, same
line-granularity caveat); karda lib-coordinate `109` 23.5M +
`102` 9.3M + `100` 1.5M and ambiguous line 4 11.0M; cardalog
`15` 34.2M + `14` 7.3M + `11` 3.9M + `10` 1.4M (nested
`script_context` destructure levels of one claim head).

## Top cost centres across the family (O3)

Full aggregates over every executed call in the 61 campaign
traces (CPU total / calls). The prior report's centres
(`sndPair` 44.2M, `equalsData` 18.1M, …) were partial sums of
truncated individual-call lists; the ranking was wrong.

| builtin | CPU total | calls |
|---|---|---|
| tailList | 223,756,620 | 2,740 |
| ifThenElse | 137,572,641 | 1,809 |
| sndPair | 111,179,736 | 783 |
| headList | 81,320,700 | 978 |
| fstPair | 68,677,180 | 484 |
| nullList | 67,212,999 | 903 |
| equalsInteger | 33,231,455 | 635 |
| equalsData | 21,456,731 | 19 |
| unConstrData | 18,686,880 | 760 |
| chooseData | 14,533,750 | 154 |

List walking dominates: `tailList` + `headList` + `nullList` +
`ifThenElse` = 509.9M CPU family-wide. List-walk CPU per locked
fixture: cabol 14.6M (87/44/34/23),
pascard 14.7M (77/43/53/16), adabasic 15.0M (77/44/53/18),
karda 13.1M (77/43/32/17), cardalog 14.6M (81/43/32/32)
(ifThenElse/nullList/tailList/headList call counts). Deepest
single-scope walks: pascard `xtv_402_33397` 9 tails (+1 head, 2
nulls, 2 branches) 1.12M CPU; adabasic `ep_pure_int_61_33222` 8
tails (+1 head) 0.74M, `ep_pure_sig_done_93_33262` 7 tails 0.65M;
cabol/karda/cardalog ≤2 tails per scope on the locked path. Same
innermost scope does not prove the same list: the AdaBasic walk
is a `fix` loop, so one static site recurs through one scope;
argument sizes are null for list builtins, so list identity is
unresolved. These depths are walk cost at a program point (plan
row 2 evidence), not proven duplicate walks.

Family totals (first accepting context each): cabol 313.3M / 9
cases, cardalog 318.7M / 14, karda 311.9M / 14, pascard 283.0M /
13, adabasic 293.4M / 11. Dearest programs: `fc03-cabol-ref`
85.8M, `fc05-adabasic-port` 62.0M, `fc05-pascard-vault` 56.4M,
`fc05-cardalog-dispatch` / `fc05-karda-port` 54.1M,
`fc06-adabasic-port` refund 46.1M vs claim 35.8M. Cross-language
isomorphs cost identically to the unit (karda/pascard FC01 claim
24535051; all four FC00 ports 7745846), confirmed by direct pluc.
Signer probes at O3 (B = the accepted beneficiary, 28 bytes of
`b`; X = `VESTING_OTHER`, 28 bytes of `x`): adabasic signatory CPU
for 1 / 2 / 3 signers is 15,245,637 / 17,037,980 / 18,830,323 for
`[B]` / `[B,B]` / `[B,B,B]` and for `[B]` / `[B,X]` / `[B,X,X]`
(slope 1,792,343), and 15,245,637 / 18,166,521 / 21,087,405 for
`[B]` / `[X,B]` / `[X,X,B]`, the beneficiary last (slope 2,920,884,
fitted intercept 12,324,753) — the intercept moves with
signer position and includes the post-walk continuation, so it is
a fitted number, not measured removable fixed walk work. The
active lowering is `basic_ctx_decode.ml`, not
`transform_validate.ml`. `chooseData` fires exactly 17 times on
every locked vesting path (all five languages), paired with
10–11 `unConstrData`: combined builtin spend 1,850,255 CPU per
non-CABOL fixture, 1,874,843 for CABOL — a measured component,
not 17 proven removable pairs.

## Plan candidates vs measurement; ranked hypotheses

Row 1 (O3 on mapped routes) is done by the landing this lane
measures. Row 2 (reuse a decoded field/tail) is the live one: the
family walk totals above, the deep single-scope walks (9-tail
1.12M pascard, 8-tail 0.74M adabasic), and on the CABOL FC03
path the `WS_PRESENT_9885` scope (41 tails + 11 heads + 11
sndPairs + 12 branches = 6,737,333 CPU) plus `acc_9908`
(5,055,814) out of 25.0M walk+projection CPU on that path. Row 4
(branch on the data-kind test) is confirmed as a measured
component only (17 `chooseData` on every vesting path;
1.85–1.87M combined spend, not a saving). Row 5 (emit no
projection that nothing reads, where the check stays) is
unmeasurable from traces: the trace records calls, not value
uses, so no projection is proven unread; projection totals
(`fstPair` 68.7M / 484 calls, `sndPair` 111.2M / 783 calls
family-wide) are context, not a bound; no validation of unread
data is dropped on its account. Row 7 (decode once for all entry
clauses): the FC05 dispatch premium (+28.2M cardalog) is an
observed difference between non-equivalent paths (four-field
datum + Constr redeemer vs literal beneficiary/minimum/deadline),
not isolated dispatch overhead. Row 3 (hoist a forced builtin):
dropped — on each of the five locked vesting fixtures the largest
`(sndPair, innermost scope)` group has one call; across all 61
family traces the maximum is eleven (`fc03-cabol-ref` at
`WS_PRESENT_9885`, listed above), and eleven executions in one scope
do not prove identical arguments or removable projections (pair/list
argument identity stays unresolved; the withdrawn PasCard
six-identical-call premise and its 0.9M bound stay withdrawn); identical-arg
integer repeats on locked paths are ~0 (one 52,333-CPU group on
karda). Row 6 (fold a repeated TxInfo tag test) is unmeasurable
here: no isolated repeat found in traces. Row 8 (Z combinator)
is dropped: family lists are 1–5 elements and no combinator
overhead isolates. Row 9 (`case`/`constr`/`dropList`) is
unmeasurable: needs evaluator/protocol proof.

Ranked hypotheses (`hypotheses.jsonl` in the lane scratch,
loop.py format; every order carries the full restriction text):

1. `fc03-cabol-walk-reuse` — reuse the decoded authorized-list
   tail and hoist the repeated index arithmetic on the FC03 CABOL
   path (row 2). Measured: `WS_PRESENT_9885` 6,737,333 walk+proj
   CPU at one scope; 2,917,279 CPU of genuinely identical-arg
   integer repeats in 13 same-scope groups (e.g. `addInteger`
   0+1 ×9, `subtractInteger` 1−1 ×4, `equalsInteger` 0=0 ×5).
   The 64.8M cross-workload ceiling is withdrawn (CABOL reads
   five datum keys plus a threshold; the Karda comparator uses
   three fixed keys and threshold 2 — not the same workload).
   Bound: at most 2.9M CPU measured repeat-exclusive; 6.7M
   WS_PRESENT centre is labeled cost, not saving.
2. `kind-test-unwrap-pairs` (all five) — combined builtin spend
   1,850,255 / 1,874,843 CPU per fixture; bound 1.9M/fixture
   covers the component. Not 17 proven removable pairs; kind
   fusion must keep the explicit Data-kind guard (no builtin
   fault substitution).
3. `adabasic-signatory-fixed` — speculative pending isolation:
   intercept 12,324,753 is fitted, position-dependent, and
   includes the post-walk continuation; no saving ceiling is
   claimed until the fixed walk work is isolated. Constraints
   kept: no limit, no early exit.
4. `projection-row5-unmeasurable` — row 5 disposition record:
   no bound; unread projections unproven from traces.

Withdrawn/dropped, with arithmetic kept reproducible:
`cardalog-dispatch-decode-once` (54,063,123 − 25,895,661 =
28,167,462 reproduces, but the paths differ; ceiling and
repeated-decode finding withdrawn); `karda-validator-decode-once`
(corrected sites are unequal: 23.5M + 11.0M + 9.3M, not three
equal passes; 27.6M ceiling withdrawn); `validity-fence-share`
(cabol validity 15,069,823, half 7,534,911.5 reproduces, but no
repeated range decode is in evidence; half-share ceiling dropped
and not applied to CardaLog, whose claim validity bucket is its
own 11,510,335); `hoist-forced-builtin` (6 × 141,992 = 851,952
was display-selected calls on ten distinct args, not repeats;
dropped after the full-trace remeasure).

Out-of-bounds for every experiment (no exceptions; verbatim in
each order): "Do not remove a check, replace an explicit test
with a builtin fault, or drop a check of data the program does
not read; the five fixture matrices must stay one." Signatory
orders additionally keep no-limit/no-early-exit; kind-test
fusion keeps the explicit Data-kind guard.

## Open points

- Karda map line numbers past the fixture length coincide with
  `PlutusV3.karda` lines but are labeled with the fixture path;
  the compiler should emit the library in `sources` (or real
  fixture lines). Until then, line-4-class readings stay
  coordinate-ambiguous (flagged per scope, never silently merged).
- O3 joins resolve via stem almost everywhere (optimizer
  renames); exact-name joins are 0/113+ on locked O3 paths.
  Sub-root attribution still needs root-child spans or a
  rebuild: the `ctx_0` floors above are unresolved by
  construction.
- `fc07-karda-port` emits no source map (binding names only).
- Argument identity for pair/list builtins is unresolved in the
  trace (sizes null); identical-argument measurement is exact
  only for value-carrying integer args. Finer instrumentation
  (e.g. a value hash per call) would be needed to promote the
  same-shape exclusives (1.9–3.6M per locked fixture) into
  proven repeats.
- Cold `dune build -j 1` exceeds the 25-min timeout on this host;
  its one surfaced error was the documented transient dune
  private-module alias flake (merge-untouched test file); the warm
  full rebuild is green (BUILD_EXIT=0).
- The `make test-cost-unit` gate passes 296/296 on rerun; its first
  run showed one transient failure (same flaky shape the prior lane
  recorded as environmental).

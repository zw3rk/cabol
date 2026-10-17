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

## Repeated walks and decodes

Measured on branch `family/list-reuse`: trace/analyzer/docs
`4038a4137`/`78cf49841`/`90cb7e58e` (reviewed round 1, verdict
REVISE), corrected by `238b56596` (round-1 review R1-R4 fix) and
`317c557b6`/`cea787368` (round-2 review R3 fix: walk depth from
spine positions, same-position tail restarts). The
campaign analyzes the 61 ATTRIBUTION family programs (first accepting
context each) and the five locked fixtures (accept `vesting_claim`
plus rejecting `vesting_unsigned` each) with the identity-carrying
tracer over the same prior-lane `.uplc` artifacts, costing every
repeat with the pinned model through the same `builtin_cost` /
`step_cost` calls as `regions.py`. 71/71 exact: accepting rows keep
pluc residual 0/0; rejecting rows end `check:error term` on both
sides (pluc prints no total for a failing run). Full per-program
table: `campaign.json` (71 rows) and per-trace `reuse-*.json` in the
lane scratch (`list-reuse-fix2/`; byte-identical rollups to
`list-reuse-fix1/`, only walk depths/positions changed); the
committed analyzer is `scripts/cost/reuse.py`.

Identity notion (this supersedes the "argument identity unresolved"
open point below): each list/pair/Data builtin argument carries the
physical object number of its constant in the reference evaluator
(tails share spine cells through `tailList`, heads and pair
components share subvalues; `mkCons`/`unConstrData` allocate fresh
wrappers and fresh spines), a structural value hash, and spine/tail
numbers for lists. Two walks of one list share spine numbers;
equal-valued but separately built lists carry distinct spine numbers
with equal hashes. Unit tests on hand-built programs and the
round-1 review probes pin all behaviors
(`scripts/test/cost/test_reuse.py`).

A walk is one descent: same-spine calls (test then advance/read at
one position, including the head read after an advance) or advances
onto the tail of the tip; a rewind, a restart, or a repeated tail
operation at the same spine position opens a new descent (a second
`tailList` on one spine descends the same prefix again instead of
advancing). A descent's depth is its reached prefix depth from spine
positions — one per position beyond the start, including the result
position a tail operation reaches — not its executed tail-call
count. A call on a nonempty
spine is an exact repeat when the same (spine, op-class: empty /
head / tail) was already computed — spine identity is object
identity, so repeated operations on a shared nonempty suffix count
even when reached through a new prefix. The terminal empty spine is
one global object and establishes nothing by itself: a terminal
emptiness test is exact only when the same wrapper (constant object
id) is re-checked. A fresh-wrapper terminal over fresh ground is a
first visit (distinct empty lists stay distinct); a fresh-wrapper
terminal reached over explored chain ground is `ambiguous` (the
trace cannot establish provenance) and stays out of exact costs.
Branches and CEK scope steps carry no dependence information, so the
`ifThenElse` after an emptiness test and the force/apply steps of
scopes with repeat visits are labelled context/upper-bound
observations, never exact costs. Repeat cost is exact per call:
re-walked walk builtins, 2nd..nth `unConstrData` calls per Data
object, and `fstPair`/`sndPair` calls beyond the first per (builtin,
pair-hash). Distinct lists are head spines (no incoming tail link);
a re-descent into an explored chain counts toward that chain's head.

Locked fixtures (CPU; repeat = exact walk builtins + repeated
decodes + re-projections; scope steps are 0 everywhere by
construction):

| fixture | total | walk | scope steps | decode | reproject | repeat | % |
|---|---|---|---|---|---|---|---|
| cabol accept | 49,323,223 | 488,696 | 0 | 24,588 | 141,992 | 655,276 | 1.3 |
| cabol reject | 48,473,267 | 487,209 | 0 | 24,588 | 141,992 | 653,789 | 1.3 |
| pascard accept | 46,240,786 | 1,714,923 | 0 | 0 | 0 | 1,714,923 | 3.7 |
| pascard reject | 32,773,583 | 979,956 | 0 | 0 | 0 | 979,956 | 3.0 |
| adabasic accept | 44,746,157 | 1,872,506 | 0 | 0 | 0 | 1,872,506 | 4.2 |
| adabasic reject | 45,082,416 | 1,954,169 | 0 | 0 | 0 | 1,954,169 | 4.3 |
| karda accept | 45,480,036 | 0 | 0 | 0 | 0 | 0 | 0.0 |
| karda reject | 34,282,196 | 0 | 0 | 0 | 0 | 0 | 0.0 |
| cardalog accept | 46,805,950 | 0 | 0 | 0 | 0 | 0 | 0.0 |
| cardalog reject | 35,049,890 | 0 | 0 | 0 | 0 | 0 | 0.0 |

The locked Karda/CardaLog walk claims are withdrawn: every
emptiness check there tests a distinct fresh wrapper on the global
empty spine (Karda wrapper 102 at index 250; CardaLog wrappers
101/102 at 257/267), so no identified chain is re-checked and the
two vesting re-check orders are withdrawn with them. Named repeats
on the surviving locked paths: AdaBasic re-descends its 16-deep
TxInfo shape chain per purpose (8 tails with no tests at
`ep_pure_int_61_33222`, 7 tails at `ep_pure_sig_done_93_33262`, 2
tails at `ep_pure_hd_17_33115` plus singles and one null/head
re-read pair on explored spine 90; the newly decoded empty
field-list check at index 232 is ambiguous and excluded); PasCard
length-proves its 24-deep context chain once (`check_list_len`, 8
tails at `xtv_402_33397`) then re-descends 7 tails with no tests in
the signatory membership walk (`signatories_member` at
`sgfd_173_33433`, plus 6 single-tail re-advances); CABOL re-reads
heads and re-advances tails on explored chains (6 re-read builtins
at `v3_maybeDatum`/`v3_dt_field`/`lst`/`ta_bound` scopes plus one
double-decoded Data value; its 16-deep TxInfo walk runs once). The
Karda/CardaLog rejecting contexts reject by explicit check before
any walk (0 repeat cost).

Family campaign (first accepting context each; walk-side is now
exact builtins only, scope steps excluded everywhere):

| language | programs | total CPU | repeat CPU | walk-side | decode-side |
|---|---|---|---|---|---|
| cabol | 9 | 313,281,368 | 5,573,136 | 1,766,384 | 3,806,752 |
| cardalog | 14 | 286,152,508 | 16,548,460 | 2,176,186 | 14,372,274 |
| karda | 14 | 279,339,197 | 17,420,902 | 4,375,344 | 13,045,558 |
| pascard | 13 | 248,108,997 | 15,134,799 | 3,891,109 | 11,243,690 |
| adabasic | 11 | 266,061,679 | 23,842,518 | 4,637,562 | 19,204,956 |

Dearest repeat programs (total CPU / exact repeat CPU):
`fc06-adabasic-port` htlc_family_claim 35.8M / 4.8M (one Data object
decoded 10x, pairs re-projected),
`fc05-adabasic-port` vault_family_cancel 34.6M / 4.5M (same decode
shape, 8 repeated decodes),
`fc01-cardalog-claim` and `-port` (byte-identical programs)
vesting_at_deadline 33.6M / 3.7M program-wide, of which 3,128,778
is the decode/reprojection subtotal that bounds the decode action
(one Data decoded 7x; the 571,641 CPU validity-list re-descent is a
separate walk site),
`fc03-cabol-ref` cabol_multisig 85.8M / 2.9M (five authorized chains
length-counted once each to depth 2 at `acc_9908`, then searched
again by the membership walk at `item_36_9905` — four full
re-descents plus one immediate head match — plus two records
decoded 6x each at `WS_PRESENT_9885`),
`fc06-cardalog-dispatch`, `fc06-karda-port`, `fc06-pascard-port`
htlc_family_claim ~25.3M / 2.8M each (one Data decoded 7x, no walk
repeats),
`fc03-karda-port` multisig_two 21.0M / 1.9M (fused-fields chain
re-descended 8 tails plus membership-loop head/tail re-reads).
Decode-side repeats carry most repeat cost in all five languages
(68-87% of each language's exact repeat CPU). The shared
decode emitter is `Fragment.with_datum_field`
(`src/backend/residual_sc_fragment.ml:2506`), called once per
accessed field from the per-language residual lowerings, which
re-decodes ctx to si to maybe to datum from `"ctx"` for every index;
the reuse shape (`guard_spending_datum_constr` +
`with_datum_field_in_decoded`, same file) already exists and is used
at a few sites (e.g. `src/karda/fc05_live_core.ml:542,547`). The
FC03 double descent comes from the CPS contains lowering
(`cond_contains_walker`, `src/cps/transform_expr.ml:2363`, whose
`PListLength` null check codegens to a full length-counting walk
via `List_helpers.generate_list_length`,
`src/uplc/list_helpers.ml:99` dispatched at
`src/uplc/codegen_textual.ml:349-353`).

Ranked hypotheses (`hypotheses.jsonl` in the lane scratch,
`list-reuse-fix2/`, loop.py format, every order carrying the full
restriction text exactly once), merged with the still-valid
attribution-fix1 records (kept verbatim; the withdrawn
Karda/CardaLog re-check orders are gone, not relabelled; the
`fc03-cabol-walk-reuse` order names the corrected 11 re-walked tails
plus 4 nonempty null tests for its 1,196,025 walk component):

1. `adabasic-decode-reuse` — bound at most 4.8M CPU on
   fc06-adabasic-port (221,292 repeated decodes + 4,543,065
   re-projections = 4,764,357).
2. `cardalog-decode-reuse` — at most 3.2M on fc01-cardalog-claim
   (decode/reprojection subtotal 3,128,778 = 147,528 + 2,981,250;
   the 571,641 walk component belongs to another site).
3. `fc03-cabol-walk-reuse` (updated: direct identity measurement
   supersedes the 2.9M integer-proxy bound) — at most 2.9M on
   fc03-cabol-ref (1,196,025 walk + 245,880 decode + 1,419,920
   reproject = 2,861,825).
4. `karda-decode-reuse` — at most 2.9M on fc06-karda-port
   (147,528 + 2,697,460 = 2,844,988, decode-only).
5. `pascard-decode-reuse` — at most 2.9M on fc06-pascard-port
   (147,528 + 2,697,460 = 2,844,988, decode-only).
6. `kind-test-unwrap-pairs` (kept) — 1.9M/fixture component ceiling
   (17 `chooseData` + 11 `unConstrData` = 1,874,843 on locked CABOL);
   10 distinct decoded Data objects, so 24,588 CPU overlaps the new
   repeated-decode component: the new bounds are not additive with
   this ceiling.
7. `adabasic-vesting-redescent` — at most 1.9M on locked-fc01-adabasic
   (1,872,506 exact; reject context 1,954,169 reported, not bounded).
8. `pascard-vesting-redescent` — at most 1.8M on locked-fc01-pascard
   (1,714,923 exact walk tails).
9. `cabol-vesting-reread` — at most 0.7M on locked-fc01-cabol
   (488,696 + 24,588 + 141,992 = 655,276 exact).
10. `adabasic-signatory-fixed` (kept, speculative, no ceiling).
11. `projection-row5-unmeasurable` (kept disposition, no bound).

What remains unmeasured: all CEK steps (force/apply/var/lam/delay/
const) aggregate per scope and cannot be split across visits, so no
scope steps enter any exact cost or bound (reported per scope in
every `reuse-*.json` as `context_force_apply_cpu`, excluded from
all bounds); pair re-projection groups are an upper bound (they
include independently built equal-valued pairs); per-visit step costs
inside loop scopes are not isolated; ambiguous fresh-wrapper
terminals over explored ground are reported per call in
`terminal_context` and excluded; the `in_decoded` reuse shape is
cited as existing but its saving is not measured here.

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

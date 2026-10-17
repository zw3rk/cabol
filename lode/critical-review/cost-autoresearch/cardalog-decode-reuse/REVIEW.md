verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1, independent review of author muse's `cardalog-decode-reuse`
experiment. Reviewed exactly `git diff b8c0dec22..426dfc27d`, comprising
`src/cardalog/fc06_dispatch_family.ml` and
`src/cardalog/residual_sc_narrowing.ml`, plus the unchanged helper code
needed to establish their behavior. HEAD was
`426dfc27d351345f27f3e173fa6215b1d492eb97`, branch
`family/cost-exp/cardalog-decode-reuse`; the checkout began clean.

The cost saving reproduces, but the change violates the strict retained-check
rule in two ways. Fresh paired probes have **0 verdict flips and 8 rejection-kind
differences**. Matrix equality cannot establish retention of a redundant test
or failure ordering on untested dual-invalid inputs.

Evidence directory, abbreviated **P** throughout:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-cardalog-probes/`.
`results.json` records the supplied artifact paths and SHA-256 hashes, argument
hashes and outcomes. Every argument, evaluator stdout/stderr, accepting trace,
predicate trace and cost attribution is retained there. `evidence_summary.json`
contains the artifact census, compact predicate evidence and stored-matrix checks.

**F1 — All affected field reads lose the explicit Maybe Nothing test.**

Locations: `src/cardalog/residual_sc_narrowing.ml:1733`;
`src/cardalog/fc06_dispatch_family.ml:556`, `:561`, `:593`, `:598`.
Baseline predicate: `src/backend/residual_sc_fragment.ml:2591`, `:2626`.
Replacement scope: `src/backend/residual_sc_fragment.ml:2772`;
replacement projection: `src/backend/residual_sc_fragment.ml:2823`.

Each original `with_datum_field` unwraps the Spending datum's Maybe,
extracts its tag, compares it with `P.Maybe.nothing_tag` (1), and branches
to an explicit error when equal. Each new `with_datum_field_in_decoded`
only walks the shared datum fields and applies the same `UnBData` or
`UnIData` unwrap. The shared envelope compares this Maybe's tag with
`P.Maybe.just_tag` (0); it never performs the Nothing comparison.
Those are different tests, even after a successful Just test. Ruling 28
expressly disallows deleting the latter as logically redundant.

Fresh trace evidence (indices are zero-based builtin-call indices):

| Accepting path | Baseline Maybe tag == 1 indices | Changed | Shared Maybe Data hash |
|---|---|---|---|
| FC01 claim/port, both vesting seeds | 90, 109 | absent | `c367bb2e728f8a195b646234db62d217` |
| FC06 dispatch Claim | 100, 120 | absent | `c82e49060788002a47765b0d6b421d91` |
| FC06 dispatch Refund | 101, 120 | absent | `c82e49060788002a47765b0d6b421d91` |
| FC07 gift | 89 | absent | `7a8ab31c2abed649ce097e3f9c4aa0db` |

The baseline comparisons have operands **0,1**. The changed comparison at
index 61 has operands **0,0**, on the same wrapper. The preceding
`UnConstrData` operand hashes establish this provenance alongside the source
path `ScriptContext.fields[2].fields[1]`; equal integer results alone would
not establish it. The two vesting programs are byte-identical on each side,
and both accepting contexts have the same trace totals.

Emitted-code confirmation, with original line numbers preserved in P's
`*.decoded.uplc.txt` files: baseline vesting lines 25 and 27, baseline FC06
Claim lines 29 and 31, Refund lines 51 and 53, and baseline gift line 25
compare `datum_bind_maybe_pair`'s tag with 1 and branch to `(error)`.
Changed programs contain no such Maybe comparison; their shared Just tests
are at vesting/gift line 22 and FC06 line 23. Raw identifiers are preserved
in the supplied UPLC and raw traces; only `a4g_` identifier spelling is
decoded in these convenience copies.

This is a dropped explicit predicate, not an observed acceptance vulnerability
or a direct replacement by a partial builtin. It exactly explains the
controller's two fewer `fstPair`/`equalsInteger`/`ifThenElse` triples per
two-field path and one fewer per gift path. Unlike the sibling PasCard
experiment, **both** FC06 arms lose these tests here.

Required change: retain an explicit `Maybe tag == Nothing` equality and
reject branch on each affected execution path, after the envelope and before
the first bound datum field. The same wrapper/tag and test result may be
shared with later fields: ruling 28 allows an equal value already tested on
the same path. For FC06, put it inside each selected arm, after dispatch;
do not introduce this field-reader test on unknown/malformed redeemer paths
that never reached a field read. For residual narrowing, emit it only when
there are bound fields. Preserve the field-read order and existing rejection
sites/spans. Keeping the original `with_datum_field` calls is a conservative
alternative. Confirm the integer-1 predicate in emitted UPLC and remeasure.

**F2 — FC06 now validates TxInfo before rejecting the datum envelope.**

Location: `src/cardalog/fc06_dispatch_family.ml:545`, `:550`.
Baseline outer guard: `b8c0dec22:src/cardalog/fc06_dispatch_family.ml:635`.
The old `guard_spending_datum_constr` wrapped the entire context decoder.
The new datum scope is inside its callback. `with_decoded_context` unwraps
and validates ScriptContext and TxInfo before invoking that callback
(`src/backend/residual_sc_fragment.ml:1430`, `:1453`, `:1459`).

- Baseline: Spending purpose gate -> Maybe/datum envelope -> full
  ScriptContext/TxInfo decoder -> redeemer dispatch -> selected field reads.
- Changed: Spending purpose gate -> full ScriptContext/TxInfo decoder ->
  Maybe/datum envelope -> redeemer dispatch -> selected field reads.

Executed on **each** of `htlc_family_claim` and `htlc_family_refund`:

| Dual-invalid input | Baseline rejection | Changed rejection |
|---|---|---|
| datum `I 0`; TxInfo tag 99 | `unConstrData` evaluator fault | explicit error term |
| datum `I 0`; TxInfo has 17 fields | `unConstrData` evaluator fault | explicit error term |
| datum tag 99; TxInfo `I 0` | explicit error term | `unConstrData` evaluator fault |
| Maybe Nothing; TxInfo `I 0` | explicit error term | `unConstrData` evaluator fault |

These eight differences are fixed-pluc results. The latter two preempt an
explicit baseline rejection with an earlier builtin fault. No accept/reject
flip is needed to violate the order. The saved stderr distinguishes
`Encountered error term` from `Type mismatch: unConstrData() failed: empty Data`.

Even with a valid TxInfo, datum tag 1 now decodes a record that baseline
never decoded on that path. For each FC06 seed, fresh rejecting traces show
**153 -> 292 CEK steps**, **36 -> 72 builtin calls**, and **6 -> 7
UnConstrData calls**. The added record is the original seed's TxInfo:
hash `9efa0e6038af0921d6cfe7eeaf6f84c2` for Claim and
`8e0c0da8f54ec0a422baf1a86d2c2062` for Refund. Trace-cost-model totals rise
from **5,387,287 CPU / 16,204 memory** to **10,586,732 CPU / 31,070 memory**:
**+5,199,445 CPU and +14,866 memory** before the same explicit rejection.
These rejecting-path cost totals come from the tracer/model, not a claimed
pluc cost cross-check on failure; the fixed evaluator establishes the kinds.
See `trace.fc06-cardalog-dispatch.*.datum_tag_1.*.json` and
`evidence_summary.json` in P.

This ordering defect is specific to FC06. Baseline residual narrowing already
wrapped its datum envelope with `with_decoded_context`
(`b8c0dec22:src/cardalog/residual_sc_narrowing.ml:1763`), and its new nesting
at `:1762` preserves that order. Its saved dual-invalid probes agree.

Required change: restore **purpose -> full Maybe/datum envelope -> full
context/TxInfo decode -> dispatch**, including the original purpose guard's
site/reject provenance. A bounded repair is to restore the original outer
`guard_spending_datum_constr` and retain the inner owned scope for reuse.
Give that inner scope a distinct stable site, e.g. `fc06_datum_reuse`, so
it does not collide with the outer guard's `fc06_datum_constr` evidence.
Alternatively retain/bind the validated datum before entering the context
decoder. Leave field unwraps in the selected arm. Correct the comment at
`:537`, which currently implies unchanged envelope behavior without noting
the changed failure order.

Exact revision list:

1. Restore the Nothing equality/rejection described in F1 for FC01 claim/port,
   both FC06 dispatch arms and FC07, without hoisting arm-only work.
2. Restore the FC06 envelope-before-context/TxInfo order and distinct evidence
   sites described in F2. Preserve the original outer purpose-guard provenance.
3. Verify the revised emitted predicates and all saved paired probes, especially
   the eight kind differences and early-envelope decode trace, then remeasure
   affected cost rows and compare the existing matrices. Do not relax the rule
   or add leaf-kind checks for unread fields.

Probe table:

**419 paired rows, 838 fresh fixed-pluc executions; 0 verdict flips,
8 rejection-kind differences, 0 setup/tool errors.** The four changed programs
and all seven manifest accepting program/context pairs were evaluated. FC01
claim and port each have 59 mutations for each of `vesting_claim` and
`vesting_at_deadline`; FC06 has 63 per arm; gift has 57. Ten additional
fixed-pluc evaluations cross-check the accepting trace costs.

`A` = accept; `C` = explicit error-term rejection (`check`); `E` = builtin
evaluation/type fault (`evaluator`). Each cell is baseline/changed.
`V` combines the four FC01 program/context pairs only after asserting their
outcomes agree per mutation; `HC` and `HR` are FC06's Claim and Refund seeds;
`G` is gift. `—` means that field/shorter length does not exist in that record.
The uncollapsed outcomes, exact arguments, diagnostics and hashes are in P.

| Mutation | V B/C | HC B/C | HR B/C | G B/C |
|---|---|---|---|---|
| accepting | A/A | A/A | A/A | A/A |
| datum_tag_1 | C/C | C/C | C/C | C/C |
| datum_tag_7 | C/C | C/C | C/C | C/C |
| datum_short_0 | E/E | E/E | E/E | E/E |
| datum_short_1 | E/E | E/E | E/E | — |
| datum_long_integer | C/C | C/C | C/C | C/C |
| datum_long_map | C/C | C/C | C/C | C/C |
| datum_kind_integer | E/E | E/E | E/E | E/E |
| redeemer_kind_integer | A/A | E/E | E/E | A/A |
| datum_kind_bytes | E/E | E/E | E/E | E/E |
| redeemer_kind_bytes | A/A | E/E | E/E | A/A |
| datum_kind_list | E/E | E/E | E/E | E/E |
| redeemer_kind_list | A/A | E/E | E/E | A/A |
| datum_kind_map | E/E | E/E | E/E | E/E |
| redeemer_kind_map | A/A | E/E | E/E | A/A |
| datum_field_0_wrong_kind | E/E | A/A | E/E | E/E |
| datum_field_1_wrong_kind | E/E | E/E | A/A | — |
| maybe_nothing | C/C | C/C | C/C | C/C |
| maybe_nothing_extra | C/C | C/C | C/C | C/C |
| maybe_tag_2 | C/C | C/C | C/C | C/C |
| maybe_just_empty | E/E | E/E | E/E | E/E |
| maybe_just_long | C/C | C/C | C/C | C/C |
| maybe_integer | E/E | E/E | E/E | E/E |
| redeemer_claim_empty | A/A | E/E | E/E | A/A |
| redeemer_claim_integer | A/A | E/E | E/E | A/A |
| redeemer_claim_long | A/A | C/C | C/C | A/A |
| redeemer_refund_empty | A/A | C/C | A/A | A/A |
| redeemer_refund_long | A/A | C/C | C/C | A/A |
| redeemer_unknown | A/A | C/C | C/C | A/A |
| purpose_minting | C/C | C/C | C/C | C/C |
| purpose_rewarding | C/C | C/C | C/C | C/C |
| purpose_certifying | C/C | C/C | C/C | C/C |
| purpose_voting | C/C | C/C | C/C | C/C |
| purpose_proposing | C/C | C/C | C/C | C/C |
| context_wrong_tag | C/C | C/C | C/C | C/C |
| context_short | E/E | E/E | E/E | E/E |
| context_long | C/C | C/C | C/C | C/C |
| context_integer | E/E | E/E | E/E | E/E |
| txinfo_wrong_tag | C/C | C/C | C/C | C/C |
| txinfo_short | E/E | E/E | E/E | E/E |
| txinfo_long | C/C | C/C | C/C | C/C |
| txinfo_integer | E/E | E/E | E/E | E/E |
| scriptinfo_wrong_tag | C/C | C/C | C/C | C/C |
| scriptinfo_short | E/E | E/E | E/E | E/E |
| scriptinfo_long | C/C | C/C | C/C | C/C |
| scriptinfo_integer | E/E | E/E | E/E | E/E |
| reference_wrong_tag | A/A | A/A | A/A | A/A |
| reference_short | A/A | A/A | A/A | A/A |
| reference_long | A/A | A/A | A/A | A/A |
| reference_integer | A/A | A/A | A/A | A/A |
| signatories_integer | E/E | E/E | E/E | E/E |
| signatories_empty | C/C | C/C | C/C | C/C |
| valid_range_integer | E/E | A/A | E/E | A/A |
| outputs_integer | A/A | A/A | A/A | A/A |
| datum_integer_and_txinfo_bad_tag | C/C | **E/C** | **E/C** | C/C |
| datum_integer_and_txinfo_long | C/C | **E/C** | **E/C** | C/C |
| datum_bad_tag_and_txinfo_integer | E/E | **C/E** | **C/E** | E/E |
| maybe_nothing_and_txinfo_integer | E/E | **C/E** | **C/E** | E/E |
| datum_bad_tag_and_redeemer_integer | C/C | C/C | C/C | C/C |
| datum_short_2 | — | E/E | E/E | — |
| datum_short_3 | — | E/E | E/E | — |
| datum_field_2_wrong_kind | — | E/E | A/A | — |
| datum_field_3_wrong_kind | — | A/A | E/E | — |


Unread-data probes are intentional. FC06 Claim still accepts wrong kinds in
seller/deadline (0/3), and Refund still accepts wrong kinds in buyer/hashlock
(1/2), exactly as baseline. All four fields remain covered by the exact
datum-envelope arity check. FC01/gift ignore the redeemer in both versions,
so their malformed redeemer rows accept. Malformed spent-reference children
and raw outputs also accept on both sides; this review does not invent a
baseline leaf-validation requirement. `redeemer_refund_empty` on the Claim
seed selects Refund and fails its seller-signature check. Short field lists
already fault in baseline: a fixed tail walk can fault before the terminal
emptiness test. The new helper retains the datum head during the Just-list
walk, but does not decode that datum before the exact Just check; an empty
Just remains an evaluator rejection rather than a removed explicit test.

What I checked:

**Checks, values and control flow.** Read both exact source versions, the
unchanged decoder/projection helpers, finalized purpose gate and emitted UPLC.
A separate read-only source examination corroborated F1/F2 and the hygiene
inspection. Sibling dossiers were consulted for method; conclusions and
counterexamples above were checked against this experiment's own artifacts.

| Baseline test/value | Changed coverage on the same value/path |
|---|---|
| Spending ScriptInfo tag 1 and exact arity 2 | Retained by `src/backend/purpose_gate.ml:52`; dominates every entry. All five other purposes reject before the body. |
| ScriptContext tag 0, exact arity 3, and unwrap | Retained by `with_decoded_context` at `residual_sc_fragment.ml:1459`. Residual order unchanged; FC06 reordered (F2). |
| TxInfo tag 0, exact arity 16, and unwrap | Retained at `:1430`, including tails through unread fields. FC06 now runs it too early (F2). |
| Maybe Just tag 0, exact arity 1, and unwrap | Retained by the shared scope at `:2767`, `:2772`, on `ScriptInfo.fields[1]`. |
| Datum tag 0, exact arity 2/4/1, and unwrap | Retained at `:2745`, `:2750`, for vesting/HTLC/gift respectively, before any leaf unwrap. |
| Maybe Nothing tag 1 before each bound datum field | **Absent** on all affected field-read paths (F1). Just==0 is not an equal predicate. |
| Each selected datum field's kind unwrap | Same `UnBData`/`UnIData`, field index and order at `:2854`; immutable shared fields are equal to the original projections. |
| HTLC redeemer constructor tags 0/1 and exact arities 1/0 | Unchanged `dispatch_redeemer_constr_in_context` at `:1527`; rejects unknown/malformed action before selected-arm reads. |
| Claim preimage unwrap, signer checks, SHA-256 and digest equality | Unchanged helpers and nesting after buyer/hashlock fields at `fc06_dispatch_family.ml:566`, `:573`, `:581`. |
| Refund seller/deadline unwraps, signer and strictly-after validity | Unchanged helpers and nesting at `fc06_dispatch_family.ml:593`, `:603`, `:612`. |
| Vesting beneficiary/deadline and at-or-after validity; gift beneficiary membership | Same leaf binding order and unchanged business core at `residual_sc_narrowing.ml:1588`; gift has no validity decode. |

The removed structural decodes are of the same Context/ScriptInfo/Maybe/datum
values already decoded on successful paths. The field indices and raw Data
origins are unchanged. All datum-field bindings are inside the owned scope
that supplies their shared field list; FC06's dispatch remains lazy and its
unselected arm does not unwrap fields. The general narrowing's `p_datum=None`
case still bypasses the datum scope. Non-Spending gates remain the same;
the parser/narrowing constraints are unchanged. The measured standalone FC06
claim/refund and all other measured CardaLog programs are byte-identical.

`nullList` counts are unchanged on every accepting path. The same exact-arity
terminal suffixes are tested after 1 Maybe field and the same 2/4/1 datum
fields, not merely some unrelated empty list. The existing shared Context and
TxInfo exact-arity helpers still traverse 3 and 16 fields. The sole removed
tag/equality predicates are F1's Nothing tests; none of the removed repeated
unwraps conceals a distinct Data value. Interval/bound/extended-constructor
checks, integer `chooseData` kind discrimination, boolean closure checks,
signatory list bounds/membership, integer/byte comparisons and hash operations
remain in the unchanged business helpers. Fresh builtin totals preserve
their calls: `chooseData` stays one on vesting and Refund, zero on Claim/gift;
`UnBData`, `UnIData`, `UnListData`, byte equality and SHA-256 counts do not
change. No other dropped check, direct explicit-test-to-fault substitution,
new rejection, or newly eager leaf decode was found. F2 still violates the
required order and demonstrably changes rejection kind.

**Variable hygiene and evidence.** No new backend helper or backend change is
in this diff. The newly used existing helpers carry the physical context
owner into `decoded_datum` (`residual_sc_fragment.ml:2725`), verify callback
owner/scope/metadata (`:2730`), check evidence collisions (`:2737`), and
merge both local and downstream evidence/generated names (`:2815`). Field
projection uses `datum_field_binder`, reserves the real downstream term,
checks the reserved binding name (`:2832`, `:2848`), and finalizes with the
same owner (`:2868`). `fresh`/`bind_downstream_name` record names and sites
(`:359`, `:374`); builders reserve downstream term names (`:433`). Generated
CPS uses the passed site span. The caller retains the original field and
shape sites and source occurrences. No capture, foreign-owner reuse or
metadata-loss defect was found. F2 also changes which outer guard supplies
FC06's purpose rejection site/message; restoring that guard fixes provenance.

The three supplied residual maps (FC01 claim/port and FC07) load and resolve
the accepting scopes with the existing mapper. FC01 resolves 51/52 on both
sides; gift resolves 34/35 -> 35/36. Only `<top>` is unresolved. New
`datum_scope_*` and `datum_field_value` scopes map to their source script
and transaction occurrences (lines 5 and 7); saved `map.*.json` contains the
associations. The read-only sub-review also checked Source Map v3 VLQ shape,
indices and unique names. No adjacent FC06 map was supplied, so FC06's final
emitted-map fidelity is unverified; its metadata conclusion is source-level.

**Cost explanation.** Fresh traces reproduce the controller's accepting costs
exactly; all ten trace/fixed-pluc cross-checks have zero CPU/memory residual,
and attribution residual is zero. These are execution units, not compiler
wall time. FC01 claim/port are identical per side, including both accepting
seeds, so their trace explanation is shared.

| Accepting path | CPU baseline -> changed | Memory baseline -> changed | Builtin CPU saved | CEK-step CPU saved |
|---|---:|---:|---:|---:|
| FC01 claim/port, both seeds | 33,620,342 -> 29,183,690 | 94,162 -> 84,334 | 3,028,652 | 1,408,000 |
| FC06 Claim | 25,366,668 -> 20,930,016 | 69,705 -> 59,877 | 3,028,652 | 1,408,000 |
| FC06 Refund | 35,624,168 -> 31,187,516 | 100,423 -> 90,595 | 3,028,652 | 1,408,000 |
| FC07 gift | 19,427,163 -> 17,141,547 | 54,642 -> 49,796 | 1,597,616 | 688,000 |

| Builtin | Two-field path count delta | Two-field CPU saved | Gift count delta | Gift CPU saved |
|---|---:|---:|---:|---:|
| unConstrData | -9 | 221,292 | -5 | 122,940 |
| sndPair | -9 | 1,277,928 | -5 | 709,960 |
| headList | -6 | 498,900 | -3 | 249,450 |
| tailList | -6 | 489,978 | -3 | 244,989 |
| fstPair | -2 | 283,790 | -1 | 141,895 |
| equalsInteger | -2 | 104,666 | -1 | 52,333 |
| ifThenElse | -2 | 152,098 | -1 | 76,049 |

Each original per-field walker re-decoded Context, ScriptInfo, Maybe and
datum: removing two walkers saves eight `UnConstrData` and eight `sndPair`;
using the already-decoded Context fields for the envelope saves one more of
each. Gift removes one walker plus that envelope Context decode, hence five.
Each walker also used three navigation heads and three navigation tails
before the actual datum-field projection; these produce the -6/-3 deltas.
The actual field-index tails and leaf unwraps are retained. The final three
rows are exactly the prohibited Nothing-test deletions in F1, saving
**540,554 direct builtin CPU** per two-field path and **270,277** for gift,
before their associated CEK overhead.

CEK steps fall 879 -> 791 on vesting, 648 -> 560 on Claim, 939 -> 851 on
Refund, and 509 -> 466 on gift. At 16,000 CPU per step, these account for
the remainder of the **4,436,652** / **2,285,616** total CPU savings exactly.
The two-field step delta is var -27, apply -42, force -4, delay -2,
const -2, builtin -11, lambda unchanged. Gift has var -13, apply -21,
force -2, delay -1, const -1, builtin -6, **lambda +1**: an added 16,000 CPU
step from the new binding scaffold, included in the net saving. Gift's UPLC
text also grows 18,056 -> 18,386 bytes despite reduced execution units and
flat size. The larger malformed-datum cost addition is F2, not this scaffold.

The order's 3,128,778 bound counted repeats/projections of one Context object,
not every ScriptInfo/Maybe/datum walk or removed predicate/CEK step. Thus a
larger measured saving does not establish a better conforming implementation.
Fresh `reuse.py` analysis reproduces the baseline Context metrics: vesting
147,528 repeated-decode CPU + 2,981,250 reprojection CPU; FC06 Claim
147,528 + 2,697,460. Changed Context metrics are 73,764 + 1,419,532 and
73,764 + 1,135,742 respectively. The classifier's repeat-walk attribution
increases (e.g. Claim 0 -> 408,315) even though total tailList calls fall;
walk identity/boundaries change. These reuse categories are not added as
independent global savings. The complete builtin/CEK accounting above is
the non-overlapping explanation. The reported language fee reduction of
4.6083% is the controller's judge-row calculation; it is not a conformance
verdict and revised costs must be measured again.

**Artifact and matrix limits.** Compared hashes of all 66 programs in each
measure and matrix artifact set. Exactly FC01 CardaLog claim/port, FC06
CardaLog dispatch and FC07 CardaLog port differ on each side; all other
programs, including the other four languages and five locked fixtures, are
byte-identical baseline/changed. Backend source is unchanged. Re-ran the
stored matrix comparison: exit 0, `no flips`, `[]`. Re-ran `guard.py equal`
for the five locked cases in both stored matrices: exit 0, zero differing
rows. These are comparisons of supplied stored evidence, not newly generated
full matrices. The fresh dual-invalid probes are outside that coverage.
Artifact-to-commit association is the supplied controller association;
compilation was deliberately not rerun.

Commands and outcomes (run from this worktree; P expands as above):

```text
git diff b8c0dec22..426dfc27d -- src/cardalog/fc06_dispatch_family.ml src/cardalog/residual_sc_narrowing.ml
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B P/probe_review.py
  -> 419 paired rows; 0 verdict flips; 8 kind differences; 0 tool errors
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B P/trace_review.py
  -> 10 accepting traces cross-checked exactly; 18 additional rejecting traces
python3 -B P/summarize_review.py
  -> saved table, artifact census, mapped scopes and locked equality results
python3 -B scripts/cost/guard.py compare BASELINE/matrix.json CHANGED.matrix.json --out P/stored_matrix_compare.json
  -> exit 0; no flips; []
```

`BASELINE` is the supplied `cost-run/baseline` directory; `CHANGED` is the
supplied `cost-run/rejudge-work/cardalog-decode-reuse.552cb9bd6c9e` prefix.
`summarize_review.py` records the exact two `guard.py equal` argv arrays in
`evidence_summary.json`. The probe script invokes only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
--costs-stdout ARTIFACT --arg ARG`; the trace script uses the supplied
`/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe`
and imports the analysis APIs from `scripts/cost/attribute.py` and `reuse.py`.
Every subprocess is bounded. Direnv used its cached shell while reporting
permission warnings for its external cache-maintenance files; evaluations
and traces completed successfully. No build, lake job, compiler invocation,
source change, commit, push or publication was performed. Writes were limited
to this dossier and P's review evidence/scripts.

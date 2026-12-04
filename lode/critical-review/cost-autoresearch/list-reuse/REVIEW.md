verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1, 2026-10-17. Implementer: muse. Reviewed exactly
`git diff fbde79a15..90cb7e58e` on `family/list-reuse`: `4038a4137`
(identity), `78cf49841` (measurement), `90cb7e58e` (documentation).
The attribution reviews remain closed; findings below concern the new lane.

The instrument preserves sampled evaluator budgets, all 307 Python tests pass,
and the call-cost arithmetic reproduces. The repeat classifier and claimed
exclusive costs have counterexamples, including affected campaign sites. The
current numbers and orders need the following four bounded revisions before
being used for experiments. No compiler optimization is requested here.

## Findings and exact required changes

### R1 — P1: list recognition both merges distinct lists and misses shared-tail repeats

`scripts/cost/reuse.py:152–184` keys list visits solely by spine number and
requires the entire current path to have been visited before the walk began.
That is insufficient for the stated object-identity measurement.

- `distinct-empty-lists.uplc` checks two separately parsed empty list constants
  once each. Their constant object IDs differ; their spine IDs coincide because
  OCaml has one global `[]`. The analyzer reports one walk and charges the
  second check as **74,433 CPU** of repeat work, plus **48,000** scope CPU.
  Equal-valued, distinct nonempty lists are correctly distinguished in the
  corresponding positive control. A hash does not distinguish equal empty
  lists either.
- `shared-nonempty-suffix.uplc` binds `xs`, makes `prefix = mkCons 9 xs`,
  computes `tailList xs`, then `back = tailList prefix` and `tailList back`.
  The first and last tail calls have the same nonempty spine ID. The second
  computation of that tail costs **81,663 CPU**, but the analyzer reports
  **zero** repeated walk CPU because the second walk began at a new prefix.
- This affects the evidence, not just synthetic programs. The entire locked
  Karda walk claim is `nullList` index **250** and its branch **251** on the
  global empty spine 8, with a fresh list wrapper ID **102**. The locked
  CardaLog claim likewise consists only of empty checks **257/267**, wrapper
  IDs **101/102**, plus their branches. These are not evidence that one
  identified record field list was checked again. AdaBasic also counts index
  **232**, a newly decoded empty constructor field list, as a repeat.

Required: distinguish unrelated empty lists/terminal provenance while retaining
true repeats of one identified chain. Recognize repeated operations on a shared
nonempty suffix even when reached through a new prefix. Do not solve the empty
case by excluding genuine repeated terminal checks wholesale. If the current
trace cannot establish provenance, report those cases as ambiguous and exclude
them from exact repeat costs and experiment bounds. Add real-program regressions
for both counterexamples and the positive controls. Recompute affected evidence.
The physical IDs themselves need not be replaced; the analyzer must respect
what they establish and what the global empty spine does not establish.

### R2 — P1: scope totals and adjacent branches are not exclusive repeat costs

`scripts/cost/reuse.py:206–218,243–287` assumes that a scope containing only
repeated *list calls* contains only repeat-related force/apply work. It ignores
other operations in the same scope. Adjacency of builtin calls also does not
prove that an `ifThenElse` consumes a repeated emptiness result.

Two fixed-evaluator-accepted counterexamples establish both errors:

- `unrelated-force-0.uplc` and `unrelated-force-5.uplc` have the same repeated
  `tailList` (81,663 CPU). The latter adds five `force (delay ...)` wrappers
  to an unrelated integer operand of `addInteger`. Claimed exclusive scope
  CPU rises from **96,000 to 176,000**, incorrectly absorbing all **80,000**
  CPU of the unrelated forces.
- `unrelated-adjacent-branch.uplc` discards a repeated `nullList` result and
  branches on constant `True`. Both builtin calls have the same scope and
  are adjacent. The analyzer charges **150,482 CPU** instead of just the
  **74,433** repeated test, including the unrelated **76,049** branch.

On the real locked AdaBasic trace the claimed **592,000** scope CPU is
**256,000** in `ep_pure_mem_callback_165_33362` (also `unBData`, byte-string
equality and another branch) plus **336,000** in
`ep_pure_pair_140_33314` (also `sndPair`, `chooseData`, another branch and
`fstPair`). All walk calls being repeats does not establish ownership of those
steps. Scopes mixing first and repeated list calls are excluded as documented;
that narrower exclusion works, but does not resolve these mixed-operation scopes.

Required: include a branch only with established dependence on the repeated
emptiness test, and include only force/apply steps established to belong to the
repeated operations. Add causal/per-operation trace information if necessary,
or conservatively leave unisolated steps and branches out of the exclusive
number. They may remain separately labelled context/upper-bound observations.
Add the two real-program regressions. Recompute totals and bounds that currently
include these steps; changing only the word "exclusive" is insufficient for the
requested measurement.

### R3 — P2: walk counts and prefix depths count rewinds as one longer walk

`scripts/cost/reuse.py:152–178,419` lets a call at any prior path position
continue the same walk, leaves the tip unchanged on a rewind, and uses the
number of executed `tailList` calls as depth.

`two-depth-two-walks.uplc` performs two descents of depth two on one three-element
list. It is reported as **one walk, depth four**. The repeat builtin component
(163,326 CPU) is correct in this particular probe; the walk count/depth is not.
The real FC03 CABOL `acc_9908` chains have two nonempty spine cells followed by
empty (actual maximum depth **2**), but their recorded `tails` values are
**2,4,5,5,5**. The new report at `ATTRIBUTION.md:364–365` and the FC03 order
therefore incorrectly describe re-walk depths of 4–5. These are counts of tail
operations across multiple descents, not prefix depths.

Required: segment descents on rewinds/restarts, preserving the intended head
read after an advance, and compute prefix depth from chain positions rather
than operation count. Report each walk's reached depth and correct per-list
walk counts. Add the depth-two regression. Regenerate affected walk/list
summaries and the corresponding new report/order descriptions.

### R4 — P2: regenerate the new reports and orders with scoped, correctly labelled bounds

After R1–R3, regenerate `reuse-*.json`, `campaign.json`, `summary.json`, the
new `ATTRIBUTION.md` section, `report.md`, and the new/replaced hypothesis
records. Do not preserve obsolete bounds by rounding the old numbers. Keep
exact component totals alongside any rounded display ceiling and rank by the
corrected measured components. Specific additional corrections are:

1. The `cardalog-decode-reuse` action targets datum/context decoding through
   `with_datum_field`, but its **3,700,419** program-wide component includes
   **571,641** CPU of validity-list tail walking. Its decode/reprojection
   subtotal is **3,128,778**. Bound the named action/site by its own measured
   component, or explicitly name and substantiate the additional measured
   emitter/site being targeted. Do not silently use all program repeats as
   the bound for a narrower emitter. Apply the same site-to-bound check to
   every regenerated order; pair-hash groups remain upper bounds.
2. Correct three current cost descriptions even before any changed numbers:
   `pascard-vesting-redescent` calls **2,009,405** builtin CPU, but that is
   **1,865,405** builtin + **144,000** scope CPU. `cardalog-vesting-recheck`
   calls two null/branch pairs **444,964**, but they cost **300,964**, plus
   **144,000** scope CPU. `karda-vesting-recheck` calls one pair **294,482**,
   but it costs **150,482**, plus **144,000** scope CPU. R1/R2 also mean those
   scope/empty-check components cannot currently justify the proposed bounds.
3. Supply the actual lowering/emitter and compiler file for these new/replaced
   orders: `fc03-cabol-walk-reuse`, `pascard-vesting-redescent`,
   `cabol-vesting-reread`, `cardalog-vesting-recheck`, and
   `karda-vesting-recheck`. A source-program span or "new CPS pass, plan row 2"
   does not name the emitter. Identify the particular record/list for the
   surviving re-check orders; "the explored chain" is not enough. Withdraw
   any order whose sole premise was the unrelated global-empty merge.
4. Correct the new non-overlap assertion at `ATTRIBUTION.md:402–404`.
   The unchanged prior `kind-test-unwrap-pairs` component on locked CABOL is
   17 `chooseData` + **11 total** `unConstrData` = **1,874,843 CPU**.
   There are only **10 distinct** decoded Data objects, so **24,588** CPU
   overlaps the new repeated-decode component. Preserve the accepted prior
   component ceiling and say the new bounds are not additive; do not relabel
   the old component "first decodes only". This is a correction to the new
   lane's overlap claim, not reopening the prior attribution ruling.
5. Use the reviewed commit identities in the new section/report. They still
   cite `f60cdc1e1`/`d50ce3f9c`/`393b46543`, whereas this submitted trace,
   analyzer and documentation are `4038a4137`/`78cf49841`/`90cb7e58e`.

Preserve the three retained attribution records and their corrected limitations.
All 13 orders contain the mandated restriction sentence exactly once, verbatim;
keep it. No independent new request for removed checks, builtin-fault
substitution, skipped validation of unread data, signer limits or early exits
was found. However, the Karda/CardaLog orders cannot treat distinct empty-record
checks as redundant checks to remove. Preserve each language's branch-specific
validation while correcting the measurement premise.

These four findings are the complete required change list for this round.

## What I checked

### Exactness and identity

Reused existing O3 artifacts; ran the current prebuilt tracer and fixed evaluator
on three validation fixtures plus two family programs. All return unit, fixed
pluc accepts, and CPU/memory residuals are **0/0**:

| program / context | CPU | memory |
|---|---:|---:|
| locked-fc01-cabol / vesting_claim | 49,323,223 | 173,002 |
| locked-fc01-pascard / vesting_claim | 46,240,786 | 161,841 |
| locked-fc01-adabasic / vesting_claim | 44,746,157 | 156,688 |
| fc03-cabol-ref / cabol_multisig | 85,789,327 | 281,863 |
| fc06-karda-port / htlc_family_claim | 25,270,668 | 69,105 |

Read the full six-file diff and relevant evaluator, tracer, cost model,
attribution and emitter paths. The new ML fields are observational: no CEK
count, argument size, scope or evaluator behavior is changed in this diff.
Physical interning retains seen constants/spines for the run. `tailList`
allocates a new List wrapper around the physical tail cells; `headList` and
pair projections preserve the constant subobjects; `mkCons` and
`unConstrData` allocate fresh wrappers/spines as described. The MD5 label is a
structural comparison label, not an identity/security guarantee.

Nine additional hand-built programs all accept under fixed pluc with exact
CPU/memory trace totals. Besides the counterexamples, they verify that two
nonempty equal lists are distinct, two decodes of the same Data share the
scrutinee ID while producing fresh equal pairs, and distinct equal Data
objects do not count as repeated decodes. The last case does contribute a
pair-hash re-projection, confirming why that component is an upper bound.
`ATTRIBUTION.md:413–414` correctly discloses the pair-group limitation.
Re-decoding a parent can also rematerialize nested wrappers; physical-wrapper
identity should not be read as exhaustive logical-record lineage.

### Independent raw costing and supplied evidence

Repriced raw calls with the pinned model and independently selected repeated
Data IDs and pair-hash groups; also audited repeated nonempty spine operations.
Recomputed the supplied analyzer's chosen walk calls and scope rules separately
to distinguish correct arithmetic from incorrect classification:

| program | claimed walk CPU | claimed scope CPU | repeated decode CPU | pair-hash upper bound | claimed sum |
|---|---:|---:|---:|---:|---:|
| locked AdaBasic accept | 2,099,037 | 592,000 | 0 | 0 | 2,691,037 |
| fc06-karda-port accept | 0 | 0 | 147,528 | 2,697,460 | 2,844,988 |
| fc03-cabol-ref accept | 2,553,595 | 0 | 245,880 | 1,419,920 | 4,219,395 |

The first row is 21 repeated tails, one head, two empty tests and two branches;
its nonempty repeated-builtin component is **1,948,555 CPU** (the remaining
150,482 is the empty check/branch at 232/233). Its 592,000 scope CPU is not
certified exclusive. FC06 Karda's six repeated decodes cost 6 × 24,588;
its pair-hash component is 15 repeated `sndPair` and four `fstPair` calls.
Those selections and costs reproduce independently. FC03's 11 tail/test/branch
triples, ten repeated decodes and ten repeated `sndPair` calls reproduce the
claimed arithmetic; R1–R3 qualify what the selected components mean.
Supplemental recomputation covers locked PasCard, Karda and CardaLog too.

The 71 saved campaign rows, their component sums and per-language summary
agree. All 66 saved accepting cross-checks have residual 0/0; the five rejecting
rows record `check:error term` in the tracer and rejection in the saved pluc
cross-checks, with no pluc budget. I did not rerun all 71 evaluations or claim
numerical exactness for failed evaluations without budgets. The three retained
hypothesis objects equal the supplied attribution-fix1 objects. The loop loader
accepts all 13 records, and every restriction sentence matches verbatim.

The shared emitter claim is true: `Fragment.with_datum_field` at
`src/backend/residual_sc_fragment.ml:2506` emits ctx → ScriptInfo → Maybe →
datum decoding for each field index. Verified direct/per-field callers in
AdaBasic, CardaLog, Karda and PasCard, including recursive field binding in
`src/karda/constr_dispatch.ml:221` and nested calls in
`src/pascard/family_fc_residual.ml:86` onward. The cited
`with_datum_field_in_decoded` reuse shape exists, including Karda FC05 uses at
542/547; its potential saving was not measured by this review.

### Tests, commands and limits

Python-only equivalent of `python3 -m unittest discover -s scripts/test/cost`:
**307 tests pass, exit 0, 69.232 seconds**, including all nine committed reuse
tests and the known deadline test. No deadline retry was needed. The wrapper
runs unittest's same CLI discovery, puts fixed pluc first on PATH, resolves
real bare `pluc` subprocess launches to its full path, and directs temporary
files into the probe directory. It changes no tests or assertions. Intentional
negative-test diagnostics in the log are not failures. `git diff --check
fbde79a15..HEAD` also passes.

Every real evaluator invocation used only:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
No Dune, Lake, compiler build, cost optimization, commit or push was run.
Only this dossier and the requested probe files were written. Implementer
inputs were read-only. Existing binary provenance was not rebuilt or independently
qualified; this review exercised the supplied prebuilt tracer against the fixed
evaluator.

Probe directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/list-reuse-probes/`.
From the worktree, set `P` to that directory and run:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 "$P/review_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$P/evidence_audit.py"
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 "$P/run_unit.py"
```

All three completed successfully. Inputs, assertion-bearing reproduction scripts,
`.uplc` probes and raw traces are retained there. Main results: `exactness.json`,
`hand-programs.json`, `raw-recomputation.json`, `evidence-audit.json`;
logs: `review-probes.log`, `evidence-audit.log`, `unittest.log`.

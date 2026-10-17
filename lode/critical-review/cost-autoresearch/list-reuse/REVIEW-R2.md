verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 2 (NARROW), 2026-10-17. Implementer: muse. Reviewed exactly
`git diff ccdfa5297..HEAD`, with HEAD `4e2f64355`: analyzer/tests/usage
`238b56596`, documentation `4e2f64355`. No accepted attribution ruling is
reopened. R1 and R2 are satisfied. The requested original R3 probe and FC03
depth correction pass, but the general R3 depth requirement remains incomplete.
R4's bounds, restrictions, withdrawals, overlap disclosure and emitter naming
pass; one new order's call-count description needs correction.

## Findings and exact change list

### R3 remains open — P2: depth still counts operations, and a same-position tail restart is not segmented

`scripts/cost/reuse.py:191-196` continues a walk whenever the argument spine
equals the tip. The tip is not advanced by `tailList` itself, so executing
`tailList xs` twice retains one walk. Lines 215-216 increment `tails` twice;
line 259 sets `depth = tails`. This still equates operation count with prefix
depth, contrary to R3.

The fresh fixed-evaluator probe `two-depth-one-walks.uplc` binds a three-element
`xs`, computes `a = tailList xs`, then `b = tailList xs`, and returns unit.
Both calls have argument spine 7, whose tail is 5. Each descent reaches depth
1; the analyzer reports **one walk, depth 2**, rather than **two walks, depths
[1,1]**. Its repeat cost remains correctly **81,663 CPU**. Fixed pluc accepts
with **924,512 CPU / 3,660 memory**; trace residual is **0/0**.
The already-requested `unrelated-force-0/5` probes also expose this walk/depth
error while retaining their correct exact repeat costs.

The position/count mismatch also occurs in submitted campaign data. On locked
AdaBasic accept, walk 8 (`ep_pure_spent_ref_286_33148`) contains head reads at
indexes **112/115**, on nonempty spines **58/59**, with `58.tail = 59`.
Its reconstructed positions are `[58,59]`, but its reported depth is **0**.
That is one position of prefix depth on the analyzer's own reconstructed
descent. Both spines are nonempty; this example uses no ambiguous terminal.

Required changes:

1. Finish R3 by computing reached depth from spine positions, including the
   result position reached by a tail operation, rather than executed tail-call
   count. Segment a repeated tail operation at the same position as a new
   descent. Preserve the accepted head read after an advance.
2. Add regressions for two depth-one descents and the nonempty position/count
   mismatch. Keep the existing depth-two and head-after-tail regressions.
3. Regenerate affected walk/list summaries and descriptions. Reuse the valid
   exact-cost evidence where selections and costs remain unchanged; these
   counterexamples do not invalidate the corrected repeat CPU totals.

### R4 remains open in one description — P2: FC03 order names the wrong builtin split

In the supplied `list-reuse-fix1/hypotheses.jsonl`, the
`fc03-cabol-walk-reuse` order says **1,196,025 CPU of 13 re-walked tails plus
2 nonempty null tests**. Raw calls and the corrected analyzer both select
**11 tails plus 4 nonempty null tests**:

```text
tailList: 193,196,253,256,265,321,324,333,393,396,405
nullList: 194,254,322,394
11 * 81,663 + 4 * 74,433 = 1,196,025
13 * 81,663 + 2 * 74,433 = 1,210,485
```

Required change: correct that order's split to **11 tails plus 4 nonempty null
tests**, and any duplicate of that description. Keep the correct **1,196,025**
walk component, **2,861,825** combined component and rounded **2.9M** ceiling.
This is a description correction, not a request to change the measured bound.

These are the complete remaining changes for this narrow round.

## What I checked

### Original probes and exact trace recomputation

Retraced the six requested probe cases (seven programs because the force case
has two variants), plus the distinct-equal-nonempty and same-empty-wrapper
positive controls. Every program accepts under the fixed evaluator, and every
CPU/memory residual is **0/0**.

| probe | exact repeated walk CPU | checked context or shape |
|---|---:|---|
| distinct-empty-lists | 0 | fresh wrappers excluded |
| shared-nonempty-suffix | 81,663 | repeat through new prefix retained |
| unrelated-adjacent-branch | 74,433 | 76,049 branch CPU in context |
| unrelated-force-0 | 81,663 | 96,000 force/apply context CPU |
| unrelated-force-5 | 81,663 | 176,000 force/apply context CPU |
| two-depth-two-walks | 163,326 | two walks, depths [2,2] |
| distinct-equal-nonempty | 0 | distinct nonempty spines |
| same-empty-wrapper | 74,433 | genuine terminal recheck retained |

Exact scope-step CPU/memory are zero in all probes. The unrelated forces add
**80,000 CPU** only to labelled context. The original depth-two regression and
all five FC03 `acc_9908` initial walks now report depth **2**.

Independently selected repeated calls from raw traces by nonempty spine/op
class, same terminal wrapper, Data object ID, and pair-value hash. Used the
pinned cost model to reprice those calls; analyzer repeat indexes were compared
after selection, not used to choose the calls.

| site | walk CPU | repeated decode CPU | pair-hash upper bound CPU | combined CPU |
|---|---:|---:|---:|---:|
| locked AdaBasic / vesting_claim | 1,872,506 | 0 | 0 | 1,872,506 |
| FC03 CABOL / cabol_multisig | 1,196,025 | 245,880 | 1,419,920 | 2,861,825 |

AdaBasic's walk component is **21 tails + 1 null test + 1 head**. Its fresh
wrapper 117 at index **232** is labelled ambiguous and excluded. FC03 excludes
the seven fresh-wrapper terminals at **198,258,266,326,334,398,406**. Branches
remain in `branch_context`, force/apply work in `context_force_apply_cpu`;
neither enters the exact components. Pair-hash groups retain their disclosed
upper-bound limitation.

### Evidence, bounds and emitters

Reanalyzed all **71** saved raw traces with the current analyzer and maps.
Every complete analysis matches the supplied `reuse-*.json`; all campaign
fields and language rollups match `campaign.json` and `summary.json`.
All exact scope-step components are zero. Ambiguous terminals and branches
are excluded from exact walk selections. The saved cross-checks show **66**
accepting rows with residual **0/0** and five explicit-check rejections without
pluc budgets. I do not claim numeric budget exactness for those failed runs.

The eight new/replaced orders use these site components:

| order | measured component CPU | scope |
|---|---:|---|
| adabasic-decode-reuse | 4,764,357 | decode/reprojection only |
| cardalog-decode-reuse | 3,128,778 | decode/reprojection; excludes 571,641 walk CPU |
| fc03-cabol-walk-reuse | 2,861,825 | named contains walks and record decoding |
| karda-decode-reuse | 2,844,988 | decode/reprojection only |
| pascard-decode-reuse | 2,844,988 | decode/reprojection only |
| adabasic-vesting-redescent | 1,872,506 | locked accepting walk component |
| pascard-vesting-redescent | 1,714,923 | 21 repeated tails |
| cabol-vesting-reread | 655,276 | 488,696 walk + 24,588 decode + 141,992 projection |

The three retained attribution records are equal to the prior objects.
`kind-test-unwrap-pairs` retains its accepted measured component ceiling;
the other two retain their explicit absence of a saving ceiling. All **11**
records load through `cost.loop.load_hypotheses`, and every order contains the
restriction sentence verbatim **exactly once**. Both withdrawn vesting-recheck
orders are absent. The corrected attribution section uses the reviewed commit
identities. Its overlap disclosure reproduces: **17 chooseData + 11
unConstrData = 1,874,843 CPU**, ten distinct Data objects, **24,588 CPU** overlap;
the bounds are explicitly not additive.

Read the cited emitter routines and callers. The named emitters exist in the
cited source neighborhoods: `Fragment.with_datum_field` at
`src/backend/residual_sc_fragment.ml:2506` and per-language callers;
`cond_contains_walker` in `src/cps/transform_expr.ml` (definition at 2360,
citation 2363 inside it), whose `PListLength` at 2381 dispatches through
`src/uplc/codegen_textual.ml:349-353` to
`List_helpers.generate_list_length` at `src/uplc/list_helpers.ml:99`;
PasCard `check_list_len`/`signatories_member` in `src/pascard/ep_decode.ml`;
CABOL `with_scriptinfo` at `src/cps/transform.ml:5906` and
`validate_exact_typed`/`bind_fields`; AdaBasic `check_txinfo_shape` at
`src/adabasic/basic_ctx_decode.ml:194` and the cited EP pure-CPS driver.
No compiler optimization or saving is established by these emitter checks.

### Commands, outcomes and limits

Probe root `P`:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/list-reuse-probes/r2`.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 "$P/review_r2.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$P/evidence_r2.py"
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 "$P/run_unit.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$P/assert_r3.py"
git diff --check ccdfa5297..HEAD
```

The first two commands and diff check exit **0**. `run_unit.py` runs
`python3 -m unittest discover -s scripts/test/cost` through unittest's CLI,
with fixed pluc first on PATH and real bare `pluc` launches resolved to its
full path: **318 tests pass, exit 0, 33.481 seconds**, no skips reported.
Intentional negative-test diagnostics and existing ResourceWarnings do not
change that result. `assert_r3.py` intentionally exits **1** on the demonstrated
`(1,[2]) != (2,[1,1])` regression after confirming fixed-evaluator acceptance
and residual 0/0.

Freshly retraced and evaluated all **13** validation-table rows: all accept,
all artifact hashes match the prior table, all prior budgets reproduce, and
every CPU/memory residual is **0/0**. Full results: `exactness.json`.
Other evidence: `probes.json`, `raw-recomputation.json`, `evidence-audit.json`,
raw `.trace.json`/`.reuse.json` files, `review-r2.log`, `evidence-audit.log`,
`unittest.log`, and `assert-r3.log`.

Every real evaluator invocation used only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` by full path.
Used the existing prebuilt tracer; did not rebuild or requalify its binary
provenance. No Dune, Lake, build, commit, push, implementation edit or
implementer-evidence edit was performed. Only this dossier and probe files
were written.

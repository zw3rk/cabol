verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review round 3; author: muse. Reviewed `acf1ad2f8e6a36aa95ecfeaab6c4afcdde8d8cb4` on `family/o3-code-factoring`, including `4482d16c0..acf1ad2f8`, against integration base `85352d76f` and baseline-r6. The binding 2026-10-24 decision replaces round-2 revision items 4 and 5: use 32 iterations per loop level, multiplying nested levels. No program-data bound inference is required. This review does not reopen that decision.

The measured `3k + 3` cost model and retained F2–F4 fixes pass the checks below. The multiplicity analysis is **not an upper bound** under the selected policy. Both an exported-pass delay-alias probe and a full-O3 higher-order probe raise fees with every loop level at 32 iterations. The corpus sample and re-pins reproduce; they do not establish the general multiplicity claim.

All fees use `witness_bytes*44 + memory*0.0577 + cpu*0.0000721`. Every independent evaluation and Flat encoding uses `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, which reports version 0.2.0. Direct-pass comparisons mean original versus `factor_repeated_subtrees`; full-O3 comparisons mean **factor-disabled O3 versus enabled O3**.

## Findings

### F1a [P1; exported pass] — Delay aliases lose downstream force multiplicity

`factor_data_shaped` (`src/uplc/optimize.ml:2534`) checks the syntax of a bound value, not the provenance of the value it returns. It classifies `let alias = thunk` as data evaluated once because `Var thunk` contains no literal lambda or delay. `factor_all_entries` then records only the one use of `thunk` at the alias assignment. Neither the force walker nor the use-in-recursion fixpoint propagates `Force alias` back to the delayed body.

The closed-at-evaluation reproducer is:

```text
lambda x.
  let thunk = delay(big7(x) + big7(x)) in
  let alias = thunk in
  repeat32(force alias)
```

`big7` is the earlier arithmetic spine, and `repeat32` sums exactly 32 evaluations of its body; the exit iteration does not execute that body. The term is applied by pluc to integer 29. `diagnostics.json` records `thunk.entry = 1`, `alias.data = true`, and `alias.entry = 1`.

| Direct-pass probe | Witness bytes, before → after | CPU, before → after | Memory, before → after | Fee, before → after | Increase |
|---|---:|---:|---:|---:|---:|
| `alias-thunk-32` | 127 → 97 | 117939682 → 121059682 | 314918 → 334418 | 32262.2196722 → 32292.3216722 | **30.1020000** |
| `alias-thunk-nested-32` | 161 → 131 | 3793996642 → 3892348642 | 10132070 → 10746770 | 865251.5968882 → 906490.9660882 | **41239.3692000** |

Both sides return integer **13120** and **419840**, respectively. The nested case has two 32-iteration levels, so each duplicate executes 1024 times. Straight-line 32 forces through an alias also reproduce the first increase; recursion is not necessary.

Additional direct-pass reproducers route the delay through a runtime conditional, a Case result, a forwarding parameter, or a Church pair. All reproduce the same undercount at 32 and 32×32. Full O3 simplifies these particular small probes and declines factoring; this finding is scoped accordingly. A Z-combinator loop with the alias independently reproduces the direct-pass increase. All measured 100-iteration variants preserve values, including 100×100; their fee increases are allowed by the policy and are not separate blockers.

Evidence: `r3/multiplicity/{probes.ml,probe-results.json,opaque.ml,opaque-results.json,recursion.ml,recursion-results.json,diagnostics.json}` under the authorized probe root below. Installed and interpreted-source direct-pass outputs agree.

### F1b [P1; full O3 and exported pass] — An escaping callback gets 32 even when its receiving code calls it 32×32 times

`factor_escaping_recursive` (`optimize.ml:2626`) marks an escaping lambda recursive, but the candidate walker (`:2968`) applies only one lexical multiplier of 32 at that lambda. It does not propagate the receiving parameter's invocation multiplicities back to the argument closure. `escape_callee` and `escape_arg` are collected but do not supply this missing propagation.

`callback-twice-budget-32` retains a shared driver by using it twice:

```text
lambda x.
  let driver = lambda callback.
    repeat32(repeat32(callback 0))
  in driver (lambda ignored. big8(x) + big8(x))
     + driver (lambda ignored2. 0)
```

The duplicate-containing callback is outside the loops syntactically, but its body executes **1024** times. The analysis charges each duplicate 32 times. Each loop level executes exactly 32 body iterations; the second driver invocation uses a different callback returning zero. Both original and optimized outputs are evaluated with integer 29.

| Full-O3 metric | Factoring disabled | Factoring enabled |
|---|---:|---:|
| Result | integer 534528 | integer 534528 |
| Flat bytes | 168 | 134 |
| Witness bytes | 172 | 138 |
| CPU | 4679632406 | 4777984406 |
| Memory | 13204992 | 13819692 |
| Fee | 1106897.5348726 | 1147960.9040726 |

The fee rises **41063.3692000 lovelace**. The measured added work is exactly `2*1024*3 + 3 = 6147` CEK steps, agreeing independently in CPU and memory. Charging `2*32*3 + 3 = 195` steps is insufficient. The exported pass also raises this probe's fee, by **41019.3692000**; its witness saving is 35 rather than 34 bytes.

The smaller arithmetic spine above confirms that this is not a pluc memory-limit failure. All four evaluator invocations exit 0. A depth-10 companion independently reproduces **40579.3692000** full-O3 fee growth. Passing a callback directly, storing it in a let, and returning closures from a factory also reproduce direct-pass fee increases at 32×32. At 100×100, the depth-8/10 probes preserve exact values; no non-rise claim is made at that size.

Evidence: `r3/multiplicity/{budget.ml,budget-probes.json,budget-results.json,small.ml,small-results.json}`. The exact emitted programs are beside the JSON, including `callback-twice-budget-32-o3-disabled.uplc` and `callback-twice-budget-32-o3.uplc`.

The existing `assert_o3_fee_no_rise` (`test/backend/reg_factor_code_sharing.ml:761`) compares original input against the complete O3 output. Other O3 savings can mask a factoring regression: this probe's enabled O3 fee is below its original fee **1194694.7021288**, despite being above factor-disabled O3. Fee regressions for this lane need the paired O3 control used here.

### F1c [P2; unknown-count handling] — A poisoned entry count can become 32 again

The multiplication/addition helpers correctly return `None` at their cap, and entry-analysis non-convergence also poisons counts. However, `best_factor_candidate` at `optimize.ml:2958–2961` replaces **any** `None` entry with 32 when the binder belongs to `rec_set`. It does not distinguish an unenumerable policy case from a failed/capped analysis of a trackable binder.

`diagnostics.ml` constructs a head-only let-bound function called under eight, then nine, nested 32-iteration loops. In both cases the actual entry-analysis result for `overflow_f` is `None`, but `best_factor_candidate` still selects the duplicate in its body. The installed pass emits a factor definition and agrees with the interpreted source. Thus the stated “unknown counts refuse” contract is not implemented consistently.

This is an analysis/output counterexample, not an additional runtime fee measurement: the enormous nested loops were deliberately **not executed**. Preserve the poisoned result through candidate selection instead of silently replacing it with a smaller count. Evidence: `r3/multiplicity/diagnostics.json` and the `analysis-overflow-*-{before,factor}.uplc` files.

## Exact revision list

1. Account for force/call multiplicities through aliases and computed callable/thunk results. Grant the data-once exemption only with sufficient result provenance; absence of a literal lambda/delay in an expression is insufficient. Preserve the distinction between evaluating a strict binding once and executing a delayed/callable value obtained from it.
2. Propagate receiving parameters' invocation counts, including all enclosing loop levels and static use sites, back to escaping closures. Cover forwarded, stored, returned and partially applied values. Refuse factoring in a candidate body when this flow cannot be bounded under the N=32 policy; one blanket 32 multiplier is not an upper bound on unknown downstream nesting.
3. Preserve `None` from overflow, non-convergence, ambiguity or unresolved multiplicity through the entire profitability decision. Distinguish an explicitly justified policy multiplier from an analysis failure; do not apply the `:2960` fallback to poisoned trackable counts.
4. Add the concrete alias-force and genuinely invoked nested-callback regressions, plus the poisoned-entry regression. Check the exported route and paired enabled/disabled full O3 as applicable. Keep value equality at 100 and fee non-rise at 32 per level. Keep F2–F4 and the verified `3k`/definition-binding charges. After the fix, rerun affected fee/value/tracer/matrix comparisons and regenerate only artifacts changed by the fix. No restoration of the deleted data-bound inference is requested.

Round-2 items 1 and 2 therefore remain incomplete. Item 3's per-call and binding costs are fixed, while its conservative multiplicity/unknown propagation remains incomplete. Item 6 has useful new coverage but misses these flows and needs a paired O3 fee baseline. Items 4 and 5 are superseded by the user decision.

## What I checked

### Build freshness and source scope

All **731** files under `src/` are byte-identical to their `_build/default/src/` copies. `git diff --exit-code 84d7f125f HEAD -- src` exits 0: source is unchanged since the R4 implementation. `optimize.ml` is dated 2026-10-24 09:45:47; its native object is 09:46:23, bytecode object/archive 09:52:25/28, and the five installed compilers and cost tracer are 09:52:20–28. Hashes, paths and times are retained in `r3/build-freshness.json`. Source-interpreted versus installed direct-pass equality supplies another implementation check across the probes.

No build, dune, lake, commit, push, or stash command was run. Only this dossier and authorized `r3/` probes were written. The independent review used read-only parallel subchecks for costs/hygiene, corpus sampling and re-pins; no implementation writer was involved.

### Cost model and value preservation

**72 cost pairs / 144 fixed-pluc evaluations** isolate parameter counts 0 through 8, one/two/three calls, unused definition bindings, and strict-headed expressions returning nested lambdas. For every pair, CPU delta/16000 and memory delta/100 agree exactly with `3*k_effective*calls + 3`. Closed candidates do not emit a nullary function: `k_effective=max(1,k)` because of the dummy unit argument. Definition binding alone adds exactly 3 steps. Actual pass outputs with two/three occurrences match this model. Calls emitted by `replace_factor_occurrences`/`apply_factor_candidate` take plain or located variables, or the dummy Unit; there are no arbitrary expression arguments requiring a different model. Unit measures the charged cost exactly.

**28 hygiene probes / 112 evaluations** preserve exact values and normalized failure diagnostics, remain closed, and introduce no accepting fee/size increase in that sample. Coverage includes evaluation order and an unused eager failing argument; errors and builtin faults in selected/unselected positions; unforced failing delays; free variables, shadowing, distinct uniques, prelude rebinding, nested candidates and all four F4 name collisions. The F2 small-list regression remains **21 witness bytes / 950.54801 lovelace**. Prelude shadow returns **410**; the four name-collision controls preserve **410, 410, 426, 492**. Source/installed equality is 27/27 cost, 28/28 hygiene and 8/8 guard cases.

The round-2 arity-three guard's 100 static calls now refuse depths 35–50; depths 55/60/65/70 factor with fee deltas **−584.7492, −1816.7492, −3048.7492, −4280.7492**, identical on direct and paired full-O3 routes. All values agree. Evidence: `r3/cost-hygiene/{summary.json,cost-results.json,probe-results.json,guard/probe-results.json,commands.txt}`.

The new multiplicity campaign includes 30 alias/factory/partial-application/container controls, 12 conditional/Case/forwarding controls, 8 Z/mutual-dispatch controls, 8 depth-10 higher-order controls and 2 depth-8 paired-driver controls. All these 60 programs evaluate successfully at all four stages, and preserve values, including the 100 and 100×100 cases. Z controls use the strict fixpoint shape from `src/uplc/list_helpers.ml:14`; directly applied Z and mutual-dispatch duplicates are refused and fee-neutral. The Z delay-alias control exposes F1a. One optional larger depth-50 factory probe at 100×100 hits pluc's default 1 GiB arena limit in all variants; it is recorded separately in `higher-results.json` and is not counted as semantic equality or evidence for a fee claim.

The public CABOL `hot-loop.cabol` control still produces byte-identical enabled/disabled O3, accepts in both, and measures **559 witness bytes / 353471079 CPU / 999194 memory / 107734.7585959 lovelace**. Evidence: `r3/public-loop/hot-loop-cli-results.json`.

### Corpus sample and tracer

Static comparison of all **201** author cost-r4 records against baseline-r6 finds the same row keys, **84 accepts**, no accepting fee rise, and no verdict/status/rejection-kind/error changes. The per-language sums reproduce the author's rounded table. Independently regenerated **22 rows** across the five FC01 compilers and FC03 AdaBasic exactly match the author's costs, sizes, fees, semantics and UPLC/compiler hashes. This is a sample rerun, not the controller's independent full-corpus run.

FC03 corpus `multisig_two` reproduces baseline/current **10524724/42068 → 10668724/42968** CPU/memory and fee **44194.1562004 → 43992.4686004**. Independent current and historical-artifact tracer/pluc runs agree on unit acceptance and exact costs, with zero CPU/memory residuals. Evidence: `r3/corpus/{measure.json,sample-check.json,fc03-attribute.json,fc03-baseline-attribute.json}`. No new full matrix run is claimed in this review.

### Re-pins and catch-up

All listed re-pin commits were inspected. Expanding generated factor definitions/calls and alpha-normalizing all **97** changed UPLC artifacts gives exact structural equality for **77**. The remaining 19 contract artifacts and the interim compact O1-range rewrite were checked separately. Twenty-two focused source compilation invocations exit 0; enabled outputs equal HEAD, disabled outputs equal base, and sampled maps match after normalizing only the output `file` member. Samples cover goldens, two published examples, and compact/pretty forms of all three changed sourcemap fixtures. The exhaustive regeneration attempt timed out at `proposal_validator`'s individual 60-second limit; no exhaustive regeneration claim is made.

The 19 contract artifacts in `e49a9cc6b` contain a real pre-R4 catch-up: previously omitted unused call-by-value partial decoders are retained, with resulting forced-builtin sharing threshold changes. All 19 old/new ASTs agree after factoring expansion, forced-builtin prelude expansion and accounting for those unused bindings. `loop_test` specifically gains the `v3redeemer` and `CURRENT_SPENDING_UTXO` head extractions. The totality rule is the existing DEF-A-03 change `18acd2ef4` (2026-09-27); that identifies the applicable semantic rule, not an exact generation date for the stale artifacts. Fresh **factor-disabled** compilation equals HEAD byte-for-byte, so this delta is independent of R4 factoring. Seven old/refreshed loop contexts preserve outcomes: three valid counts (−1, 1, 32) return unit; four malformed shapes reject with the same error-term kind. The retained head extractions follow the relevant shape guards. Valid contexts gain **358300 CPU / 1264 memory** from refreshing the stale artifact. No consequential regression was found in this bounded catch-up check.

The required O1 working files `test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc` and `.uplc.map` are **byte-identical** to `85352d76f` after `760ddda74`. The pretty working companion's path refresh is distinct from those required pins.

FC03 AdaBasic **live test context**, separately from the corpus context above, independently reproduces **17724758 → 17868758 CPU**, **73160 → 74060 memory**, **440 → 434 witness bytes**, fee **24859.2870518 → 24657.5994518** (−201.6876000). Both accept; the rejecting one-signer control remains a rejection. This CPU increase is permitted by the fee rule. Karda FC01 old/new baseline and mutant fingerprints also reproduce. Cell evidence retains all semantic flags, vectors and roots across 53 records; only 11 artifact sizes and their digest references change. The 77 changed maps vary only in `names`, `mappings`, and one expected pretty-output filename correction. Evidence and exact commands: `r3/artifacts/{structural.json,catchup.json,sample.json,loop-measurements.json,live-measurements.json,cell-changes.json,maps.json,commands.txt}`.

### Reproduction commands

Run from `/Users/angerman/Projects/zw3rk/cabol-factor`. OCaml wrappers interpret source against installed libraries; they do not build. Evaluator subprocesses inside the Python probes also have timeouts. Raw evaluator stdout/stderr, return codes, emitted UPLC and size/cost fields are retained beside the scripts.

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes
R3=$P/r3
M=$R3/multiplicity
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc

timeout 10 "$PLUC" --version
timeout 25 python3 -B "$R3/check_freshness.py"
timeout 20 git diff --exit-code 84d7f125f HEAD -- src
timeout 20 git diff 4482d16c0 acf1ad2f8 -- src/uplc/optimize.ml src/uplc/optimize.mli test/backend/reg_factor_code_sharing.ml USAGE.md

timeout 120 sh "$P/run_ocaml.sh" "$M/probes.ml"
timeout 120 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$M/probes.ml"
timeout 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate.py"
timeout 120 sh "$P/run_ocaml.sh" "$M/opaque.ml"
timeout 120 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$M/opaque.ml"
timeout 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate-opaque.py"
timeout 180 sh "$P/run_ocaml.sh" "$M/small.ml"
timeout 180 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$M/small.ml"
timeout 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate-small.py"
timeout 120 sh "$P/run_ocaml.sh" "$M/budget.ml"
timeout 120 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$M/budget.ml"
timeout 150 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate-budget.py"
timeout 180 sh "$P/run_ocaml.sh" "$M/recursion.ml"
timeout 180 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$M/recursion.ml"
timeout 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate-recursion.py"
timeout 120 sh "$P/run_ocaml.sh" "$M/diagnostics.ml"
timeout 150 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$R3/public-loop/sample_loop.py"

# Two decisive full-O3 evaluations, independently reproducible without OCaml.
timeout 30 "$PLUC" --costs-stdout "$M/callback-twice-budget-32-o3-disabled.uplc" --arg '(con integer 29)'
timeout 30 "$PLUC" --costs-stdout "$M/callback-twice-budget-32-o3.uplc" --arg '(con integer 29)'

timeout 240 sh "$R3/cost-hygiene/run_ocaml.sh" "$R3/cost-hygiene/cost.ml"
timeout 240 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$R3/cost-hygiene/evaluate_cost.py"
timeout 240 sh "$R3/cost-hygiene/run_ocaml.sh" "$R3/cost-hygiene/hygiene.ml"
timeout 240 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$R3/cost-hygiene/run_ocaml.sh" "$R3/cost-hygiene/hygiene.ml"
timeout 240 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$R3/cost-hygiene/evaluate_hygiene.py"
timeout 240 sh "$R3/cost-hygiene/run_ocaml.sh" "$R3/cost-hygiene/guard/probes.ml"
timeout 240 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$R3/cost-hygiene/run_ocaml.sh" "$R3/cost-hygiene/guard/probes.ml"
timeout 240 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$R3/cost-hygiene/guard/evaluate_probes.py"

timeout 120s python3 scripts/cost/measure.py --bindir _build/install/default/bin --pluc "$PLUC" --out "$R3/corpus/measure.json" --case fc01-adabasic-port --case fc01-cabol-ref --case fc01-cardalog-port --case fc01-karda-port --case fc01-pascard-port --case fc03-adabasic-port
timeout 10s python3 -B "$R3/corpus/check_sample.py"
timeout 60s python3 scripts/cost/attribute.py --uplc "$R3/corpus/measure.json.work/fc03-adabasic-port.uplc" --context multisig_two --pluc "$PLUC" --tracer _build/default/src/tools/cost_trace/cost_trace_main.exe --timeout 20 --json-out "$R3/corpus/fc03-attribute.json"
timeout 60s python3 scripts/cost/attribute.py --uplc "$P/../../../cost-run/baseline-r6/measure.work/fc03-adabasic-port.uplc" --context multisig_two --pluc "$PLUC" --tracer _build/default/src/tools/cost_trace/cost_trace_main.exe --timeout 20 --json-out "$R3/corpus/fc03-baseline-attribute.json"

timeout 240 python3 -B "$R3/artifacts/audit.py" --structural-only
timeout 180 python3 -B "$R3/artifacts/catchup.py"
timeout 600 python3 -B "$R3/artifacts/sample.py"
timeout 90 sh "$P/run_ocaml.sh" "$R3/artifacts/live.ml"
timeout 90 env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$R3/artifacts/live.ml"
timeout 150 python3 -B "$R3/artifacts/measure_live.py"
timeout 60 env CABOL_DEBUG_UPLC_DISABLE=factor _build/install/default/bin/cabol compile test/contracts/loop_test.cabol -I copybooks -o "$R3/artifacts/loop-disabled.uplc" --source-map
timeout 60 sh "$P/run_ocaml.sh" "$R3/artifacts/loop-context.ml"
timeout 240 python3 -B "$R3/artifacts/measure_loop.py"
timeout 30 git show 18acd2ef4 -- src/uplc/optimize.ml
timeout 30 git diff 85352d76f HEAD -- test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc.map
```

The optional depth-50 campaign used `timeout 180 sh "$P/run_ocaml.sh" "$M/higher.ml"`, its factor-disabled counterpart, and `timeout 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$M/evaluate-higher.py"`. The 1 GiB limitation described above is preserved in the raw results. No setup/resource error is treated as runtime correctness evidence.

## Backlog

The introductory factoring comment at `src/uplc/optimize.ml:1838` still describes the superseded `2*(k+1)` charge and outright recursive refusal. Another recursion-set comment still mentions the removed proven-linear-continuation exemption. Update these comments when touching the guard; they are not additional blockers.

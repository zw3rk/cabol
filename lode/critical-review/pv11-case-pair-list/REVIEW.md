verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse. Reviewed **23c7e7bfc0b99a2795d4b65e03f0c58f3ce7a353**, branch `family/pv11-case-pair-list`, base **9484c7c8a**, on 2026-10-20. Scope: release-quality semantics review of the default O3 Pair/List rewrites, the scoped type judgement, reference/cost evaluation, production outcomes and fees, re-pins, and O0/O1/O2 compatibility.

The fresh production corpus preserves outcomes and lowers every measurable row's fee. Two required defects remain: name identity is discarded by the new analysis/substitution, allowing failure-to-success rewrites; and the new Pair/List evaluator fallback replays branch evaluation and overcharges. Both have independent executable counterexamples.

**Findings**

**F1 — required: use complete UPLC name identity throughout the new passes.**

Locations: `src/uplc/optimize.ml:1196`, `:1207`, `:1267`, `:1281`, `:1325`, `:1438`, `:1461`, `:1483`, `:1501`, `:1578`, `:1592`; interface `src/uplc/optimize.mli:84`.

`Name (text, unique)` identifies a variable. The new environment indexes only `text`; the projection recognizers and shadowing/substitution checks also discard `unique`. Two calls to `fresh_name "same"` produce distinct names, not a shadowing relationship. An inner binding with the same text can therefore give an outer variable the wrong type. This contradicts the existing exact-name optimizer substitution at `src/uplc/optimize.ml:111` and runtime lookup at `src/backend/eval_reference.ml:113`. It is not an artificial duplicate-identity AST: `Codegen_textual.fresh_cps_name` and `alpha_freshen` at `src/uplc/codegen_textual.ml:64` and `:78` retain text while assigning fresh uniques.

Minimal installed-pass counterexample, printed by the production `Uplc_pp`:

```text
(program 1.1.0
  [(lam same_0
     [(lam same_1
        (force [(force (builtin ifThenElse)) same_0
                  (delay (con integer 11)) (delay (con integer 22))]))
       (con bool False)])
    (con integer 0)])
```

`same_0` is an Integer. `same_1` is a different Bool variable. `ifthenelse_to_case` wrongly judges `same_0` Bool and produces `(force (case same_0 (delay 22) (delay 11)))`. Pluc changes from exit **6**, `Type mismatch: Expected bool constant`, to exit **0**, integer **22**. The equivalent list probe binds outer `same_0=True` and inner `same_1=[]`; the list guard falsely accepts the outer Bool, and a failing `nullList` becomes a successful nil branch returning unit.

The same mistake also corrupts projection replacement independently of type inference. Bind outer `same_0=True`, and inner `same_1` to `mkPairData (iData 10) (iData 20)`. The body adds the unwrapped `fstPair same_0` and `sndPair same_1`. Pair destructuring of `same_1` replaces **both** projections because their text matches. Pluc changes from an expected-pair failure to integer **30**. These three probes use genuine `fresh_name` results, existing installed optimizer functions, the production printer, and the fixed evaluator; they do not patch generated results.

A complete `optimize_at_level O3` counterexample also changes failure to **unit success**. It takes Data `d`; binds `same_0 = fstPair (unConstrData d)` and `same_1 = nullList (sndPair (unConstrData d))`; and uses each in multiple delayed `ifThenElse` branches so the ordinary beta pass retains their bindings. On `(con data (Constr 0 []))`, the original and the base O3 output both fail with expected-Bool; candidate O3 succeeds, **935596 CPU / 3560 memory**. Disabling `pv11case` restores the failure. This establishes an integrated O3 regression, not only an isolated helper failure.

`map_case_branch` has the same identity defect: a Pair(Bool,List Integer) branch with distinct same-text component names can incorrectly treat its Bool component as a list. `transparency-collision` changes expected-list failure to unit. `collision-pair-type` additionally changes a pair-builtin type error into a Case bounds error, although both still reject.

Evidence: [native_probes.ml](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/optimizer/native_probes.ml), [before/after pluc results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/optimizer/results.json), [baseline and gate controls](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/optimizer/o3-controls.json). The native Bool/List/Pair/full-O3 probes are `native-bool`, `native-list`, `native-pair`, and `native-full-o3`; the more general matrix also covers the case-component path. No public source-language verdict flip was found in the production corpus; this finding concerns the actual shared UPLC optimizer interface and its complete O3 pipeline.

Exact change list for F1:

1. Key the analysis environment by complete `Uplc_ast.name` identity, and update the exposed type-judgement interface as needed. Bind/remove only the exact name in beta redexes, ordinary lambdas, and Pair case components.
2. Carry the complete target name through projection/head/tail recognition, both projection counters, and both binder-substitution functions. Stop only at a lambda binding that exact target. Different uniques with identical text must remain distinct everywhere.
3. Add pluc-backed regressions for the native Bool/List/Pair/full-O3 counterexamples and the case-transparency alias, plus positive controls for true identical-name shadowing, fresh same-prefix inserted binders, and delayed/repeated captured reads. Preserve failure category where the original fails.

**F2 — required: apply case components as values without replaying branch syntax.**

Location: `src/backend/eval_reference.ml:1123`–`:1140` (`apply2`, used by both Pair and nonempty List cases and by the cost tracer).

The fast path handles a branch evaluating to two nested closures. For another valid branch, it evaluates the branch once, then falls back to evaluating `Apply (Apply (branch, Constant c1), Constant c2)` again. If the first closure body returns a builtin, that body is also replayed. This adds synthetic Apply/Constant steps and repeats actual work. A trace-returning-builtin branch records two saturated `trace` calls, while pluc `--trace` prints `TRACE: BRANCH` once.

The strongest probes feed **byte-identical source** to pluc and the tracer and construct compound values through ordinary builtins. For a Pair made with `mkPairData`, `(builtin equalsData)` is a valid single case branch. Both evaluators return False, but costs differ:

| Branch shape | pluc CPU / memory | Tracer CPU / memory |
|---|---:|---:|
| Pair: `equalsData` builtin | 1206189 / 1133 | 1286189 / 1633 |
| Pair: first lambda returns partial `equalsData` | 1254189 / 1433 | 1382189 / 2233 |
| Pair: trace returns builtin | 1345687 / 1665 | 1565185 / 2697 |
| List: `force mkCons` builtin | 242395 / 1064 | 338395 / 1664 |
| Pair: ordinary two-lambda control | 1302189 / 1733 | 1302189 / 1733 |
| List: ordinary two-lambda control | 338395 / 1664 | 338395 / 1664 |

The implementation comment acknowledges the fallback's extra plumbing charges, but requirement 4 asks for exact pluc charging on valid probes. The production two-lambda path passes; that does not qualify the newly added evaluator's other valid branch shapes.

Evidence: [evaluator summary and commands](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/evaluator/SUMMARY.md), [pluc/tracer results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/evaluator/results.json), [direct observed/unobserved reference values](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/evaluator/reference-results.json).

Exact change list for F2:

1. Apply already-evaluated component values with a value-application helper. Evaluate the selected branch and each closure body once. Do not replay source expressions or charge synthetic Apply/Constant syntax for machine-held values.
2. Preserve closure scopes, partial builtin application, lazy/force behavior, ordinary invalid-function failures, and the current exact charging of the compiler's two-lambda shape.
3. Add same-source pluc/tracer regressions for a bare builtin branch, first-lambda-to-builtin branch, traced variants, List `mkCons`, and the two-lambda controls. Require matching returned values, one trace occurrence, and exact CPU/memory.

After the fixes, rerun the affected optimizer/evaluator probes and integrated measure/guard/fee/trace comparisons. Update pins only for resulting verified artifact changes. No additional feature or architecture change is requested.

**Probe tables**

Evidence root:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes`

All external evaluator invocations use **`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`**, version **0.2.0**, SHA-256 **83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8**. Compiler, tracer and protocol-parameter hashes are in `campaign/provenance.json`. The supplied binaries and bytecode libraries were used as-is. No dune, lake, compiler build, commit, push, publication, or deployment was run. Only this dossier and files under the designated probe directory were written.

| Independent check | Coverage | Result | Evidence under root |
|---|---:|---|---|
| Fresh full `measure.py` vs requested base | 201 rows | 0 status/verdict/reject-kind/error/returncode/diagnostic differences | `campaign/measure.json`, `measure-comparison.json` |
| Fresh vs author's **round-2** campaign | 201 rows, 66 UPLC artifacts | Outcomes, sizes, metrics and UPLC hashes match; 66/66 actual UPLC files byte-identical | `campaign/author-comparison.json` |
| Fresh full `guard.py matrix` vs base | 71 cases, 8963 cells | compare exit 0, no flips or rejection-kind changes | `campaign/matrix.json`, `matrix-comparison.json`, `matrix-summary.json` |
| Five locked FC01 language matrices | 118 cells each | All equal to CABOL, including rejection kinds | `campaign/matrix-equal.json` |
| Additional malformed production inputs | 10 changed programs, 1476 paired rows / 1319 distinct program-input pairs | 0 differences or experiment errors | `malformed/RESULTS.md`, `summary.json`, `totals.json` |
| Current tracer vs fresh pluc | 84 accepting rows | 84/84 exact CPU/memory and unit outcome | `campaign/trace-comparison.json`, `traces/` |
| Current tracer on base artifacts vs fresh pluc | 84 accepting rows | 84/84 exact CPU/memory and unit outcome | `campaign/baseline-trace-comparison.json`, `baseline-traces/` |
| Scoped optimizer and substitution probes | 50 before/after pairs | 40 preserve values/failures; 9 failure-to-success flips and 1 changed failure diagnostic, all F1 identity variants | `optimizer/results.json`, `probes.ml`, `native_probes.ml` |
| Base/gated complete-O3 counterexample controls | 2 | Both retain original expected-Bool failure | `optimizer/o3-controls.json` |
| Evaluator case behavior | 153 cases | 0 success/failure mismatches; direct reference values checked | `evaluator/results.json`, `reference-results.json` |
| Successful primitive tracer comparisons | 46 | 34 exact; 12 fallback mismatches (F2); all 12 compiler-shaped probes exact | `evaluator/summary.json` |
| Re-pin main sample | 10 changed programs, 16 artifacts, four categories | Old/new pins reproduced; pair/list-disabled candidate restores base | `repins/results.json`, `SUMMARY.md` |
| O0/O1/O2 | Five languages × three levels | 15/15 text/map pairs equal base; gates have no effect | `repins/results.json` |
| Cell-evidence structural comparison | 53 implementation records | Only 1456 digest and 53 byte-count leaves differ | `repins/cell_evidence-diff.json` |

The 201 measurement rows comprise **84 accepts, 112 rejects, five excluded gaps**. The five exclusions have no authentic contexts and remain exclusions. The 71 guard cases include those five excluded cases and 66 executable cases. Failed executions emit no pluc CPU/memory in this harness: fees are comparable on **84 rows**, and primitive failure-path charging remains unverified.

| Language | Guard cases including exclusions | Guard cells | Differences |
|---|---:|---:|---:|
| AdaBasic | 15 | 1712 | 0 |
| CABOL | 10 | 1304 | 0 |
| CardaLog | 17 | 1988 | 0 |
| Karda | 15 | 2033 | 0 |
| PasCard | 14 | 1926 | 0 |

Fees use exactly `witness_bytes*44 + memory*0.0577 + cpu*0.0000721`, summed over accepting context rows. These are the pinned model scores, not submitted transaction fees. **0 of 84 comparable row fees rise; all 84 fall.** The 112 rejecting rows have no complete execution metrics, so no numeric rejecting fee is invented. Per-row calculations are in `campaign/fee-per-row.json`.

| Language | CPU before → after | Memory before → after | Witness bytes before → after | Fee before → after | Fee change |
|---|---:|---:|---:|---:|---:|
| adabasic | 276,759,179 → 225,046,678 | 922,445 → 881,409 | 11,281 → 10,883 | 569,543.41 → 545,935.16 | -4.15% |
| cabol | 282,126,126 → 198,694,924 | 952,539 → 836,807 | 9,533 → 8,334 | 494,754.79 → 429,305.67 | -13.23% |
| cardalog | 276,828,803 → 221,220,073 | 935,715 → 876,799 | 10,995 → 10,452 | 557,730.11 → 526,429.27 | -5.61% |
| karda | 276,339,781 → 227,145,099 | 925,449 → 885,149 | 11,215 → 10,821 | 566,782.51 → 543,574.26 | -4.09% |
| pascard | 245,893,238 → 203,485,018 | 821,686 → 790,238 | 10,131 → 9,831 | 510,904.18 → 492,832.00 | -3.54% |

| Language | Fee delta from CPU | From memory | From size | Total delta (lovelace) |
|---|---:|---:|---:|---:|
| adabasic | -3,728.47 | -2,367.78 | -17,512.00 | -23,608.25 |
| cabol | -6,015.39 | -6,677.74 | -52,756.00 | -65,449.13 |
| cardalog | -4,009.39 | -3,399.45 | -23,892.00 | -31,300.84 |
| karda | -3,546.94 | -2,325.31 | -17,336.00 | -23,208.25 |
| pascard | -3,057.63 | -1,814.55 | -13,200.00 | -18,072.18 |

The added malformed-input probes use two changed programs per language. Each artifact's change from base is enforced by the probe. They check wrong Data kinds, tags, missing/extra fields, datum/Maybe/reference faults, malformed list elements, combined early/late faults, and 34-element late-match signer lists. Of 1476 paired rows, 351 return unit, 787 reject by evaluator fault, and 338 reject by explicit check. Status, verdict, rejection kind, return code, successful value, and normalized failure message all agree. Raw source-coordinate differences are recorded separately.

| Changed program | Additional paired rows | Distinct arguments | Differences |
|---|---:|---:|---:|
| fc01-adabasic-port | 148 | 123 | 0 |
| fc01-cabol-ref | 76 | 72 | 0 |
| fc01-cardalog-port | 148 | 123 | 0 |
| fc01-karda-port | 148 | 123 | 0 |
| fc01-pascard-port | 148 | 123 | 0 |
| fc05-adabasic-port | 165 | 158 | 0 |
| fc05-cabol-ref | 148 | 123 | 0 |
| fc05-cardalog-dispatch | 165 | 158 | 0 |
| fc05-karda-port | 165 | 158 | 0 |
| fc05-pascard-vault | 165 | 158 | 0 |

Evaluator cardinality probes cover Pair/List/Unit/Bool with zero through four branches, integers with 0–3 branches and negative/out-of-range/huge values through ±2^127, wrong-type scrutinees, binding order, unchosen errors, delays, captured values and traced bodies. Pair requires one branch; List accepts one or two with cons first and nil second; Integer indexes without argument application; Unit takes exactly one; False accepts one or two, True exactly two. No cardinality/value counterexample was found. Of 153 cases, 107 fail without external cost lines; successful costs expose F2. Some primitive constant fixtures use equivalent bare-component/nested-`con` spellings for the existing pluc/tracer parser dialects; the F2 reproductions and compiler-shaped controls use the exact same source and builtin-produced compounds.

The ten main re-pin samples are below. Fresh base binaries independently reproduce the base pins, fresh candidate binaries reproduce the candidate pins, and `CABOL_DEBUG_UPLC_DISABLE=pv11pair,pv11list` restores base bytes in all ten programs. Source maps normalize only their output `file` field. The older `pv11case` guard extension is present in the gated candidate; it causes no extra movement in this sample.

| Changed pin/program | Categories checked | Attribution |
|---|---|---|
| examples/aiken/hello_world.uplc | Example + map | Exact old/new pins; gates restore base |
| examples/complex/amm_pool.uplc | Example + map | Same |
| examples/plutarch/stake_validator.uplc | Example + map | Same |
| examples/scalus/htlc_contract.uplc | Example + map | Same |
| test/golden/array_assign_dynamic_test.uplc | UPLC golden | Same |
| test/golden/bls_pairing_smoke.uplc | UPLC golden | Same |
| test/golden/hash_preimage.uplc | UPLC golden | Same |
| test/golden/marketplace_listing.uplc | UPLC golden | Same |
| test/contracts/simple_array.uplc | Contract + map | Same |
| test/golden/sourcemaps/simple/simple.pretty.uplc.golden | Sourcemap golden + map | Same |

An extra four-language parity-metadata sample reproduces all **candidate** pins and restores actual base output with the gates, but the old inventory pins were already stale at base. Fresh base lengths are PasCard 57333 vs pinned 62446, AdaBasic 9277 vs 9922, CardaLog 15582 vs 16391, Karda 5494 vs 6002. Those extra metadata re-pins also correct an old inventory inconsistency; they cannot honestly be described as entirely caused by PV11b. This is nonblocking and separate from the ten clean attribution samples. Evidence: `repins/inventory-results.json`; `test/family/language_sample_parity.json` around lines 289, 484, 676, 789.

**What I checked**

Read the applicable agent instructions, bounded refinement guidance, author orders/reports for both rounds, prior PV11 review dossiers, the complete `src`/`scripts` diff, optimizer/type/substitution/traversal code, builtin arities and force counts, evaluator case/application code, cost/guard harnesses, and the affected pin paths. The new pass calls at `src/uplc/optimize.ml:1693`–`:1694` are only in O3; branches O0/O1/O2 at `:1648`–`:1663` are unchanged. The compatibility sample uses authentic CLI compiles of all five locked FC01 sources at each level.

| Type/rewrite rule reviewed | Assessment and discriminating evidence |
|---|---|
| Constants, including element/component annotations | Result types follow the annotated well-formed constants; primitive constant evaluation checked. Existing nested-constant printer/parser limitations are not claimed fixed here. |
| Exactly saturated builtin results | Reviewed every `static_arity` and `static_builtin_result` arm against existing arities/result semantics, including polymorphic force counts. Fixed-result builtins may fail on bad arguments; their result type is conditional on successful evaluation, and the argument computation remains in place. |
| Pair/list component propagation | `unConstrData`, `unMapData`, `unListData`, projections, `headList`/`tailList`/`dropList`/`mkCons`, `Trace` and `ChooseUnit` rules inspected. No separate result-type mapping defect found; name identity remains F1. |
| Beta-redex binding and nested scope | Argument still evaluates before body; failing/error and nonterminating arguments retain failure. The omega probe hits pluc's own resource limit on both sides. Name-keying is unsound: F1. |
| Unknown lambda parameters and real shadowing | Ordinary parameters remain unknown; identical target binders stop substitution. Negative probes remain unchanged; distinct same-text names must not be treated as shadowing (F1). |
| Force/Delay and Case result typing | A forced Delay uses its body type; bare values/functions remain unknown where appropriate. Mixed-type Case branches stay unknown; same-type branches infer their common result. A branch that cannot accept supplied fields can still fail, without yielding a different successful result type. |
| Pair case transparency | Component types are available under both branch binders. Positive nested-list probe succeeds identically; aliased text with different uniques exposes F1. |
| Pair destructuring order and captures | With a genuinely known Pair, the added variable case cannot fail and runs after E. Captured projections under delays/lambdas/repeated calls keep values; early-error probes keep their diagnostic after location normalization. Same-prefix fresh a/b binders and located wrappers pass. Replacing the wrong exact variable violates this argument (F1). |
| Profitability trigger | Actual implementation is ≥2 total projections and ≥1 unconditional-position projection, the author's measured extension of the original threshold. Corpus fees independently pass; no universal fee theorem is inferred from the counter. |
| List case ordering, force, later reads | Empty/1/2/32-element lists, singleton-tail failure, selected empty-branch failure, bare/forced cases, repeated delayed/lambda reads, genuine shadowing and inserted h/t prefix hygiene preserve values/failures. Nonvariable/unknown/wrong-type scrutinees and one-branch Bool cases stay unconverted. False-list typing from aliases remains F1. |
| Evaluator and charging | Direct observed/unobserved reference results and fixed-pluc branch/cardinality probes checked; production two-lambda costs exact. Generic branch application fails charging/effect parity: F2. |

Main commands, all from the reviewed worktree; `P` is the exact evidence root above, `W=/Users/angerman/Projects/zw3rk/cabol-pv11b`, `B` is the supplied `scratchpad/takeover/pv11/final-r2`, and `E` is the fixed absolute pluc path above:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 7200 direnv exec "$W" python3 -B scripts/cost/measure.py --bindir "$W/_build/install/default/bin" --pluc "$E" --out "$P/campaign/measure.json" --work "$P/campaign/measure.work" --parameters "$B/parameters.json"
PYTHONDONTWRITEBYTECODE=1 timeout 7200 direnv exec "$W" python3 -B scripts/cost/guard.py matrix --bindir "$W/_build/install/default/bin" --pluc "$E" --out "$P/campaign/matrix.json" --work "$P/campaign/matrix.work" --parameters "$B/parameters.json"
direnv exec "$W" python3 -B scripts/cost/guard.py compare "$B/matrix.json" "$P/campaign/matrix.json" --out "$P/campaign/matrix-comparison.json"
direnv exec "$W" python3 -B scripts/cost/guard.py equal "$P/campaign/matrix.json" --case locked-fc01-cabol --case locked-fc01-pascard --case locked-fc01-adabasic --case locked-fc01-karda --case locked-fc01-cardalog --reference locked-fc01-cabol --json "$P/campaign/matrix-equal.json"
direnv exec "$W" python3 -B "$P/campaign/analyze.py"
direnv exec "$W" python3 -B "$P/campaign/trace_baseline.py"
direnv exec "$W" python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/optimizer/probes.ml"
direnv exec "$W" python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/optimizer/native_probes.ml"
direnv exec "$W" python3 -B "$P/optimizer/evaluate.py"
direnv exec "$W" python3 -B "$P/evaluator/probe.py"
direnv exec "$W" python3 -B "$P/evaluator/reference.py"
direnv exec "$W" python3 -B "$P/malformed/review_malformed.py"
direnv exec "$W" python3 -B "$P/repins/check.py"
direnv exec "$W" python3 -B "$P/repins/inventory.py"
```

The OCaml commands interpret supplied scripts against existing installed `.cma` files; they build nothing. `analyze.py` invokes the actual `attribute.py` entry point with the fixed `--pluc`, writes each trace/cross-check, and independently calculates all row fees. All commands completed with exit 0; diagnostic results inside the adversarial matrices intentionally include the failing oracle programs. The initial attempt to pass `--out` to `guard equal` was a CLI usage error and was corrected to its documented `--json` flag; the successful command/result above is the evidence.

The auxiliary baseline executable tree is `/Users/angerman/Projects/zw3rk/cabol-pv11`, HEAD `e8ab01847`, with no `src`/`scripts` changes from the requested base. Its outputs independently reproduce the ten sampled base pins; provenance is in `repins/results.json`. Base and `pv11case`-disabled complete-O3 counterexample controls were generated with `optimizer/o3_control.ml`; their fixed-pluc failures are in `optimizer/o3-controls.json`.

Limits: I did not rebuild or rerun the author's full language/backend test aliases or every golden. O0/O1/O2 and re-pin claims are limited to the samples listed, plus the unchanged lower-level optimizer branches and structural evidence audits. The general optimizer matrix uses a small correct constant-literal serializer where the existing production printer emits a nested-constant dialect pluc rejects; the four `native-*` F1 counterexamples use the production printer unchanged, so the release-blocking result does not rely on that workaround. The F2 same-source cases similarly avoid the primitive parser dialect difference. Five declared corpus gaps, failed-path cost availability, and the pre-existing permissive reference-force boundary remain explicit limits. No production-source-language outcome difference was observed, and no such claim is needed to reproduce F1 or F2.

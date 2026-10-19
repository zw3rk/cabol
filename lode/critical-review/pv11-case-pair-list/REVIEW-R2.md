verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 2. Author: muse. Reviewed **1b4983495c154da26a31f5dbf18480ea4b8ad988**, branch `family/pv11-case-pair-list`, on 2026-10-20. Scope is the requested F1/F2 fixes and default-output/value samples. The supplied binaries and installed OCaml libraries were used without building.

**Findings**

**F1 remains open: identical-name Pair components leave a hidden type binding that a later shadow exposes.**

The original same-text/different-unique counterexamples now pass. I found no remaining text-only name comparison in `git diff 23c7e7bfc HEAD -- src/uplc`. However, true shadowing is still unsound at `src/uplc/optimize.ml:1327`–`:1329`:

```ocaml
let env' =
  (bn, tb) :: (an, ta)
  :: List.remove_assoc an (List.remove_assoc bn env)
```

When `an = bn` as complete names, this inserts two entries for that identity. Initially the second component correctly wins. A third ordinary lambda with the same identity calls `List.remove_assoc` at `:1284`, which removes only the first entry. The first component's type becomes visible inside an unknown parameter's scope. The unknown-argument beta path at `:1270` has the same problem.

Minimal pluc-accepted before term (all three binders deliberately have the **same exact identity**, so this is genuine lexical shadowing):

```text
(program 1.1.0
  [(case (con (pair bool (list integer)) (True, []))
     (lam same_0 (lam same_0 (lam same_0
       (force [[[(force (builtin ifThenElse)) same_0]
                  (delay (con integer 11))]
                  (delay (con integer 22))])))))
    (con integer 0)])
```

The innermost `same_0` holds Integer `0`. Both `ifthenelse_to_case` and the complete `optimize_at_level O3` incorrectly infer Bool from the first Pair component and replace its `ifThenElse` by a case. Fixed pluc changes from exit **6**, `Type mismatch: Expected bool constant`, to exit **0**, integer **22**, **192100 CPU / 1300 memory**. The installed reference evaluator independently observes the same failure-to-success change on the actual before/after ASTs.

| Additional probe | Before | Current pass output |
|---|---|---|
| `extra-case-third-lambda-exact-shadow` | Expected-Bool failure | Integer 22 |
| `extra-case-third-lambda-exact-shadow-o3` | Expected-Bool failure | Integer 22 |
| `extra-case-beta-unknown-exact-shadow` | Expected-Bool failure | Integer 22 |
| `extra-case-third-lambda-list-shadow` | Expected-list failure | Unit success |

The List variation uses Pair(List Integer, Bool) and a third same-identity parameter containing Bool `True`. It inherits the hidden List type, so a failing `nullList` becomes a successful nil branch. This is the remaining F1 shadowing requirement; no production-source-language flip was observed in the sampled corpus.

Exact required change list:

1. Build the Pair component environment by sequential replacement on complete name identity, so the second binder replaces the first when they are identical. For example:

   ```ocaml
   let env_a = (an, ta) :: List.remove_assoc an env in
   let env' = (bn, tb) :: List.remove_assoc bn env_a in
   ```

   Preserve the invariant that the internally threaded environment contains at most one entry per complete name. Ordinary lambdas and beta redexes with unknown arguments must hide all earlier type information for their exact parameter.
2. Add pluc-backed regressions for the four probes above, including full O3 and both ordinary-lambda and unknown-beta shadowing. Require the original failure category/diagnostic to survive. Retain the passing distinct-unique, second-component shadowing, capture, and inserted-binder hygiene controls.

Evidence under the probe root defined below: `optimizer/extra.ml`, `optimizer/results.json`, `optimizer/shadow-reference.json`, and the four named `*-before.uplc` / `*-after.uplc` pairs. These terms come from the installed optimizer functions. Their serializer only supplies pluc's accepted compound-constant literal spelling; it does not reconstruct or patch optimizer results. Direct AST evaluation provides a separate check.

**F2 is resolved in the requested branch-replay scope.**

`apply2` evaluates the selected branch once and applies its components as values. `apply_value` retains the explicit Apply arm's closure-body evaluation, partial accumulation, saturation callback, unsupported-builtin boundary, instrumented `ifThenElse` handling, `ChooseData` handling, and invalid-function failures. `KApply` remains at the real Apply node; case components introduce no synthetic Apply/Constant charges.

The original evaluator matrix has **153/153 matching verdicts** and **46/46 exact successful CPU/memory comparisons**, including all formerly mismatched fallback shapes. Direct observed and unobserved reference values agree on the required probes: False for the Pair comparisons and Data list `[I 7, I 11, I 13]` for List reconstruction. All six traced matrix rows show **one** external trace and **one** reference trace saturation.

| Same-source branch | pluc and current tracer CPU / memory |
|---|---:|
| Pair bare `equalsData` | 1206189 / 1133 |
| Pair first lambda returns partial `equalsData` | 1254189 / 1433 |
| Pair trace returns builtin | 1345687 / 1665 |
| Pair first lambda returns traced builtin | 1393687 / 1965 |
| List bare `force mkCons` | 242395 / 1064 |
| Pair two-lambda control | 1302189 / 1733 |
| List two-lambda control | 338395 / 1664 |

I also interpreted the prior evaluator source at `23c7e7bfc` as a compatibility control and compared it with the installed current evaluator on **52 explicit-Apply probes**. All 52 legacy results match. All **468 observed runs** (nine budgets per probe) match in result and the entire step/push/pop/saturation event sequence. Coverage includes forced/delayed and partial `ifThenElse`, captured values, strict argument failures, integer/trace saturation, returned partial builtins, unsupported saturation, constant/delay function failures, and all five supported Data kinds through the backend's existing `ChooseData` convention.

Evidence: `evaluator/results.json`, `evaluator/reference-results.json`, `apply/terms.json`, `apply/compat.ml`, `apply/compat-results.json`, `apply/compat-summary.json`.

**What I checked**

Probe root (`P`):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/r2
```

| Check | Result | Evidence under P |
|---|---|---|
| Original native Bool/List/Pair/full-O3 and case-transparency probes, plus original broader optimizer matrix | **50/50** preserve values/failures; native failures retain expected Bool/List/Pair diagnostics | `optimizer/results.json`, `probes.ml`, `native_probes.ml` |
| Further identity/shadowing controls | Five pass; four additional failure-to-success cases above. Combined **55/59** preserve outcomes | `optimizer/extra.ml`, `shadow-reference.json` |
| Complete changed UPLC source inspection | Full-name lookup, beta bind/drop, ordinary-lambda drop, Pair components, recognizers, both counters and substitutions reviewed. Remaining defect is duplicate exact-name entries | `uplc.diff` |
| True shadowing, fresh same-prefix Pair/List binders, delayed/repeated captures, source wrappers | Original controls pass; third-binder shadowing exposes remaining F1 | `optimizer/results.json` |
| Evaluator source and branch matrix | F2 replay removed; all 46 successful costs exact | `eval.diff`, `evaluator/results.json` |
| Apply compatibility with prior implementation | 52 legacy results and 468 observed result/event sequences equal | `apply/compat-results.json` |
| Fresh default compile against committed sample pins, all five languages | Four language inventory length/SHA-256 pins match; CABOL `examples/aiken/hello_world.uplc` matches byte-for-byte; its map matches after normalizing only output `file` | `production/goldens.json` |
| Fresh FC01 and FC05 default compiles, two programs per language | **10/10** UPLC files byte-identical to the prior review campaign at `23c7e7bfc`; all recorded sizes/CPU/memory/hashes equal | `production/comparisons.json`, `measure.work/` |
| FC01/FC05 value sample against requested `pv11/final-r2` | **44 rows**, 19 unit accepts and 25 check rejections; zero status/verdict/rejection-kind/error/returncode/diagnostic differences | `production/measure.json`, `comparisons.json` |
| Five locked FC01 matrices against the same baseline | **590 cells**, 240 accepts and 350 check rejections; compare exits 0, `no flips` | `production/matrix.json`, `matrix-baseline-sample.json`, `matrix-comparison.json` |
| Current tracer against fresh pluc on accepting production sample | **19/19** exact CPU/memory and unit outcome | `production/trace-comparison.json`, `traces/` |

The prior review campaign is `P/../campaign` (`pv11b-probes/campaign`). Its recorded HEAD is `23c7e7bfc0b99a2795d4b65e03f0c58f3ce7a353`. This is the pre-fix Pair/List output control. The earlier `scratchpad/takeover/pv11/final-r2` is a separate baseline for outcomes; the byte-identity check uses the pre-fix Pair/List output control.

The committed non-CABOL samples are `canonical_claim_v2.pascard`, AdaBasic and Karda `shared_signer`, and CardaLog `bounded_auth`, selected by `test/family/language_sample_parity.json`. The production value sample uses the public CardaLog family-diagnostic route where its manifest requires that route. All outputs are fresh files in P.

Main successful replay commands, from `W=/Users/angerman/Projects/zw3rk/cabol-pv11b`; `E=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`; `B` is the supplied `scratchpad/takeover/pv11/final-r2` directory. Python ran with `PYTHONDONTWRITEBYTECODE=1` and `-B`:

```sh
timeout 180 python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/optimizer/probes.ml"
timeout 180 python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/optimizer/native_probes.ml"
timeout 180 python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/optimizer/extra.ml"
timeout 240 python3 -B "$P/optimizer/evaluate.py"
timeout 300 python3 -B "$P/evaluator/probe.py"
timeout 90 python3 -B "$P/evaluator/reference.py"
timeout 180 python3 -B "$P/optimizer/run_ocaml.py" "$W" "$P/apply/compat.ml"
timeout 240 python3 -B "$P/apply/external.py"
timeout 600 python3 -B scripts/cost/measure.py --bindir "$W/_build/install/default/bin" --pluc "$E" --out "$P/production/measure.json" --work "$P/production/measure.work" --parameters "$B/parameters.json" --case fc01-adabasic-port --case fc01-cabol-ref --case fc01-cardalog-port --case fc01-karda-port --case fc01-pascard-port --case fc05-adabasic-port --case fc05-cabol-ref --case fc05-cardalog-dispatch --case fc05-karda-port --case fc05-pascard-vault
timeout 600 python3 -B scripts/cost/guard.py matrix --bindir "$W/_build/install/default/bin" --pluc "$E" --out "$P/production/matrix.json" --work "$P/production/matrix.work" --parameters "$B/parameters.json" --case locked-fc01-cabol --case locked-fc01-pascard --case locked-fc01-adabasic --case locked-fc01-karda --case locked-fc01-cardalog
timeout 60 python3 -B scripts/cost/guard.py compare "$P/production/matrix-baseline-sample.json" "$P/production/matrix.json" --out "$P/production/matrix-comparison.json"
timeout 300 python3 -B "$P/production/trace_sample.py"
```

These runners exit 0; adversarial oracle-program exits are recorded inside their JSON, including the four required failures above. `matrix-baseline-sample.json` selects only the same five cases from B without altering their rows. Binary paths/hashes and initial clean status are in `provenance.json`; hashes and HEAD were rechecked unchanged after probing. The fixed pluc is version 0.2.0, SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.

Limits: this is the requested bounded review, not a new full corpus/golden/fee qualification. The extra external Apply extension also records existing reference-evaluator boundaries: two raw undelayed-if verdict differences, four partial/undelayed-if cost differences, and five trace-count differences, with overlap. Every affected probe has identical prior/current observed events and results; the Apply refactor preserves those behaviors. `ChooseData` compatibility uses the backend's existing seven-argument convention rather than claiming standard external-builtin conformance. Failed pluc executions provide no total costs, so failure-path charging is checked for prior/current event preservation, not asserted exact against absent totals. The original general optimizer/primitive constant fixtures retain their documented printer/parser literal adaptation; the original native F1 probes and successful same-source F2 probes require none.

No dune, lake, build command, commit, push, or deployment was run. Only this dossier and probe files under P were modified.

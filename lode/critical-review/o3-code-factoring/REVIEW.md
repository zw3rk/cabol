verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1; author: muse. Reviewed HEAD `17475709447af88db3a9f4c081342e8191eed5a7` against integration `85352d76f`, on `family/o3-code-factoring`, as a release-quality semantics review. No builds or commits. The corpus result is reproducible, but the pass does not meet its profitability and exported-pass hygiene contracts. All fee comparisons use `witness_bytes*44 + memory*0.0577 + cpu*0.0000721`.

F1 [P1] — The CEK guard counts syntax, not recursive execution.

`src/uplc/optimize.ml:2081` computes added steps as `count * factor_steps_per_call k_cost`. The walk at `:2030` traverses lambda bodies without tracking reentry, and the justification at `:1843` assumes each reached site executes once. A site in a recursive validator loop executes repeatedly; the script-byte saving is paid only once. The margin cannot cover an unbounded multiplier.

This reproduces through the installed **public CABOL CLI**, with default O3, using `hot-loop.cabol`: two identical arithmetic expressions inside a 100-iteration `PERFORM VARYING`. Compile once normally and once with `CABOL_DEBUG_UPLC_DISABLE=factor`, then evaluate both with the authentic harness context `fc00_byte`. Both accept. Factoring changes witness bytes **559 → 529**, CPU **353,471,079 → 363,119,079**, memory **999,194 → 1,059,494**, and fee **107,734.7585959 → 110,589.6893959** lovelace (**+2,854.9308**, +2.65%). Full-O3 UPLC loop probes independently cross from fee savings at 10 iterations to increases at 100 and 1,000.

Required change: account for dynamic call multiplicity, including recursive/reentered lambda bodies. Decline a candidate on an unbounded/unknown hot path unless a conservative execution bound proves its full added fee is covered. Include the definition-binding overhead. Replace the once-per-site claim in the comment and add a public-loop regression with the pinned evaluator and fee formula.

F2 [P1] — `Marshal` sizes allow the size-driven pass to grow scripts.

`src/uplc/optimize.ml:1881`–`:1889` estimates Data/list/pair constants using OCaml `Marshal.to_string`, which is unrelated to their Flat encoding. The 48-bit margin is not an error bound. A very small list constant is substantially overestimated.

`marshal-small-list` is the closed, accepting program `(case True [add (headList []) (headList [])] unit)` (the actual pluc syntax is saved in the probe). The failing branch is unselected. Both the exported pass and **full O3** factor its two `headList []` expressions. Against factor-disabled O3, Flat bytes grow **19 → 22**, witness bytes **21 → 24**, CPU **48,100 → 96,100**, memory **400 → 700**, and fee **950.54801 → 1,103.31881** lovelace. Both return unit. This is genuine emitted-script growth, not pretty-print length or an evaluator/setup failure.

Required change: use a Flat-aware constant/term size calculation, or a conservative whole-output size check that rejects growth, including variable-index widths and encoding alignment. Do not use an OCaml Marshal representation as evidence of serialized savings. Add this small-list regression and structured Data/list/pair boundary cases.

F3 [P2; exported pass] — A prelude name may be rebound between the definition and an occurrence.

`src/uplc/optimize.ml:2059` removes every peeled prelude name from the parameter set without resolving the binder at each occurrence. Complete **name** equality does not establish complete **binding** identity when the same exact name is shadowed. For `let p = force headList in let p = 29 in big(p) + big(p)`, the two original occurrences see the inner integer. The shared definition instead sees the outer builtin.

`prelude-exact-shadow`: the exported pass changes pluc result **integer 410 → exit 6, `Type mismatch: Expected integer constant`**. Names here use high explicit uniques and do not collide with generated fresh names. Ordinary full O3 folds this particular scalar example before factoring and preserves 410; this finding is scoped to the exported pass's unrestricted term input, not a claimed public-source miscompile. `optimize.mli:108` documents no globally-distinct-binder precondition.

Required change: retain a prelude name free only if every matched occurrence resolves it to the peeled binder. Otherwise pass its occurrence-site value as a parameter, or refuse the candidate. Add exact prelude-shadowing coverage, alongside the existing ordinary multi-prelude case.

F4 [P2; caller-supplied names] — Freshness depends on allocator state that the exported API neither checks nor documents.

`src/uplc/optimize.ml:2195` and `:2203` call `fresh_name` without avoiding names already in the term. `src/uplc/uplc_ast.ml:221` increments a counter; it does not inspect existing names. With an explicit input binder `Name("factor", 0)` and a fresh/reset allocator, the new shared `factor_0` is shadowed by the original binder at both calls.

`fresh-name-collision-open` uses `(lam factor_0 (big(factor_0) + big(factor_0)))`, applied **after optimization** by pluc `--arg '(con integer 29)'`. Original and factor-disabled O3 return **410**. Both the exported pass and full O3 return **exit 6, `Type mismatch: Cannot apply constant value`**. All variants remain closed: a free-variable check alone misses the capture. This is a valid caller-supplied named term. It is **not** evidence that the current compiler-generated name supply is stale; normal compiler allocation avoids this particular input condition.

Required change: allocate factoring names and parameters disjoint from all input names (including free names), or establish and enforce the allocator-ownership precondition at the exported entry points. Test both the new function name and parameter-name collisions. The present unconditional hygiene claim is too strong.

Exact revision list: fix F1's execution-frequency guard; fix F2's serialization-size guard; make the prelude exclusion binding-aware (F3); enforce the name-supply contract (F4); add the stated regressions; then rerun the relevant integrated measure/matrix/tracer/map checks and regenerate only pins changed by those fixes. No unrelated compiler or evaluator rewrite is requested.

Probe tables follow. Every independent semantic probe and Flat encoding used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (`pluc version 0.2.0`). OCaml scripts load existing installed libraries; `#mod_use` interprets the reviewed source to compare it with the installed exported pass. They do not build a library or executable.

Probe root: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes`. Reproducers and raw stdout/stderr: [probes.ml](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/probes.ml), [probe-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/probe-results.json), [hot-loop.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/hot-loop.cabol), [sample_loop.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/sample_loop.py), [hot-loop-cli-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/hot-loop-cli-results.json) .

| Adversarial probe | Exported factor pass | Full O3 |
|---|---|---|
| `closed` | Same value | Same value |
| `open-two-params` | Same value | Same value |
| `different-unique` | Same value; no merge | Same value |
| `exact-shadow-across-scopes` | Same value | Same value |
| `free-bound-between-definition-and-use` | Same value | Same value |
| `shadow-inside-candidate` | Same value | Same value |
| `alpha-bound-names` | Same value | Same value |
| `unselected-failing` | Same value | Same value |
| `selected-failing` | Same failure kind/message | Same failure kind/message |
| `under-delay` | Same value | Same value |
| `under-lambda` | Same value | Same value |
| `case-branch-application` | Same value | Same value |
| `located` | Same value | Same value |
| `tiny` | Same value; unchanged | Same value |
| `multi-prelude` | Same value | Same value |
| `prelude-exact-shadow` | 410 → builtin type fault | Same value (folded before factor) |
| `nested-candidates` | Same value | Same value |
| `marshal-small-list` | Same value | Same value |
| `marshal-small-pair` | Same value | Same value |
| `hot-loop-1` | Same value | Same value |
| `hot-loop-10` | Same value | Same value |
| `hot-loop-100` | Same value | Same value |
| `hot-loop-1000` | Same value | Same value |
| `fresh-name-collision` | 410 → application type fault | Same value |
| `fresh-name-collision-open` | 410 → application type fault | 410 → application type fault |
| `different-unique-failure` | Same failure kind/message | Same failure kind/message |
| `unselected-error` | Same value | Same value |
| `selected-error` | Same failure kind/message | Same failure kind/message |
| `iteration-64` | Same value; 64 definitions, closed | Same value |

Selected Error remains a check failure and selected head-of-empty-list remains a builtin failure. Failure-message comparison strips only the generated filename/line/column prefix; raw diagnostics are retained. Unselected failing occurrences remain unevaluated. All 29 installed direct-pass outputs match the interpreted reviewed source. All closed probes have no post-pass free variables, including the multi-round/nested cases. The iteration stress has 70 independent candidates and stops at 64 without changing value.

| Profitability probe | Witness bytes, factor off → on | Fee, factor off → on (lovelace) | Delta |
|---|---:|---:|---:|
| Full O3 `marshal-small-list` | 21 → 24 | 950.54801 → 1,103.31881 | +152.77080 |
| Full O3 `hot-loop-1` | 118 → 88 | 6,098.39925 → 4,840.71165 | -1,257.68760 |
| Full O3 `hot-loop-10` | 118 → 88 | 13,047.89619 → 12,164.08299 | -883.81320 |
| Full O3 `hot-loop-100` | 119 → 89 | 82,586.86563 → 85,441.79643 | +2,854.93080 |
| Full O3 `hot-loop-1000` | 119 → 89 | 777,536.56002 → 817,778.93082 | +40,242.37080 |
| Public CABOL `hot-loop.cabol` | 559 → 529 | 107,734.75860 → 110,589.68940 | +2,854.93080 |

Fresh corpus evidence: [corpus-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/corpus-results.json), [measure.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/measure.json), [matrix.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/matrix.json), [attribute-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/attribute-results.json).

| Language | Accept rows | Base fee → new fee | CPU fee delta | Memory fee delta | Size fee delta | Fee change |
|---|---:|---:|---:|---:|---:|---:|
| cabol | 12 | 433,838.09 → 423,610.42 | +55.37 | +276.96 | -10,560 | -2.36% |
| adabasic | 16 | 546,204.55 → 498,951.86 | +176.50 | +882.81 | -48,312 | -8.65% |
| cardalog | 19 | 535,043.98 → 508,944.60 | +20.76 | +103.86 | -26,224 | -4.88% |
| karda | 19 | 544,113.03 → 499,249.98 | +76.14 | +380.82 | -45,320 | -8.25% |
| pascard | 18 | 492,832.00 → 451,475.56 | +51.91 | +259.65 | -41,668 | -8.39% |

Across all 201 rows: 84 accept, 112 reject, 5 explicitly excluded; status/verdict/rejection kind/error are unchanged from baseline-r6. No accepting row fee rises; no compiled corpus case grows in Flat bytes. All measured fields, output digests, costs and fees match cost-r3. All five compiler hashes match the author evidence. All 66 materialized artifacts in each of baseline, author run and fresh run match their recorded digest.

| Corpus language | Unique script bytes removed | Supplied census duplicate bytes | Removed / census |
|---|---:|---:|---:|
| adabasic | 729 | 792 | 92% |
| cabol | 120 | 390 | 31% |
| cardalog | 298 | 497 | 60% |
| karda | 717 | 922 | 78% |
| pascard | 650 | 816 | 80% |

The reductions above are independently recomputed once per compiled case. Census denominators are the supplied prior measurements; I did not rerun the census instrumentation. Total removal: 2,514 / 3,417 bytes (74%).

| Matrix/tracer check | Result |
|---|---|
| Fresh matrix vs baseline-r6 | 71 cases, 8,963 cells; compare exit 0, `[]`, `no flips` |
| Fresh matrix vs cost-r3 | compare exit 0, `[]`, `no flips` |
| Five locked FC01 languages | equal exit 0; zero differing rows |
| `attribute.py --pluc` on every accepting row | 84/84 exact CPU and memory; outcome matches |

| Re-pin sample (independent fresh compile) | Flat bytes, factor off → on | Head/base attribution |
|---|---:|---|
| `golden-amm_stage2` | 1306 → 1120 | Enabled = HEAD; disabled = base |
| `golden-bls_pairing_smoke` | 804 → 664 | Enabled = HEAD; disabled = base |
| `golden-evaluate_range_test` | 579 → 555 | Enabled = HEAD; disabled = base |
| `golden-many_vars` | 565 → 552 | Enabled = HEAD; disabled = base |
| `golden-proposal_validator_weighted` | 4422 → 2636 | Enabled = HEAD; disabled = base |
| `example-complex-amm_pool` | 4416 → 2601 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `example-complex-hash_preimage` | 837 → 778 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `example-opshin-vesting` | 1044 → 859 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `example-plutarch-multi_validator` | 784 → 723 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `map-many_vars` | 565 → 552 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `map-many_vars.pretty` | 565 → 552 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `map-search_all_test` | 747 → 680 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| `map-search_all_test.pretty` | 747 → 680 | Enabled = HEAD; disabled = base; maps also equal after output-file normalization |
| B05 claim API | MD5 pretty `b66ae44d…` → `bfa829fd…`; compact `e1a2c53a…` → `a6dc0e1b…` | Exact old/new test identities |
| B05 refund API | MD5 pretty `710850d5…` → `225af39d…`; compact `9e8294a1…` → `c430e26d…` | Exact old/new test identities |
| PasCard retained FC05 API | 1,116 → 796 | Fingerprint `37e36e97…` → `be8bda62…`; exact old/new sizes and Flat SHA-256 pins |
| PasCard parity inventory | Artifact text 62,260 → 35,768 | Exact old/new digest, stdout and stderr, including warning counts |
| Cell evidence | 53 implementations | Base/HEAD JSON equal recursively except `artifact_digest` and `artifact_bytes` |

Re-pin details: [repin-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/repin-results.json), [api-enabled.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/api-enabled.json), [api-disabled.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/api-disabled.json), [metadata-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/metadata-results.json). The PasCard Flat digest independently matches `27a61c5f8…` → `2e68880df…`. Pretty text can grow while Flat shrinks (for example the BLS golden); those text lengths are not the fee metric.

| Locked O3 source map | Names, factor off → on | Vanished names | Dead mapped source coordinates |
|---|---:|---|---:|
| cabol | 119 → 119 | None | 0 |
| adabasic | 106 → 104 | `ep_pure_mem_callback_233`, `ep_pure_mem_self_231`, `ep_pure_mem_xs_232` | 0 |
| cardalog | 118 → 118 | None | 0 |
| karda | 101 → 101 | None | 0 |
| pascard | 105 → 105 | None | 0 |

AdaBasic adds `factor`, so three removed names produce a net decrease of two. The coordinates of all vanished names remain mapped under other names. The B05 refund parameter-0 coordinates, in the decoder’s zero-based form, are exactly `(3,1),(6,31),(6,31),(3,1),(6,31)` with factoring and `(3,1),(6,31),(6,31)` without; parameter 1 stays unchanged.

Maps: [map-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/map-results.json), [repository-map-validation-enabled.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/repository-map-validation-enabled.json), [repository-map-validation-disabled.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes/repository-map-validation-disabled.json). The repository V3 decoder validates all 36 fresh maps against their corresponding generated text. Independent VLQ decoding checks generated bounds and the mapped token/node identity; 2,062 selected mappings (factor binders/calls, parameter uses, builtins and literals) land on matching tokens. Other simple named mappings also match after allowing builtin/constant node prefixes; synthetic PROGRAM and operator aliases are excluded from that equality check. No new map defect found in this sample.

The O1 range pin is preserved: all nine tracked files under `test/golden/sourcemaps/evaluate_range_test/` are byte-identical to the base. A fresh `-O 1 --source-map` compile exactly matches the non-pretty working UPLC and map (normalizing only the map `file` member); its Flat size stays 946 bytes. The unchanged `.pretty` companion differs from a fresh O1 pretty compile on both base and HEAD; the O1 fixture assertion explicitly covers the non-pretty files (`test/backend/test_cps_producer_seams.ml:159`). This is not a pass-caused re-pin discrepancy.

What I checked:

- Read the full `src` diff, reused `Cse.normalize_term`/`compare_term`, exact-name substitution and free-name sets, prelude peeling/wrapping, candidate selection/replacement, location handling and the 64-round loop. Matching retains full free-name identity; parameter order comes from the same exact-name set at definition and call sites. Ordinary bound-name alpha equivalence, inner shadowing, different occurrence scopes and TLocated transparency pass the independent probes.
- Checked O3 placement after CSE/forced-builtin sharing and that O0/O1/O2 do not reach the pass. Each new definition is lambda-valued, including closed bodies with the dummy unit argument; lazy-headed candidates are excluded. Nested subsequent definitions parameterize references to earlier factoring names instead of leaving them out of scope. Three-definition loop probes and the 64-definition stress stay closed and preserve values.
- Recompiled the complete measure and guard manifests using the existing installed binaries, explicit protocol parameters and the fixed evaluator. Compared them with both baseline-r6 and cost-r3, checked all output/compiler hashes and fees, and ran the tracer on all 84 fresh accepting rows. The fresh corpus supports the author’s bounded measurements, not the universal profitability claim.
- Recompiled 13 golden/example/map variants with the gate on and off, plus B05 claim/refund and retained-vault public API samples and the parity inventory. Only `file` is normalized for map comparisons. Cell evidence comparison is structural base/HEAD validation, not a new evaluation campaign.
- Verified `git diff 85352d76f HEAD -- test/dune test/family/dune` is empty, with exact byte hashes: `test/dune` SHA-256 `a7ace205f5927dc843e15a3c5286b7df05ebfaf7cd852c3846330ad71e49524c`; `test/family/dune` SHA-256 `ac664a1b3c800eab2a0260727a7c38729829126353b5910058d5c4b453e83d4d`. This confirms restoration, not the author’s causal explanation for the Midnight hang.
- Took semantic verdicts and values from the pinned pluc; the reference evaluator ran only inside the explicitly requested cost tracer. Used no `dune`, `lake`, build, commit, or push. The dev-shell activation prints its Dune version but does not invoke a Dune build. Did not independently rerun the author’s full test suite or compile-examples campaign. No full-suite or environmental-root-cause claim is added by this review. Only this dossier and the authorized probe directory were written.

Commands and retained outcomes (run from the worktree; `R` is the worktree, `P` the probe root above, `T` its takeover evidence root, and `PLUC` the exact full evaluator path above):

```sh
R=/Users/angerman/Projects/zw3rk/cabol-factor
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/factor-probes
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
# All wrappers below use only the existing build; each command exited 0.
direnv exec "$R" sh "$P/run_probes.sh"
direnv exec "$R" env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_probes.sh"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$P/evaluate_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 120 direnv exec "$R" python3 -B "$P/sample_loop.py"

PYTHONDONTWRITEBYTECODE=1 timeout 600 direnv exec "$R" python3 -B scripts/cost/measure.py   --bindir "$R/_build/install/default/bin" --pluc "$PLUC"   --out "$P/measure.json" --work "$P/measure.work"   --parameters "$T/factor/cost-r3/parameters.json"
PYTHONDONTWRITEBYTECODE=1 timeout 600 direnv exec "$R" python3 -B scripts/cost/guard.py matrix   --bindir "$R/_build/install/default/bin" --pluc "$PLUC"   --out "$P/matrix.json" --work "$P/matrix.work"   --parameters "$T/factor/cost-r3/parameters.json"
PYTHONDONTWRITEBYTECODE=1 timeout 600 direnv exec "$R" python3 -B "$P/check_corpus.py"
# check_corpus.py retains exact guard compare/equal argv and outcomes in
# corpus-results.json, plus all 84 attribute.py stdout/JSON records.

PYTHONDONTWRITEBYTECODE=1 timeout 600 direnv exec "$R" python3 -B "$P/check_repins.py"
direnv exec "$R" sh "$P/run_ocaml.sh" "$P/api_probes.ml"
direnv exec "$R" env CABOL_DEBUG_UPLC_DISABLE=factor sh "$P/run_ocaml.sh" "$P/api_probes.ml"
PYTHONDONTWRITEBYTECODE=1 python3 -B "$P/check_maps.py"
PYTHONDONTWRITEBYTECODE=1 timeout 120 direnv exec "$R" python3 -B "$P/check_metadata.py"
git diff 85352d76f HEAD -- test/dune test/family/dune
```

# CPS producer seams repair — source author report, 2026-09-08

The bounded source repair is complete at **`677b2bef329a8f2aa61aca252620e363000d6804`**, with a clean worktree. The two reviewed producer losses are fixed in the focused controls. **46 focused tests, 136 exact baseline/repaired UPLC comparisons, 86 source-aware positives and 90 negative cases pass.** The original 58 occurrence controls and eight additional INSPECT controls retain their exact expected tuples.

This is the repair author's report, not independent source approval or publication acceptance. The parent has started a fresh independent Astra review. No 169-program publication regeneration, map/golden promotion, audit adaptation, interface expansion, frontend edit or push occurred. The `a4bb9a5...` proposal and its pinned occurrence manifest remain unapproved and untouched. The older `20ae95...` proposal remains rejected.

## Inputs and recoverable checkpoints

Worktree: `/Users/angerman/Projects/zw3rk/cabol-constant-origin-repair-20260908`.
Branch: `controller/constant-origin-repair-20260908`.
Base: independently reviewed `613428689eac2831b330cae6f639bd5e694a3e41`.

The full 33,999-byte independent publication review was read before edits and copied verbatim into the new evidence directory. Its SHA256 is `4a8687b8266bc03fff8326da34206ae2e27f956683b8c4a824970f5d7bc0ac05`. M1 and M2 were treated as shared producer-carrying seams. D1 is corrected below. The root provider/resource rules were read; no applicable CONTEXT.md was found. All work used the existing Astra agent, with controller-scheduled bounded builds and sequential tests.

| Commit | Recoverable result |
|---|---|
| `7e8f59143` | Four new failing producer controls and focused Dune registration, before source edits |
| `caede084a` | Two CPS source repairs; new four and existing 39 tests green |
| `677b2bef3` | Three additional scalar-scope, shadowing and explicit-WHEN controls; seven new tests green |

Only four tracked paths differ from base: `src/cps/optimize.ml`, `src/cps/transform_evaluate.ml`, `test/backend/dune`, and the new `test/backend/test_cps_producer_seams.ml`. All 225 source `.mli` files remain byte-identical. No UPLC source changed.

## M1: preserve a scalar fallback producer through CPS substitution

A scalar MOVE's raw literal previously depended on the location around its binding. `optimize_term` optimized the continuation before substitution. An intervening located TOTAL binding could disappear, leaving its location around the later loop call. Substituting COUNTER's raw zero then let that unrelated location become its owner.

The optimizer now carries the nearest binding origin and, before optimizing its continuation, supplies that producer to free scalar references that have no authored use origin. The private walk handles binding scope: a located TLet supplies its location to its RHS; its appended continuation resumes the enclosing use context. That prevents the TOTAL assignment from claiming an earlier COUNTER value. Shadowed references and lambda/continuation binders are respected.

The walk only applies to a raw scalar RHS: integer, wide integer, string, bytes, bool or unit. Already located replacements keep their existing producer. Variable aliases, compound RHS terms and builtins keep their existing substitution behavior. An authored expression or statement use keeps its existing source. In particular, the reviewed test_replace_directive IF operand and the INSPECT needle use do not get moved to an earlier MOVE or WS VALUE declaration.

This is a structural fallback rule at the CPS binding/continuation boundary. It does not choose owners by numeric equality, name order, source text search, fixture identity or hardcoded coordinates. The distinction between a binding's RHS and its appended continuation is explicit in the source and is part of the independent review scope.

In the actual compact/pretty perform_until_test output, the generated loop parameter order binds the first zero to COUNTER and the second to TOTAL. The repaired source-map tuples are:

| Occurrence | Compact / pretty generated position | Source owner, zero-based |
|---|---|---|
| Segment 267, COUNTER initializer | 0:1862 / 48:125 | 26:11, `MOVE 0 TO COUNTER`, name `0` |
| Segment 269, TOTAL initializer | 0:1878 / 48:141 | 27:11, `MOVE 0 TO TOTAL`, name `0` |

The incorrect COUNTER owner was 27:11. The correct TOTAL owner stays unchanged. The source test derives full expected spans from parsed MOVE statements, captures the actual generated parameter/argument order, and checks both layouts. A second source control shifts lines, renames the variables, and reverses the MOVE order. It fails before the repair and passes afterward. Direct CPS controls also cover six scalar value types, explicit uses, already located replacements, shadowing and unchanged erased semantics across O1–O3.

## M2: carry WHEN value/range spans through EVALUATE desugaring

The parser supplies a located ValueCond or RangeCond. Desugaring formerly replaced that available span with `dummy_loc` on its synthetic arithmetic operands, comparisons and conjunction. The change carries `value_or_cond.loc` through those nodes. Explicit Condition clauses pass through unchanged.

Range operands have no individual located AST nodes. Both bounds therefore use the actual whole range span, whose start is the low operand; the repair does not invent separate token spans or a paragraph owner. The generated subject comparison is attributed to the selection object that caused that comparison.

All six retained bounds now map to the matching authored range in both layouts:

| Bounds | Repaired zero-based source start |
|---|---|
| 0 and 49 | 26:20, `WHEN 0 THRU 49` |
| 50 and 79 | 28:20, `WHEN 50 THRU 79` |
| 80 and 100 | 30:20, `WHEN 80 THRU 100` |

The earlier candidate placed all twelve emitted occurrences at MAIN-LOGIC 23:7. The tests bind each generated lessThanInteger operand to the corresponding parsed RangeCond span. The direct desugaring control also covers distinct ValueCond/RangeCond clauses with the same literal, O0–O3, and an explicit WHEN condition whose left/right operand spans must remain precise.

The initial RED fixture test inspected raw printer spans and exposed `dummy_loc` directly; the publication review observed the final backend's source-filtered paragraph fallback. The separate CLI checks inspect the actual emitted `.uplc.map` files and confirm the final physical range owners. These are two observations of the same location loss, not interchangeable map stages.

## Validation and exact executable limits

Before the source build, the actual reviewed CLI was copied into the new evidence directory: 15,403,528 bytes, SHA256 **`eb06a89f60db8780a42a0c1c4b8b863ac32b2fe003a0e80d44152536458ca59f`**. The rebuilt repaired CLI is SHA256 **`a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a`**. The copied repaired binary and the current worktree build match exactly.

Commands ran under the controller's focused slot. Every Dune invocation had `timeout --kill-after=30s 900s` and `-j1`. The substantive build targets were:

```text
dune build -j1 test/backend/test_cps_producer_seams.exe src/cabol.exe
dune build -j1 test/backend/test_cps_producer_seams.exe test/backend/test_constant_provenance.exe test/backend/test_uplc_provenance.exe test/cps/test_located_cps.exe test/cps/test_ast_origins.exe src/cabol.exe
dune build -j1 test/backend/test_cps_producer_seams.exe
```

The first RED test build caught a missing `~msg:` label in the new test's assert_equal call. The diagnostic is preserved in `red-build.log`; only that test harness typo was corrected. The next build passed. All four tests then failed on the unchanged reviewed source: both scalar producer cases, authored range bounds, and ValueCond/RangeCond origins. `red-controls.log` preserves the exact failures and full source spans.

OUnit runners used `timeout --kill-after=30s 120s ... -runner sequential`, from the corresponding `test/backend` or `test/cps` directory. Final results:

- New CPS producer seam tests: 7/7.
- Existing constant provenance: 10/10, unchanged.
- Existing UPLC variable provenance: 10/10, unchanged.
- Existing located CPS: 13/13, unchanged.
- Existing AST origin tests: 6/6, unchanged.

The selected CLI comparison command was:

```text
timeout --kill-after=30s 900s python3 -B /private/tmp/cabol-completion-20260908/cps-producer-seams-repair-evidence/check-cli-invariance.py
```

It ran 17 source programs at O0/O1/O2/O3 in compact and pretty layouts: **136 exact executable pairs**, 272 sequential CLI calls. Each CLI had a 60-second bound. Every invocation exited 0. Each pair's UPLC bytes match exactly; the runner stops at the first mismatch. Exact argv, source hashes, stdout/stderr, elapsed times, UPLC/map hashes and raw outputs are retained. Outputs were written only to owned scratch paths. Those output paths differ between baseline and repaired runs and are recorded as such; no path normalization was used to compare UPLC bytes.

The 17 sources cover the earlier ownership controls, both new findings, and representative additional producer/name classes: always_accept, both array-assignment fixtures, inspect_all_test, search_all_test, search_test, size_error_test, test_replace_directive, minimal_test, perform_until_test, evaluate_range_test, arithmetic_check, array_test, NFT minting, AMM pool, Hydra channel and Opshin vesting. This is a focused source-repair matrix, not the full 169-program publication generation.

The occurrence check command was:

```text
timeout --kill-after=30s 120s python3 -B /private/tmp/cabol-completion-20260908/cps-producer-seams-repair-evidence/check-occurrences.py
```

All **272 maps** pass physical-source and generated-position validation. All **136 generated-coordinate sequences** match baseline exactly. The final source-aware checks comprise:

- Original 58 exact positive tuples preserved.
- Eight independent INSPECT needle/list-producer tuples preserved.
- Four loop initializer controls correct, including the two retained TOTAL controls.
- Twelve authored range-bound controls correct.
- Four added operation-bound RESULT/VAL-X → `1` controls identify actual ScriptInfo tag checks and reject the unrelated matching scalar MOVEs.

Thus **86 positives and 86 wrong-owner negatives pass**, plus **four equal-value MOVE/comparison swap cases** with unchanged provenance multisets: **90 negative cases total**. Each swap checks both wrong occurrence owners. The original reviewed wrong-owner choices are reused where available. Other added negatives explicitly use the unrelated assignment, paragraph, later IF, or a changed source line. These are occurrence-level semantic controls, not 90 complete filesystem mutation audits.

Across the selected 17 sources' O1 compact/pretty maps, exactly **518 decoded occurrence tuples change**: two COUNTER initializer tuples and 516 EVALUATE-range tuples (258 per layout). All changed names remain the same. The other 15 sources' O1 occurrence sequences are unchanged. Range comparisons, their operand/temporary nodes and inherited structural spans now use one of the three actual WHEN range spans. `O1-occurrence-deltas.json` preserves all 518 changes with emitted and physical-source context. The bound controls and source construction support the repair; individual semantic adjudication of every structural span remains an independent review task.

No evaluator run was necessary to establish the measured executable byte identities. This does not claim a full repository gate, installation gate, complete publication generation, fresh whole-program semantics proof, final composition check or artifact acceptance. The conservative distinct-producer folding limitation remains: distinct operand origins do not authorize inventing a merged or arbitrarily selected exact folded-result producer. `src/uplc/optimize.ml` is unchanged, SHA256 `64b24171065f0a2c5a430864a05e19fb4095378d17caad171f6728efb26f33ef`; the existing constant/redex controls remain green.

## D1 narrative correction and preservation

The previous frozen author report incorrectly said THalt introduces a delay. The actual code makes THalt return its generated child. Surrounding TIf lowering introduces the delay, and structural propagation gives that delay the located unit child's source. This is the correct explanation for the supported minimal_test GO-BACK unit/delay occurrences. The old report is preserved unchanged; this successor report carries the correction.

Final verification checked all 585 tracked source paths against the exact final Git commit, all 236 available cached source build copies, the two changed source files and all 225 unchanged interfaces. The cached `parser.conflicts` build counterpart remains the previously documented generated Menhir diagnostic; its tracked source copy still matches Git. No general stale-input exception was introduced.

Both earlier frozen dossiers were rehashed against their manifests: all 20 original rejected-proposal files and all 737 repaired-publication-proposal evidence files are unchanged. The independent review is copied verbatim in the new evidence directory. Source worktree status is clean; no tracked artifacts, existing tests or historical audit were weakened or refreshed.

Evidence directory: `/private/tmp/cabol-completion-20260908/cps-producer-seams-repair-evidence`. It retains the RED/GREEN logs, exact source patch, both CLIs, all focused generated outputs, tuple and negative-control evidence, final source/build verification, the verbatim independent finding report, and a hash manifest. This detailed report is a separate standalone file; the final conversational response does not replace it.

The next authorized step is independent source review of this exact commit and evidence. Regeneration belongs after reviewed integration. The pending source review and later publication/artifact decisions remain separate.

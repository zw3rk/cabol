verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 3. Author: muse. Reviewed **ae96acff5b957983d040b4972bd86451199586d5**, branch `family/pv11-case-pair-list`, on 2026-10-20. Scope: round 5 only, `git diff 49db3e059 HEAD -- src test`, including the requested artifact and campaign checks. Earlier F1/F2 decisions are not reopened. Existing binaries and bytecode libraries were used; nothing was built.

**Findings**

**R3-F1 — required: the restored range working map describes base O3 output, while its UPLC is O1.**

Location: `test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.uplc.map:6` (names) and `:7` (mappings); missing disk-map check at `test/backend/test_cps_producer_seams.ml:134`.

Both working files are byte-identical to `9484c7c8a`, as requested. That base pair is itself mixed. Fresh base and current `cabol compile ... -O 1 --source-map` produce the exact checked-in **13,191-byte UPLC**, with identical **125-name O1 maps** after normalizing only the output `file`. The checked-in **67-name map** instead equals the fresh **base default/O3 map**, after the same normalization. Its executable does not equal base default/O3 output.

This is a concrete attribution error, not just a name-count difference. Decoding the checked-in map gives `f_ifThenElse` at generated line 1, zero-based column 21, which lands inside `ctx_0` (`tx_0 [(lam v3_kind...`). Its `ctx` mapping at column 152 lands inside `v3_ctx_pair_6054`. The fresh O1 map correctly places `ctx` at column 20. The V3 syntax/bounds validator accepts the stale pair because those columns remain within the longer O1 line.

This mismatch predates round 5 and was restored by round 5; it is **not a new optimizer regression**. Nevertheless, the explicit round-5 claim that the working executable/map pair is O1 is false. Base byte identity alone cannot establish that claim. The selected range seams test passes because it checks the executable pin and fresh in-memory attribution, not the checked-in map. The default golden comparisons also pass: all four `.golden` files correctly match fresh default output.

Exact required change list:

1. Regenerate **only the working `evaluate_range_test.uplc.map` at O1**, paired with the existing O1 executable. Keep the working `.uplc` byte-identical. Document that this corrects a stale base map; the executable's base-identity requirement remains satisfied, but map identity must yield to correct attribution.
2. Extend the existing range fixture regression to compare the **on-disk working map** with a freshly emitted O1 map, normalizing only the output `file` as necessary. Include a check of actual generated-token attribution or equivalent exact map equality; V3 syntax/bounds validation and name-count floors alone miss this defect.
3. Retain the four default `.golden` files. Re-run the focused range seams and range default-golden comparisons after the map correction. No compiler change or further campaign replay is required for this artifact/test correction.

Evidence: `maps/range_results.json`, `range_base_results.json`, `range_alignment.json`, `validate_range.ml`, and fresh base/current O1/default artifacts under the probe root below.

**What I checked**

Probe root (`P`):

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/pv11b-probes/r3
```

**CSE ordering and scope.** I found no defect in the round-5 CSE fix. `uses_name` compares complete names and traverses all term constructors, including every case branch, both Apply children, Lambda, Delay, Force, and location wrappers. The inserted names come from the existing global fresh-name supply, so original binders cannot shadow them. `order_nested` emits dependencies before users; `fold_right` consequently places every definition inside all shared bindings it references. Expansion only replaces proper semantic subterms: location wrappers are skipped in children mode, and every dependency's original weight is strictly smaller. Thus actual dependency graphs are acyclic. Each loop iteration removes a binding, and the defensive fallback also terminates.

Candidate selection, free-variable admission, and spine/strictness filtering are unchanged. The fix adds no candidate and moves none across an additional lambda, delay, or branch boundary. It only repairs the order of already-hoisted definitions. With no dependency edges, the first-ready selection preserves incoming map order exactly; expanding the definitions before folding is pure and does not change them.

Independent installed-pass probes cover eight nested dependency depths, a diamond, positive nested closures, Bool/Pair/List cases, Force/Delay, fully located terms, local captures, exact-name shadowing, and distinct same-text names. Untaken branches, unforced delays, and uncalled lambdas containing division-by-zero, empty-list reads, explicit errors, or bad case bounds remain accepting; selected failing branches retain their failures. **36/36** preserve results in both the installed reference evaluator and fixed pluc (**32 successful values, four exact failures**); all outputs preserve free variables. **14 accepting probes** fail under the old CSE with an unbound shared name and succeed correctly after the fix. The installed pass agrees exactly with the interpreted current source on all 36. Nine direct dependency-position tests cover every relevant constructor path.

For FC01 and FC05 in every language, I freshly compiled with only `pv11pair,pv11list` disabled to remove their intentional effects: **10/10 full outputs are byte-identical to the supplied base `final-r2/measure.work` outputs**. A second compile disables CSE and forced-builtin sharing too, supplying terms for direct old/current CSE replay. All ten have no dependency edges and give byte-identical old/current CSE output; five actually introduce shared bindings. This confirms the stability claim on a corpus sample from all five languages, alongside the ordering argument. Evidence: `cse/probe.ml`, `results.json`, `external-results.json`, `compare_corpus.py`, `corpus-compiles.json`, `corpus.ml`, `corpus-cse.json`.

**Attribution changes.** The new exclusion leaves existing head/tail reads intact; the all-protected guard can only refuse a formerly applicable rewrite. It does not broaden type or force-count admission. Retained reads still address the same proven-nonempty immutable list. Substitution retains exact-name shadow stopping. `first_read_arg_loc` follows the same traversal and target identity; scrutinee carry adds only transparent location metadata to that same variable and preserves an existing scrutinee location. I found no new value-level soundness issue. Existing attribution regressions pass, as does the complete **41-test** Pair/List regression executable.

**Locked O3 maps.** Fresh base/current maps were independently VLQ-decoded, including `(source position, name)` pairs. The available base-worktree compiler has source files byte-identical to `9484c7c8a`; its locked outputs match saved baseline outputs (CABOL modulo whitespace formatting, the other four byte-for-byte). The current outputs similarly match the R5 campaign. Vanished global names are exactly the author's table:

| Language | Base → current names | Vanished names | Base source start positions retained |
|---|---:|---|---:|
| CABOL | 120 → 119 | f_fstPair, f_nullList, f_sndPair, f_tailList, fstPair | 10/10 |
| AdaBasic | 108 → 106 | f_fstPair, f_headList, f_sndPair, f_tailList, fstPair, sndPair | 3/3 |
| Karda | 103 → 101 | same six as AdaBasic | 5/5 |
| Pascard | 107 → 105 | same six as AdaBasic | 1/1 |
| CardaLog | 119 → 118 | f_fstPair, f_sndPair, f_tailList, fstPair, sndPair | 11/11 |

No encoded source position loses all map entries. V3 stores start positions, so this does not distinguish complete source spans sharing the same start. It also does not establish universal preservation of later read-argument locations outside these fixtures. The existing coverage executable passes **5/5**. Evidence: `maps/compile_results.json`, `map_comparison.json`, and freshly emitted maps.

**Range and compile regressions.** The three original free-variable failures, `test_call_cps` cases **136/137/138**, pass. The selected range seams test passes. Fresh default single-line/pretty UPLC and maps equal all four range goldens; working base byte comparisons pass. Fresh O1 working-map equality fails as described in R3-F1. Evidence: `cse/call-cps.log`, `maps/range_results.json`, `maps/RESULTS.md`.

**Final values and fees.** Fresh full measurement produces **201 rows**, matching the author's R5 outcomes, CPU/memory, sizes, UPLC hashes, and fees. Against the supplied `pv11/final-r2` baseline, status, verdict, rejection kind, error, return code, and diagnostic are unchanged: **84 accepts, 112 check rejections, five excluded rows**. All **84 cost-bearing fees strictly fall**; no measured row increases CPU, memory, or witness size. The author's **71-program / 8,963-row** matrix equals the baseline, including context hashes and rejection kinds. A fresh **10-program / 1,780-row** FC01/FC05 matrix across all five languages equals both. Fresh tracer replay is exact on **84/84** accepts: unit result and zero CPU/memory residuals. Rewarding expectations hold **5/5**.

Fresh fault-mode matrices match the author's **590 rows**; all **27 user rows per language** agree. The report's full fault-mode cross-language equality wording is too broad: ledger-shaped rejection kinds differ in some cells. This is not a new semantic requirement or an R5 compiler defect. No baseline fault-mode matrix was supplied, so same-language baseline fault-mode preservation was not independently established. Rejection paths expose no total fee; the fee comparison covers all 84 measured accepting rows. Evidence and exact campaign commands: `campaign/RESULTS.md`, `comparison.json`, `fee-per-row.json`, `trace-comparison.json`, `supplement.json`.

Main replay commands (from the worktree; `E=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`):

```sh
python3 -B "$P/run_ocaml.py" "$P/cse/probe.ml"
python3 -B "$P/cse/external.py"
python3 -B "$P/cse/compare_corpus.py"
python3 -B "$P/run_ocaml.py" "$P/cse/corpus.ml"
timeout 180 _build/default/test/backend/reg_PV11b_rewrites.exe -runner sequential -no-cache-filename -output-file "$P/cse/reg_PV11b.log"
timeout 120 _build/default/test/test_call_cps.exe -runner sequential -no-cache-filename -output-file "$P/cse/call-cps.log" -only-test 'CALL Statement CPS Tests:136:test_vc_compile_count_output_assets' -only-test 'CALL Statement CPS Tests:137:test_vc_compile_count_input_assets' -only-test 'CALL Statement CPS Tests:138:test_vc_compile_count_mint_assets'
python3 -B "$P/maps/compile_maps.py"
python3 -B "$P/maps/decode_compare.py"
python3 -B "$P/maps/range_check.py"
python3 -B "$P/maps/range_base_check.py"
python3 -B "$P/run_ocaml.py" "$P/maps/validate_range.ml"
python3 -B "$P/campaign/review_campaign.py"
```

The probe runners succeed; the range runner records the failed map-equality predicate rather than asserting it away. Compiler subprocesses and interpreter runs are bounded. Additional map/seams test invocations and full fresh campaign commands are recorded in `maps/RESULTS.md` and `campaign/RESULTS.md`. Pluc is version 0.2.0, SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`. HEAD and compiler/tracer hashes stayed unchanged (`provenance.json`, `post-probe.json`).

No dune, lake, make/build command, commit, push, publication, or deployment was run. Only this dossier and probe files under P were written. The controller's 492-suite gate was not rerun. This is a bounded R5 review, not a fresh whole-compiler qualification.

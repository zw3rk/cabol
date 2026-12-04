Reviewer: codex gpt-6.1-sol, lane 69 review r7 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The r6 completing-branch and post-test-wrapper blockers are fixed, including the exact wrapper control returning 10. No new refusal of a genuinely exact, BASE-accepted control was established. However, the replacement still misses required CBL-84 refusals, loses binding and operand provenance, and does not always select the first error in lowering order. Five blocking findings follow.

Reviewed HEAD `2a7bdc71a19bd6efb95ebd3fe035a68ddce31282`, all nine files in `git diff fa5aaebae 2a7bdc71a`, against the supplied clean BASE executable at `af229f683`. Read r6's review, the r7 order, the author's report, drivers/judges and evidence. All evidence paths below are relative to `T/namecase/review-r7/`; old sources retain their original paths. Scratch artifacts and this review are confined to that directory. No product code or tests were changed.

# BLOCKING findings

## R7-B1. Grouping all free reads by spelling suppresses valid mismatches against different binders

`src/cps/transform_expr.ml:2182–2192` groups free uses by spelling. At **2271–2273**, it requires every resolved occurrence of that spelling to name the same binder spelling. Otherwise **2371** drops the entire read candidate. Distinct references can legitimately require different corrections; they do not need one global replacement spelling.

Minimal program, `minimal/two-spellings-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           COMPUTE L = L + qQ
           END-PERFORM.
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           COMPUTE L = L + qQ
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

Both `qQ` references are case-only mismatches: **13:28** denotes the `QQ` binding at **12:28**, and **16:28** denotes the `qq` binding at **15:28**. The latter counter is a permitted new introduction. The exact twin changes the first read to `QQ` and the second to `qq`.

- **BASE bad:** exit 1, unlocated `[BE-CPS-WF] Free variable in CPS (compiler bug): qQ`.
- **HEAD bad:** the same unlocated BE-CPS-WF, instead of CBL-84.
- **Exact twin:** BASE and HEAD compile byte-identically. Both evaluate to **12**.

These results hold at default/O0/O1/O3 and both default/budget 0: eight bad observations per compiler, eight identical exact pairs, and sixteen successful exact executions. Evidence: `two-spellings.tsv`, `minimal-eval.tsv`, named sources and `out/minimal__two-spellings-*`.

This is a false negative in the read check even though the CPS walk sees each reference's proper scope. The unanimity condition discards that information.

## R7-B2. SEARCH VARYING has lost an explicitly retained refusal, including the original minimal probe

The owner explicitly retained round 4's SEARCH refusal. The new lowering-site backstop at **src/cps/transform_expr.ml:13484–13503** consults `ctx.local_overrides` only. It misses the live outer counter below, and the post-splice walk cannot recover a VARYING operand removed by SEARCH unrolling. The SEARCH installation recording at `src/cps/transform.ml:4963–4980` does not establish that the source reference was checked.

Minimal program, `minimal/search-inline-bad.cbl`, copied unchanged from `review-r5/search/minimal-search.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. AFTER-PARA.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           SEARCH T VARYING qq
               AT END CONTINUE
               WHEN T(qq) = 7 CONTINUE
           END-SEARCH
           END-PERFORM
           GOBACK RETURNING L.
       END CONTRACT AFTER-PARA.
```

The SEARCH VARYING reference **13:29** must refuse as CBL-84 naming **QQ at 12:28**. This is SEARCH, so the PERFORM-counter introduction exception does not apply.

- **BASE bad:** compiles.
- **HEAD bad:** also compiles, with byte-identical UPLC; default SHA-256 is `8d4935faa29ae0902a4f61360e746a0ddd605f636056dc1c275be52b91de2412`.
- **Exact twin:** changing both lower-case SEARCH spellings to `QQ` compiles on BASE and HEAD with identical bytes.
- **Prior r6 result:** located CBL-84 at 13:29 naming QQ at 12:28, as recorded in REVIEW-R6 and its SEARCH table. Thus this is a regression of an expressly retained result.

All observations repeat at default/O0/O1/O3 and both budgets (`search-inline.tsv`). The full historical rerun independently reproduces the silent compile in all eight `review-r5_search__minimal-search` cells (`r7.tsv`).

The gap also occurs through paragraph splicing/capture: `minimal/search-pasted-{bad,exact}.cbl` puts SEARCH in P, called inside the QQ loop; `new/search-shared-{bad,exact}.cbl` calls P twice to exercise sharing at b0; `new/search-exit-{bad,exact}.cbl` performs a paragraph that exposes QQ before the SEARCH. All bad variants silently compile on HEAD at every tested level/budget; their exact controls compile BASE-identically (`minimal.tsv`, `search-new.tsv`).

The author's report acknowledges shared-route SEARCH parity because the standalone-lowered site lacks the binder. That does not meet the retained SEARCH refusal or cover the real spliced/captured environment. The original inline regression above requires no paragraph-scope interpretation.

The author's judge removed `minimal-search` from its intended-refusal pins and treats the now-successful source as PASS-SAME. Its zero-failure result therefore does **not** validate this requirement. No successful SEARCH execution is claimed here: the new pasted SEARCH exact controls exhausted pluc's arena on both sides (`minimal-eval.tsv`). Compile acceptance of the exact twin is established independently.

## R7-B3. Binding locations come from the first global installation of a spelling, even an unperformed paragraph

The scope walk carries a binding location, but **src/cps/transform_expr.ml:2038–2041** implements `install_of` as the first installation anywhere with the same spelling. The read diagnostic then uses that result at **2316–2335**, and the write path makes the same choice at **2454–2457**. The spelling does not identify a particular source binding.

Minimal program, `minimal/paragraph-binding-site-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM R.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM.
       R.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           COMPUTE L = L + qq
           END-PERFORM.
       END CONTRACT PROBE.
```

Only R executes. Its reference **20:28** must name **QQ at 19:28**, in R. P's QQ at 15:28 is unrelated and never in scope at this reference.

- **BASE bad:** exit 1, unlocated BE-CPS-WF for `qq`.
- **HEAD bad:** located CBL-84 at 20:28, but incorrectly says `QQ (declared at 15:28)` — P's binding.
- **Exact twin:** replacing this read with `QQ` compiles byte-identically on BASE and HEAD.

The incorrect declaration site is stable across all four levels and both budgets (`paragraph-binding.tsv`). It is cross-paragraph provenance conflation within a compilation, rather than a leak from a previous compilation.

A second probe with separate IF arms shows the same problem without paragraph lowering: `minimal/binding-site-bad.cbl` uses `qq` at **18:28** under QQ at **17:28**, but HEAD names QQ at **13:28**, from the other arm. Its exact twin preserves BASE bytes and evaluates to 3; all levels/budgets reproduce it (`minimal.tsv`, `minimal-eval.tsv`). `new/repeat-site-bad.cbl` also reproduces it with sequential loops.

## R7-B4. Shared-call diagnostics point at PERFORM rather than the offending source operand

**src/cps/transform_perform.ml:6135–6136** records constructed call arguments using the PERFORM statement span. The witness selection in **src/cps/transform_expr.ml:2290–2327** lets that constructed witness replace the original reference's operand span. Ruling 5 orders errors by lowering; it does not waive the order's explicit requirement to locate the offending source operand.

Minimal program, `minimal/shared-read-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           PERFORM P
           PERFORM P
           END-PERFORM.
           GOBACK RETURNING L.
       P.
           COMPUTE L = L + qq.
       END CONTRACT PROBE.
```

The offending `qq` exists only at **18:28**. The binding is QQ at **12:28**.

- **BASE bad:** unlocated BE-CPS-WF for `qq`, both budgets.
- **HEAD default:** correctly reports CBL-84 at **18:28**, naming QQ at 12:28.
- **HEAD b0:** reports CBL-84 at **14:12**, the second `PERFORM P` keyword. That location contains no `qq` reference.
- **Exact twin:** replacing the read with `QQ` compiles BASE-identically and evaluates to **12** on both routes.

All four levels reproduce the split (`minimal.tsv`); sixteen exact executions return 12 (`minimal-eval.tsv`). New shared condition-only and CALL USING probes show the same b0 displacement (`extra-new.tsv`, `state-full.tsv`).

The changed shared-b0 needles in the tracked tests now assert this incorrect location (`test/reg_CBL84_case_sensitive_names.ml:1082–1128,1137–1185`). The r5-conflict per-budget positions similarly move from the operand to a PERFORM site (`:1492–1538`). These are weakened reference-location assertions, not authorized changes to the public diagnostic contract.

There is also a non-sharing operand-location loss: `new/inspect-replace-inline-bad.cbl` and the valid `new/inspect-tally-good-bad.cbl` report the INSPECT statement start, **18:12**, rather than the `qq` target/counter token. Their exact twins compile on BASE (`inline.tsv`, `extra-new.tsv`, current-source `new.tsv`). The shared-read program above is sufficient to establish this blocker without relying on INSPECT's operand-span fallback.

## R7-B5. The ordering key can come from an earlier exact use, selecting the wrong first error

At **src/cps/transform_expr.ml:2354–2357**, `aseq` is the first recorded R_unknown emission of a spelling anywhere, rather than the first emission that is a case mismatch. A source read can be R_unknown during lowering and bind exactly after splicing/loop construction. That valid use must not set the priority of a different, later-lowered error.

Minimal program, `minimal/order-exact-use-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           COMPUTE L = L + qQ
           END-PERFORM.
           PERFORM VARYING RR FROM 1 BY 1 UNTIL RR > 3
           COMPUTE L = L + rR
           END-PERFORM.
           PERFORM VARYING qQ FROM 1 BY 1 UNTIL qQ > 3
           COMPUTE L = L + qQ
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

The last qQ counter is a legal introduction and its read is exact. The first two loops have case-only reads. The lowering processes the loop tails/bodies in an order different from source order.

The scratch `order.exe` calls the public parser and transform API, catches the diagnostic, and reads the actual exported recording tables; it does not reconstruct a lowering or modify compiler code. Its records show:

| Sequence | Recorded use | Meaning |
| --- | --- | --- |
| 3 | qQ, line 18 | Exact final-loop guard |
| 4 | qQ, line 19 | Exact final-loop body read |
| 6 | rR, line 16 | First lowered mismatch: RR is live |
| 8 | qQ, line 13 | Later-lowered mismatch: QQ is live |

The first error under ruling 5 is therefore **rR at 16:28**, naming **RR at 15:28**. HEAD instead reports **qQ at 13:28**, naming QQ at 12:28, because the exact qQ emission at sequence 3 supplies its ordering key.

- **BASE bad:** unlocated BE-CPS-WF for `qQ`.
- **HEAD bad:** the stable but incorrectly selected CBL-84 above, at every level/budget.
- **Exact twin:** the first read becomes QQ, the second RR, the final qQ stays qQ; BASE and HEAD compile byte-identically.

Evidence: `order.tsv`, `order-records.tsv`, `order.ml`, `order.exe` and the named sources. Three repeated API runs per budget give identical records and diagnostics. This demonstrates that deterministic output alone does not establish the specified error order.

# Nonblocking notes

1. **The old syntactic scope machinery is removed, but the replacement still has heuristic scope/provenance steps.** The call-site sets, `para_exits`, escaping-binder fixpoint, `cbl84_binder_locs`, and pre-pass unknown-binder refusal are gone. The new walk handles CPS TLets, continuation parameters, lambda parameters, branches, applications and locations. However, `fallback_install` at `transform_expr.ml:2054–2076` uses source-statement containment, and `emission_anchored` at 2243–2253 substitutes the first such installation across a spelling's emissions. This is not exclusively resolution at each use's actual environment. The global installation lookup and grouped reads produce the concrete blockers above; the controller's architectural concern is not fully resolved merely by moving the walk after splicing.
2. **No BASE-accepted exact-program regression was found in this round.** The R_unknown-only filter at `transform_expr.ml:2208–2218` is necessary because WS/other declarations are bound outside the procedure fragment this walk sees. New WS `k` under MAP binder K and WS `qq` under MATCHING binder QQ controls preserve BASE bytes at both budgets (`homonyms.tsv`, four pairs). The current new-probe matrix has 118 BASE-successful exact pairs and all 118 are HEAD-identical. This is positive evidence, not a proof that the span fallback or global filter can never falsely refuse another program.
3. **Legacy failure boundaries should remain explicit.** The old MAP-after paragraph-return exact controls still fail BE-CPS-WF on BASE. The r7 removal of their false escaping-binder prediction is consistent with the controller's N1 ruling. A malformed probe, an exact twin that also fails on BASE, or a cycle timeout does not establish a live case-only mismatch. Full failures remain in the evidence tables.
4. **The supplied judge is weaker than the requested oracle.** `located_cbl84` checks diagnostic shape, not that the binding/operand positions are right. PASS-BOTHFAIL does not require equal diagnostic text. Intended-refusal pins accept any located CBL code. Those limitations explain why the author's 0-FAIL table cannot establish reference accuracy, first-error order, or the retained minimal SEARCH refusal. I reused the judge to compare the supplied matrix, but assessed the contract independently.

# What I verified

## 1. Historical probes and r6 blockers

Reused the requested clean BASE executable without modifying its worktree. Ran a scratch copy of the author's single driver against fresh HEAD. Every compiler invocation was bounded to 12 seconds; unlike the author's driver, I kept cycle probes at that same bound. The full matrix is `r7.tsv`, with stderr and UPLC in `out/`.

| Sources | Source count | BASE + HEAD compiles |
| --- | ---: | ---: |
| review-r3/extra | 26 | 104 |
| review-r4 root and probes | 50 | 200 |
| review-r5 final-probes, validated, search, probes | 56 | 896 |
| review-r6/probes | 71 | 1,136 |
| Author's r6 sources | 16 | 256 |
| Controller ctl-r4/inline-shadow, separately | 1 | 4 |
| **Total** | **220** | **2,596** |

Every source ran at default and b0; every r5/r6 source also ran at O0/O1/O3. The controller source is in `controller.tsv`; its two BASE/HEAD pairs are byte-identical. All **435 both-successful pairs** in the main matrix preserve UPLC bytes, with zero byte differences. Sources named `*-exact` that deliberately contain conflicting spellings at different call sites are not reclassified as genuinely exact programs merely because of their filenames.

The r6 IF/EVALUATE completing-branch reads/writes, MATCHING completing-arm reads/writes and post-test-wrapper probes now give CBL-84 on the positive mismatch controls. Their accepted exact controls preserve BASE bytes. The corrected Data MATCHING controls execute using the authentic V3 argument, not integer arithmetic on Data. Key independent value checks, across all four levels, both budgets and both compilers:

| Exact control | Executions | Value |
| --- | ---: | --- |
| if-exit-read-exact | 16 | 7 |
| evaluate-exit-read-exact | 16 | 7 |
| wrapper-exit-read-exact | 16 | 7 |
| wrapper-shadow-exact | 16 | **10** |
| match-halt-data-exact / match-both-data-exact | 32 | 1 |

Evidence: `r7-eval.tsv`, `r7-matching-eval.tsv`. The copied judge reports **308 successful BASE/HEAD value comparisons**, zero value differences, with other evaluations explicitly skipped for failure/missing counterpart; it does not count those skips as successful execution evidence. New minimal exact controls separately execute to 12 (two-spellings and shared-read) and 3 (binding-site).

The main matrix matches the author's final table in every non-cycle result, hash and diagnostic. There are **29 observations** where my 12-second bound times out before the author's 120-second run records Stack overflow (`author-comparison.txt`). There are **32 timed-out invocations** total. These recursion cases remain inconclusive, consistent with the prior reviews; a timeout is not compiler-correctness evidence.

The copied judge reports 397 PASS-BOTHFAIL, 343 PASS-CBL84, 107 PASS-INTENDED, 435 PASS-SAME and 14 PASS-TIMEOUT. Its zero failures are subject to the limitations above. In particular, R7-B2 is already present in this historical matrix, and R7-B4 affects its shared-b0 positions. Thus the answer to the question whether **all** required refusals/positions pass is **no**.

## 2. New design probes in both directions

Added fresh sources under `new/` and `minimal/`, never to the worktree. The final current-source `new.tsv` covers 154 sources / 616 compiles, BASE versus HEAD at both budgets. The focused `minimal.tsv`, `two-spellings.tsv`, `search-inline.tsv`, `search-new.tsv`, `paragraph-binding.tsv` and `order.tsv` extend the consequential shapes across O0/O1/O3 as well.

The valid probes cover:

- Conditions whose only flow-local use is in IF, inline, in performed paragraphs, after paragraph return, and shared at b0.
- CALL USING reads and RETURNING writes, including shared paragraphs at b0.
- STRING source, delimiter, pointer and destination; UNSTRING source, delimiter, pointer, tallying and destination.
- INSPECT REPLACING target and valid INSPECT tallying counter; unsupported INSPECT search-operand and malformed setup drafts remain explicitly failing controls, not claimed coverage.
- Subscript counter reads, qualified field/record names, case-only table names, and 88-level condition-name reads.
- Distinct sites installing the same spelling, distinct case variants requiring different corrections, exact WS homonyms, and SEARCH spellings removed before the CPS check.

Valid exact controls accepted by BASE retain HEAD bytes in all **118 pairs** in the current `new.tsv`. Another 38 exact cells fail already on BASE, including unsupported/invalid drafts and legacy scope failures; their failure diagnostics are recorded. I did not count those as successful resolution evidence. The simple valid condition/CALL/string/subscript/88 refusals work; the missed refusals and inaccurate locations are documented above.

The walk observes enough real CPS scope to fix r6's paragraph splice, exit-retention and MATCHING completion cases. It does not, in its current form, check every reference independently or retain every binding's identity. SEARCH demonstrates the blind spot for references compiled away before that walk. No new exact-program false refusal was established; the positive homonym and byte-identity controls are the evidence for that direction.

## 3. Per-process state, paragraph provenance and diagnostic order

Read `transform_utils.ml:245–260`, `transform.ml:8814`, and the public transform/backend lock/reset paths. The tables are cleared by `reset_var_counter` on each transform and again at procedure lowering. The public transform and backend entry points share the compiler-state lock. A failed lowering leaves records until the next reset, but the tested next call clears them.

Built scratch native API harnesses against the installed HEAD libraries (`state.ml`, `state-full.ml`). The full harness uses the production parser → transform → Field_analysis → Backend.Compile.compile_from_cps path. At each budget I compared standalone second-program results with sequences preceded by a successful compilation, a CBL-84 failure, and a repeated failure. I also compared an accepted control after failure with its standalone emitted UPLC digest. **All second-program diagnostics and accepted-control digests match** (`state-full.tsv`; the transform-only cross-check is `state.tsv`). No inter-compilation leak was found.

The compilation-wide installation list nevertheless conflates unrelated paragraph binding sites (R7-B3). That is a within-program provenance defect, despite correct resets.

Fresh-process deterministic comparisons pass for **16 source/budget cells** (`determinism.tsv`), plus the copied judge's six comparisons. Three repeated recording-table reads per budget agree as well. **Determinism passes; the stronger first-error-in-lowering-order requirement fails R7-B5.**

## 4. Sweep reconciliation and 814-set spot check

The two sweeps use different extensions, not different repository revisions:

- r6: all tracked `.cbl`, `.cabol`, `.cabal` sources: **814 = 674 SAME-OK + 140 SAME-FAIL**.
- r7 `sweep.py`: `git ls-files '*.cabol'` only: **799 = 670 IDENTICAL + 129 BOTHFAIL**. The report/order's description as `*.cbl` is inaccurate; the actual 799 files are `.cabol`.
- The difference is exactly **15 `.cabal` files**, accounting for **4 prior successes and 11 prior failures**. No new files appear. `git diff af229f683 2a7bdc71a -- '*.cabol' '*.cabal' '*.cbl'` is empty.

The omitted files are two Haskell package descriptions (`comparison/examples/plutarch/plutarch-compile.cabal` and the official-ledger extractor's `ox-d04-extract.cabal`) and thirteen CABOL fixtures in `test/fixtures/cbl57_span/`: corresponding_no_match, false_corresponding, false_shadow, inspect_replace_ws_shadow, inspect_ws_shadow, location, map_local, map_local_data, map_local_write, missing_alias, missing_match, search_local and search_local_write. The complete paths are in `sweep-set-diff.txt`.

Independently recompiled **38 sources from the 814-file set**, including all fifteen omissions, a deterministic cross-tree sample, and these COPY controls:

- `test/contracts/blockchain_types_test.cabol`
- `test/contracts/test_copy_suppressing.cabol`
- `test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol`

Every invocation used `-I <worktree>/copybooks`, with a 90-second bound. Result: **22 SAME-OK / 16 SAME-FAIL / 0 DIFF**. Successful UPLC hashes match; failed exit codes and complete stderr match (`spot.tsv`, full `out/spot__*.err`). This independently corroborates the supplied sweep and closes the extension-set discrepancy. I did not rerun all 814 sources; the synthetic blockers are outside that tracked corpus.

## 5. Removed code, retained static checks and changed pins

Inspected the complete round-7 diff. The named syntactic flow-local model is gone, including its context field/API. Declaration-resolution branches for WS/LINKAGE, qualifiers, indexes, paragraphs, conditions, SCRIPT-PARAMETERS, SELECT and USING retain their prior checks; the R_unknown flow-binder arms are what moved. Declared VARYING remains checked; undeclared PERFORM introductions remain exempt. Static behavior is corroborated by the historical declaration probes and the CBL-61/67/77/SEARCH focused suites.

Pin assessment:

| Change | Assessment |
| --- | --- |
| r5-conflict selected error ordered by lowering | Authorized by ruling 5 in principle; implementation still fails R7-B5. |
| r5-conflict b0 positions and CALLED-READ/THRU/NESTED/MAP/MATCH shared-b0 needles moved to PERFORM | **Weakened operand-location assertions**, R7-B4. Ordering does not authorize replacing the source reference location. |
| MAP-AFTER / MAP-AFTER-V changed to legacy outcomes | Consistent with N1 and the real-scope ruling: the new tests distinguish pasted silent compilation from shared BE-CPS-WF, rather than claiming those MAP bindings escape. |
| LegacyFail matches the BE-CPS-WF core inside the in-process wrapper | Appropriate representation adjustment; it still requires the code and offending variable. |
| THRU-EXIT-WRITE legacy compile/value 0 | Consistent with the revised real-scope ruling for a write landing outside QQ scope; independently BASE-identical in the rerun. It must not be described as a live mismatch refusal. |
| New r6 completion/wrapper cells | Useful and passing, including wrapper-shadow value 10; they do not cover the new blockers. |
| Scratch judge treats original minimal-search as PASS-SAME | **Unjustified relaxation of a retained SEARCH refusal**, R7-B2. |

The 230 passing CBL-84 cells do not establish the stronger contract once some location expectations have been changed to accept generated call sites.

## 6. Build, focused checks and limits

Successful build commands:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install

timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install \
  test/reg_CBL84_case_sensitive_names.exe \
  test/reg_CBL37_binder_scope.exe \
  test/reg_CBL37_string_digits_parity.exe \
  test/reg_CBL58_perform_occurs_capture.exe \
  test/reg_CBL61_ws_linkage_clash.exe \
  test/reg_CBL67_binder_select_data.exe \
  test/reg_CBL67_bool_utxo_compare.exe \
  test/reg_CBL67_mixed_comparison.exe \
  test/reg_CBL77_ambiguous_names.exe \
  test/reg_search_indexed.exe test/cps/test_located_cps.exe

git diff --check fa5aaebae 2a7bdc71a
```

Ran the executables directly, sequentially, each bounded to 300 seconds, with the real HEAD CLI and the specified pluc directory first on PATH. TMPDIR, OUnit output and cache files point into this review directory. `suites.py`, `suites.tsv` and individual logs record the commands/results.

| Suite | Passed |
| --- | ---: |
| CBL-84 names | 230 |
| CBL-37 binder scope | 20 |
| CBL-37 string/digits parity | 3 |
| CBL-58 | 47 |
| CBL-61 | 61 |
| CBL-67 binder/select/data | 85 |
| CBL-67 Bool/UTXO | 25 |
| CBL-67 mixed comparison | 14 |
| CBL-77 | 134 |
| SEARCH indexed | 34 |
| Located CPS | 45 |
| **Total** | **878** |

The supplied author report also records golden UPLC, example source-map and register-number gates. Those broader gates were read as supplied evidence, not independently rerun. No full `dune test` was run.

All explicit UPLC execution used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. The new SEARCH executions that exhausted memory and old malformed/unsupported/cycle cases remain failed or inconclusive evidence; they are not successful semantic checks. No extra blocker beyond those above was established in the retained static checks or the reset mechanism.

No fix, commit, push, stash operation, golden regeneration or publication was performed. No environment variables were printed. The worktree remains clean.

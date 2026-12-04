Reviewer: codex gpt-6.1-sol, lane 69 review r11 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-13

# Verdict: REVISE

New nested-PERFORM witnesses report an overwritten result binding and a SEARCH binding outside its actual caller scope at b0. The shared result set resurrects a callee's installation after its caller overwrites that value, then chooses it by sequence number. The requested independent oracle is also unfinished: the frozen judge now rejects position mutations, but regenerating its corpus oracle can adopt a mutated HEAD reference position.

Reviewed `family/name-case-20261111`, HEAD `a0de48542565eec7fa04baf71d8a44ceb52befbc`, the eight files in `git diff 77cfdf1e6 a0de48542`, against the supplied read-only BASE `af229f683` executable. No main merge was reviewed. Read the r10 review/probes, r11 order, author report, driver, oracle scripts/tables, judge and compilation/evaluation evidence. All new artifacts are under this review directory. Product source and tracked tests were not edited.

Here `T` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`. Evidence paths below are relative to `T/namecase/review-r11/` unless stated otherwise.

# BLOCKING findings

## R11-B1 — Nested shared results name an overwritten installation

**Classification (b): wrong binding, in ordinary straight-line code.**

Minimal read witness: `extra/nested-after-2-read-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           COMPUTE QQ = 0.
           PERFORM P.
           PERFORM P.
           COMPUTE L = qq.
           GOBACK RETURNING L.
       P.
           PERFORM R.
           COMPUTE QQ = 1.
       R.
           COMPUTE QQ = 2.
       END CONTRACT PROBE.
```

P's final write is **18:20**. R's **20:20** write has already been overwritten when P returns.

| Cell (uniform at default/O0/O1/O3) | BASE | HEAD |
| --- | --- | --- |
| Default budget, bad read | Unlocated BE-CPS-WF `qq` | Correct reference **14:24**, correct binding **18:20** |
| b0, bad read | Unlocated BE-CPS-WF `qq` | Reference **14:24**, **wrong binding 20:20** |
| Default budget, `MOVE 9 TO qq` instead | Compiles | Correct refusal **14:22 → 18:20** |
| b0, `MOVE 9 TO qq` instead | Compiles | Refusal **14:22 → wrong 20:20** |

Changing only the read to QQ compiles on BASE and HEAD, with identical UPLC in each paired cell. All **16 executions return integer 1**, across both budgets and four levels. Thus the actual returned value authenticates P's final installation. This is not an unsupported exact twin or speculation about source order. The exact write controls also compile on both sides and return 0.

The fresh parser → production transform harness records distinct source IDs and:

```text
INSTALL 1 QQ ...:18:20
INSTALL 3 QQ ...:20:20
RESULT __cabol_perf_fn_P_5 QQ [1,3]
RESULT __cabol_perf_fn_R_3 QQ [3]
```

At `src/cps/transform_perform.ml:6506-6520`, `cbl84_collect_body_occs` unions each nested callee's result installations into its caller's result set even when the caller's later write kills them. At **6613-6618**, `build_call` tags the result with those sequences largest-first. The walk takes the first matching tag (`src/cps/transform_expr.ml:2380-2387`). Allocation order is not reaching-definition order. Here installation 3 wins over the live installation 1.

This yields **eight wrong-binding cells**: four b0 read cells and four b0 write cells. The default controls, the one-call variant and the before/after/between variants are preserved in `extras.tsv`; supported exact variants were actually evaluated in `extras-values.tsv`. Some nested single-call b0 variants hit the existing may-halt boundary on both compilers and are not successful semantic evidence.

Evidence: `extras.py`, `extras.tsv`, `extras-values.tsv`, `identity-nested-after.txt`, freshly linked `identity_probe.ml/.exe`.

## R11-B2 — Transitive SEARCH records escape their actual binding scope

**Classification (b): wrong binding. No class-(a) claim: the same b0 BASE cells fail in the backend.**

`nested-search/nested-search-outer-0-step-0.cbl`:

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
           COMPUTE qq = 0.
           PERFORM P.
           PERFORM P.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1
           PERFORM R
           END-PERFORM.
       R.
           SEARCH T VARYING QQ
               AT END CONTINUE
               WHEN 1 = 1 CONTINUE
           END-SEARCH.
       END CONTRACT PROBE.
```

R's SEARCH spells the surrounding P counter **QQ** exactly. That counter is introduced at **17:28**. MAIN's lowercase qq at **12:20** does not denote this QQ reference.

| Cell, uniform at default/O0/O1/O3 | BASE | HEAD |
| --- | --- | --- |
| Default budget | Compiles; value 0 | Compiles; value 0; same UPLC |
| b0 | BE-CPS-WF free QQ | **CBL-84 at 21:29, naming MAIN's qq at 12:20** |

The production-transform trace shows both R and P storing `SEARCHSET [2:false]`. At `transform_perform.ml:6496-6504,6523`, unioning R's record into P carries R's `body_bound=false` unchanged, although the call to R is inside P's exact QQ binding. At **6740-6755**, P consequently plants another copy at its own MAIN call sites. The final walk evaluates that extra copy in MAIN's scope and invents the mismatch against qq. The original R-call copy inside P is correctly exact-bound; the extra transitive copy is the defect.

`nested-use/copy-exact.cbl` replaces R's body with:

```cobol
           COPY nestref11 REPLACING ==qQ== BY ==QQ==.
```

The copybook contains the same SEARCH, originally spelling qQ. The expanded reference is again exact QQ, but b0 reports the same wrong MAIN binding, now at **copybook 1:29 → main 12:20**. Default BASE/HEAD controls compile and evaluate to 0. Both b0 BASE copies retain the same free-QQ backend limitation, so these are **eight wrong-binding diagnostic cells**, not eight BASE-success regressions or successful b0 executions. The uppercase-MAIN and unrelated-Z controls, ordinary-read variant and initialization drafts are preserved; the latter do not establish an additional class-(a) finding.

This is separate from the repaired r10 cross-expansion-anchor bug: the tagged source occurrence is correct, but its caller binding context is lost while propagating the transitive record.

Evidence: `nested-search.py`, `nested-search.tsv`, `nested-search-values.tsv`, `nested-use.py`, `nested-use.tsv`, `nested-use-values.tsv`, `identity-nested-search.txt`. During exploration I initially conflated BASE's default success with its b0 outcome; the table above is the corrected classification.

## R11-B3 — Corpus oracle generation still takes expectations from HEAD

**The explicit source-derived-oracle requirement remains unmet.** This is a qualification blocker, separate from the demonstrated compiler defect B1.

The frozen judge is substantially stronger: it compares the first diagnostic line byte-for-byte with `oracle.tsv`, including both positions. Fresh mutation tests against the supplied 6,712-cell table give:

| Test | Result |
| --- | --- |
| Unmodified supplied table/oracle | 6,656 PASS + 32 PASS-VALUE + 24 PASS-SCOPE; 0 FAIL |
| Rewrite all HEAD CBL-84 reference/binding positions to 999:999 | **2,923 FAIL / 2,923 changed refusal cells** |
| Change the live multiwrite binding from valid QQ at 18:20 to valid, overwritten QQ at 17:20 | **8 FAIL / 8 mutated cells** |

However, `T/namecase/r11/oracle_check.py:253-314` reads HEAD outcomes and parses HEAD's diagnostic into reference/binding positions. `check_refusal_row` at **317-395** checks whether those supplied positions are plausible source tokens/installations. It does not independently choose the reference occurrence. `main` at **444-473** sends unpinned corpus labels through that path. `oracle_build.py:240-298` then copies those positions into the expected diagnostic. **136 refusal rows** have the `corpus/` basis; they are not independently generated reference pins. Other rows use inherited pins or explicit authored source needles; the latter are materially stronger.

Discriminating regeneration test, without changing any probe source:

```cobol
           PERFORM VARYING k, v IN M
           PERFORM P
           END-PERFORM
           GOBACK RETURNING L.
       P.
           IF K = K MOVE 1 TO L END-IF.
```

This is the existing `review-r4/probes/map-key-bad.cbl`. Its two K references are **26:15** and **26:19**, with sole k installation **21:28**. The actual table/oracle pins **26:19**. In scratch I changed both HEAD cells to report **26:15**, regenerated `oracle_check.py` → `oracle_build.py`, then ran the judge. The oracle changed to **26:15**, retained `corpus/SOLE-INSTALL-OK`, and the judge again reported **0 FAIL**. The original regenerated oracle is byte-identical to the supplied oracle, so this is the actual generator path, not a replacement implementation.

Both K tokens are real case-only references; this test demonstrates dependence on HEAD for which occurrence wins, rather than claiming that token presence alone makes either token syntactically invalid. It defeats the required independence/first-emission expectation. A frozen-oracle mutation test cannot establish that independence.

Evidence: `judge-audit.py`, `judge-audit.log`, `mutation-999-judgement.tsv`, `mutation-binding-swap-judgement.tsv`, `oracle-original/`, `oracle-mutant/`. The initial exploratory mutation pointed between tokens and was rejected; the final recorded mutation points at the other actual K token.

# Removed-lookup table and plumbing assessment

**No: not every r10 row is gone, and the retained no-ID lookup paths are not universally gap-only.** The direct SEARCH anchor repair is real; the transitive binding-context failure is B2. Several legacy matches still exist, and accumulating all scopes followed by selecting the first is not the requested association with the specific traversal occurrence.

| R10 identity-table row | R11 mechanism / assessment |
| --- | --- |
| `perform:6344-6398`, `6408-6420`, source containment + singleton result recovery | Deleted. Built-term traversal supplies result sets. The unconditional transitive result union plus largest-sequence selection is incorrect: **B1**. |
| `perform:6514-6528`, body use selection by name + containment | Deleted from `build_call`. Built-body tags now supply the use/write sequences. Callarg dedup still includes user spelling and spans (`transform_utils.ml:222-235`) alongside body sequence and call-site span. |
| `perform:6558-6569`, SEARCH copy selection / bound-before containment | Deleted. Body anchor tags supply SEARCH sequences; call copies are selected from those sets. `cbl84_collect_body_occs` still determines body-bound status from scope spellings (`:6372-6376`), rather than the former source-containment search. Transitive union loses this binding context: **B2**. |
| `expr:2356-2364`, SEARCH selection by equal anchor span | Deleted as a verdict path. `eval_search_anchors` selects the tagged sequence (`transform_expr.ml:2424-2468`). Span matching at `:2474-2496` only decides whether to report a lost-tag gap; it does not produce a refusal. COPY REPLACING exact controls confirm the old cross-expansion refusal is repaired. |
| `expr:2229`, `2403-2428`, occurrence-scope overwrite | Overwrite replaced by append (`:2278-2282`), but deferred checks still choose **`Some (bscope :: _)`** (`:2515-2519`). Other retained scopes have no association with the specific deferred copy. The direct mixed-call probes pass; no separate CLI defect was isolated specifically to this first-scope selection. The requested structural change is incomplete. |
| `utils:300-311`, `348-358`, `372-382`, `396-406`, `421-432`, no-parser-ID spelling/span recovery | Retained at current `:314-329`, `:439-450`, `:464-475`, `:489-500`, `:518-527`. New allocations are marked plumbing, but a hit can return an existing **unmarked user sequence**. The collision probe below demonstrates that these matches can feed a refusal. |
| `transform:4867-4892`, untagged SET | Repaired: ordinary SetIndex destinations call `tag_plain_write_binder` at **4892**. The own-declared-index SEARCH exemption at `transform_expr.ml:13939-13943` preserves the supplied indexed-table controls. |

`cbl84_record_gap` at `transform_utils.ml:594-597` still deduplicates by kind/span/detail. That function only records debug evidence and is harmless to a user verdict. It is distinct from the name/span record recovery above. Also, sequence **0 is a valid user sequence**, not a missing-ID sentinel: allocation starts at 0 (`:182-187`). The guard is membership in `cbl84_plumbing_seqs`, not a zero test.

I tested the guard through freshly linked production-transform harnesses, not reconstructed diagnostic text:

- Removing parser IDs for only the bad read, only its QQ bindings, or the SEARCH VARYING token makes the simple minimal-SET, SEARCH and shared-SET probes produce gaps rather than CBL-84. These are deliberate metadata fault injections, not a claim that normal parsing omits those IDs.
- **Same-span collision:** `plumbing-collision/probe.cbl` expands `COMPUTE L = qQ` from one copybook first outside a loop and then under VARYING QQ. Normal parsing gives distinct qQ occurrence IDs **0 and 3**, at the same copybook span. The harness removes only ID **3**, preserving all AST statements and source spans. In the real transform, the first occurrence allocates user USE sequence **0**, unmarked as plumbing. The second occurrence's `occ=None` branch finds that sequence by **name + span**, reuses it, and emits **CBL-84 against QQ at 14:28, with no plumbing gap for the ID-less second occurrence**, at both budgets. Thus the retained path can decide a user-name verdict when the specific reference has no parser ID.

This collision test establishes the failure of the claimed missing-ID invariant. It is **not** a new CLI accept/reject regression: removing a parser ID is fault injection, and the unchanged source already has a real case-only use. I do not count it as a separate class-(a)/(b) compiler finding. It does mean the author's universal “gap-only” justification for retaining every legacy row is false. Evidence: `plumbing.tsv`, `plumbing_probe.ml`, `plumbing-collision.tsv`, `plumbing_collision.ml` and their source inputs.

# R10 blockers and requested reruns

The independent driver completed **14,512 bounded compiler invocations / 7,256 BASE–HEAD paired cells / 1,381 source labels**. Every source runs default and b0; r5–r10 shapes run default/O0/O1/O3. This includes all author-driver labels plus the omitted r10 `results`, `scopes` and `scope-direct` sets. `replace-min` and exploratory `replacing` are also retained; their potentially nonterminating loop programs are not claimed as successful evaluations.

| Observed category | Paired cells |
| --- | ---: |
| Both compile, identical UPLC | 2,621 |
| Both compile, changed UPLC | 48 |
| HEAD compiles where BASE fails | 90 |
| Exact match to supplied refusal oracle | 2,923 |
| Located refusals in the additional r10 scope/result sets | 192 |
| Same non-recursion failure | 1,358 |
| Bounded recursion/timeout cells | 24 |

There are **0 new unexplained BASE-success faults in this retained historical set**. The new B1/B2 sources are additional probes. “Oracle match” is a frozen-table comparison, subject to B3's independence limit; it is not blanket source-proof of every oracle row. The additional scope/direct diagnostics are unchanged from r10; `results` has the four expected b0 read/write repairs (loop-copy and loop-write). Unsupported controls and bounded recursion remain separately classified in `classification.tsv`.

The requested r10 behavioral sets give these BASE–HEAD paired-cell categories. “Same failure” includes unsupported grammar/backend routes and never establishes runtime correctness.

| Set | Paired cells | Same UPLC | Byte drift | Located CBL-84 | HEAD now compiles | Same failure |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| replace-finite | 72 | 72 | 0 | 0 | 0 | 0 |
| minimal-set | 48 | 24 | 0 | 24 | 0 | 0 |
| live | 192 | 80 | 16 | 96 | 0 | 0 |
| copyresult | 64 | 16 | 16 | 32 | 0 | 0 |
| new | 320 | 92 | 0 | 112 | 16 | 100 |
| copy | 216 | 76 | 0 | 136 | 4 | 0 |
| ws-copy | 16 | 8 | 0 | 8 | 0 | 0 |
| scope-direct | 96 | 32 | 0 | 64 | 0 | 0 |
| scopes | 256 | 56 | 0 | 72 | 0 | 128 |
| results | 192 | 56 | 0 | 56 | 24 | 56 |

- **R10-B1 is repaired in its retained witnesses.** All nine replace-finite exact sources compile at both budgets and all four levels: **72 paired compile successes**. All 144 fresh BASE/HEAD evaluations return **0**. The lower/upper order reversal and same-spelling controls agree.
- **R10-B2 is repaired in its retained ordinary witnesses.** The minimal SET read/destination/write mismatches give the expected located refusals in all **24 cells**. Read-exact returns **99**, all 16 fresh executions. Destination-exact is BASE-byte-identical and returns 0. The write-exact loop repeatedly resets its counter; compilation equality is not a terminating-value claim. Its author's arena-exhaustion evidence is not a success.
- **R10-B3 is repaired in the retained direct multiwrite and COPY-result witnesses.** Both COMPUTEs in a shared paragraph retain provenance, and copyresult same/separate now refuse in all 32 mismatch cells. Exact multiwrite read returns **2**, all 16 fresh executions; exact copyresult reads return **7**, writes **9**. The supported loop-write read exact control returns **0 at default / 100 at b0**, identically on BASE and HEAD; it does not return 2. B1 above is a new nested-callee counterexample to the generalized result-set design.
- The direct mixed-call r10 probes retain **64 correct mismatch refusals / 32 exact compiles**, with unchanged diagnostic results. The older nested-wrapper `scopes` limitations are also unchanged.
- Additional `results` b0 loop-copy/loop-write read/write omissions are now located refusals; other unsupported pairs remain unsupported. The formerly uncommon two-loop gap is also now located, as shown below.

The frozen author judge on the **fresh common 6,712 paired cells** again gives **6,656 PASS + 32 PASS-VALUE + 24 PASS-SCOPE / 0 FAIL** (`judgement-fresh.tsv`). The 544 extra r10 paired cells are classified separately; I did not fabricate oracle rows for them or count absent pins as compiler failures.

Fresh focused evaluation: **532 unit-argument rows + 14 datum-argument rows**. Of these, **510 finish successfully and 36 exhaust the pluc arena**; the latter are not value successes. An additional **272 successful executions** cover the new nested-result/88-condition controls. For all **40 value-successful byte-drift pairs**, values agree and the specified fee formula decreases by **217.5416–305.5416**, using freshly serialized Flat sizes and the evaluator CPU/memory results (`costs.tsv`). The other eight byte-drift pairs exhaust the arena on both sides and remain unqualified for terminating values/fees.

The new SET-88 exact controls compile BASE-byte-identically and return 1 inline/pasted, 2 shared; their case-only condition names refuse. The retained `idx_search_varying` and `lk_search_idx` cells compile on both sides at both budgets; no reverse false SET refusal was established there. `ws-copy` exact controls return 5 in all 16 fresh executions. These supported controls do not cure B1 or the wrong SEARCH scope in B2.

# COVERAGE-GAP table

| Shape | R11 outcome | Classification |
| --- | --- | --- |
| Ordinary SET destination; exact SET followed by case-only read/MOVE/SEARCH | Located refusals in retained supported inline/pasted/shared probes | R10 ordinary blocking gap repaired |
| Two COMPUTE writes in one shared paragraph, then case-only read/write | Located refusals, exact controls supported | R10 ordinary blocking gap repaired |
| Two COPY expansions feeding a shared result, then case-only read/write | Located refusals; same/separate copybook controls agree | R10 required COPY/shared blocking gap repaired |
| Caller overwrites a nested callee's result, then returns through shared calls | **Wrong binding at b0**, not a gap | **(b), BLOCKING B1** |
| Nested shared SEARCH bound exactly in P, propagated outward to MAIN; plain and COPY REPLACING | **Wrong MAIN binding at b0**; BASE b0 has an independent backend failure | **(b), BLOCKING B2; no (a) claim** |
| Earlier one-call b0 loop-result reads without an initial binding | Same free-variable failure on both sides, including exact twins | (c), unsupported exact controls; no additional common regression established |
| Original double-install-read-shared-bad at b0 | Located **13:28 → 19:28** at all four levels | Former uncommon (c) gap now diagnosed; not a retained blocker |
| Simple missing parser-ID reference/binder/SEARCH metadata | Gap instead of flow CBL-84 | Allowed missing-evidence behavior; tested by explicit metadata fault injection |
| Same-span COPY lookup with second parser ID removed | ID-less occurrence borrows an unmarked user record and refuses | Missing-ID invariant fails; fault injection, not a new CLI behavior claim |
| Generated qualified/read wrappers, SEARCH candidates and lost-anchor records | Fresh **2,762 driver/budget cells**: **68 reports in 59 cells** (64 use, 3 search-binder, 1 searchref-unlinked); added r10 scope/result sets introduce no further census lines | No additional common missed refusal established by those census lines alone |

# Additional checks and limits

`timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install` passes. The focused test executables were built with the same disabled-cache, timeout and `-j 1` policy. `git diff --check 77cfdf1e6 a0de48542` passes.

Focused suites ran sequentially against the actual HEAD CLI, using scratch TMPDIR/OUnit files and the prescribed pluc:

| Suite | Result |
| --- | ---: |
| reg_CBL84_case_sensitive_names | 312 passed |
| reg_search_indexed | 34 passed |
| test_located_cps | 45 passed |
| test_cps_producer_seams, from test/backend | 18 passed |
| **Total** | **409 passed** |

Fresh same-process parser → transform → Field_analysis → compile_from_cps checks give **30/30 MATCH**, including success/failure/repeated-failure prefixes, the r11 identity inputs and B1. This rules out a reproduced state leak in those sequences; it does not repair the consistently wrong binding.

All explicit UPLC executions used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, with process/evaluator bounds. Compiler probes were bounded at 12 seconds, 20 for recursion/cycle shapes. The BASE executable was read-only. Build/harness logs and preliminary failed link attempts are preserved; final harnesses link the current installed build libraries.

The author's full sweep, Midnight comparison and additional suites were read as supplied evidence, not freshly requalified here. This focused review does not claim a new 814-source runtime sweep, Midnight runtime qualification, a full `dune test`, or completion of a timed-out evaluator. No lake/Lean, code fix, commit, push, stash operation, golden regeneration or publication was performed. No environment variables were printed.

Reproduction drivers and focused commands:

```sh
python3 T/namecase/review-r11/driver.py compile --fresh
python3 T/namecase/review-r11/evaluate.py
python3 T/namecase/review-r11/classify.py
python3 T/namecase/review-r11/extras.py
python3 T/namecase/review-r11/nested-search.py
python3 T/namecase/review-r11/nested-use.py
python3 T/namecase/review-r11/judge-audit.py
python3 T/namecase/review-r11/gaps.py --fresh
python3 T/namecase/review-r11/twocomp.py
python3 T/namecase/review-r11/suites.py
```

The compile driver and census ran under 3,600-/1,800-second outer bounds, with per-compile limits; individual suites had 300-second bounds. All completed. `evaluate.py` was run once on completed early cells and resumed after the driver finished; its tables contain unique artifact keys. Final tracked worktree status is clean. Nonblocking: the flow-walk header at `src/cps/transform_expr.ml:1994-2026` still describes the removed span/containment fallbacks; the implementation and this review, not that stale comment, establish the current behavior. No unrelated cleanup was performed.

Reviewer: codex gpt-6.1-sol, lane 69 review r9 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

Four blocking findings remain: the expressly retained shared SEARCH refusal regresses at b0; two pinned refusals attribute an exact inner-loop guard to the caller's binding; an ordinary assignment loses binding provenance and masks subsequent typos; and qualified-name diagnostics still report the wrong operand and can name an unrelated declaration. No new refusal of a BASE-compiling **exact** program, classification (a), was established.

Reviewed HEAD `2099a1d485997f1d8d8adac72ae67621acd69381`, branch `family/name-case-20261111`, including all 14 files in `git diff d27caadd0 2099a1d48`, against the supplied clean `af229f683` executable. Read REVIEW-R8, earlier reviews/probes, the r9 order, author report, judge, matrices, gaps, sweep and same-process harness. Paths below are relative to `T/namecase/review-r9/` unless explicitly historical. No product source or tracked test was edited.

# BLOCKING findings

## R9-B1 — The retained shared SEARCH refusal is lost at b0

**Classification (c), blocking regression of an expressly required earlier result.** This is not an acceptable newly documented gap.

Unchanged minimal program: `T/namecase/review-r7/new/search-shared-bad.cbl`.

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
           PERFORM P
           PERFORM P
           END-PERFORM.
           GOBACK RETURNING L.
       P.
           SEARCH T VARYING qq
               AT END CONTINUE
               WHEN T(qq) = 7 CONTINUE
           END-SEARCH.
       END CONTRACT AFTER-PARA.
```

Required refusal: **qq at 18:29**, naming **QQ at 12:28**. Fresh BASE and r9 compilations at default/O0/O1/O3 give:

| Budget | BASE | r9 HEAD |
| --- | --- | --- |
| default | exit 0 | correct CBL-84, 18:29 → 12:28 |
| b0 | exit 0 | **exit 0, BASE-identical UPLC** |

Round 4 and round 8 refuse at both budgets. The r8 order explicitly requires this SEARCH result on the shared b0 route. FIX-4's requirement to check the callee's inner scope does not authorize removing that retained refusal when the callee has no independent inner VARYING counter.

Relevant implementation: `src/cps/transform_expr.ml:2363-2392` checks only the scope at a location-matched SEARCH anchor, skipping an exact spelling at **2372**; `src/cps/transform_perform.ml:6393-6396` removes the previous SEARCH call-site records. The resulting shared-route check does not retain the required environment in this witness. The test was explicitly weakened to assert **COMPILED** at `test/reg_CBL84_case_sensitive_names.ml:2450-2455`; the author's judge also exempts this b0 cell in `NEW_CBL84_DEFAULT_ONLY` and the twin-rule bypass. A passing repinned test does not satisfy the retained contract.

Evidence: `history.tsv`, fresh `r9.tsv`, `identity-search.txt`; outputs `out/hist-new-search-shared-bad.*`.

## R9-B2 — The two “guard” split pins name the wrong binding

**Classification (b), blocking.** The two names below are duplicate source shapes, not two independent SEARCH refusals:

- `T/namecase/review-r8/probes2/search-local-upper-lower-lower-twice.cbl`
- `T/namecase/review-r8/probes/search-local-QQ-QQ-QQ-twice.cbl`

Use B1's preamble and outer loop, with this complete P body (the existing files contain the standalone program):

```cobol
       P.
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           SEARCH T VARYING qq
               AT END CONTINUE
               WHEN T(qq) = 7 CONTINUE
           END-SEARCH
           END-PERFORM
.
       END CONTRACT AFTER-PARA.
```

The operand at **18:49** is the **qq in this loop's UNTIL guard**. Its exact binding is **qq at 18:28**. It is not a reference to outer QQ at 12:28. Its SEARCH also spells qq exactly.

- BASE/default: exit 0; r9/default: exit 0, identical bytes.
- BASE/b0: unlocated BE-CPS-WF for qq.
- **r9/b0: CBL-84 at 18:49, naming QQ at 12:28.**
- The result holds at default/O0/O1/O3.

A BASE backend failure does not make the new false source/binding attribution correct. This wrong diagnostic already appears in r8; it was not introduced in r9, but remains blocking under this round's classification.

At `src/cps/transform_perform.ml:6360-6379`, shared-call arguments are recovered from same-name body emissions, including the guard emission. At `src/cps/transform_expr.ml:2234-2237`, a call-site case mismatch settles the copied argument before consulting its body scope. Thus an argument generated for an exact callee guard is reported as that guard's source mismatch against the caller. `identity-guard.txt` confirms the separate installation **qq at 18:28** and use **qq at 18:49**.

The author's `NEW_CBL84_B0_ONLY` table pins this wrong result as PASS-STRICT. It must not be counted as successful SEARCH coverage.

## R9-B3 — An ordinary exact assignment masks subsequent case-only uses

**Classification (c), blocking because it occurs in an ordinary single loop and a single performed paragraph.**

Minimal program, `reassign/read-inline-bad.cbl`:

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
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           COMPUTE QQ = 99
           COMPUTE L = qq
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

**qq at 13:24** must name the live QQ installed at **11:28**. BASE and HEAD instead give the same unlocated BE-CPS-WF for qq at all four levels and both budgets. Changing only this read to QQ compiles BASE-identically and returns **99** in all **16** BASE/HEAD executions. The binding is established through the production compiler and evaluator.

Replacing the read with `MOVE 1 TO qq` silently compiles BASE-identically. Replacing it with SEARCH VARYING qq likewise silently compiles. All three failures reproduce inline, in a once-performed P and a twice-performed P, at default/O0/O1/O3 and both budgets (`reassign.tsv`).

The one-statement version is even smaller: inside the QQ loop, **`COMPUTE QQ qq = 99`** silently compiles. Its second destination is a typo under QQ. Reverse the destinations to `COMPUTE qq QQ = 99` and HEAD correctly refuses. Both the silent bad program and its exact `COMPUTE QQ QQ = 99` control execute to **0** through BASE and HEAD in all 16 executions each. Multi-target UNSTRING has the same masking shape; `UNSTRING "1,2" DELIMITED BY "," INTO QQ qq END-UNSTRING EXIT PERFORM` is a terminating inline witness (silent compile at default/O3, unchanged unlocated failure at O0/O1).

Cause: normal COMPUTE assignments create untagged TLets at `src/cps/transform.ml:2890-2903`. The walk skips the already exact assignment at `src/cps/transform_expr.ml:2262`, then unconditionally pushes **(QQ, None)** at **2303**, hiding the original tagged installation. The next typo reaches the missing-binding-identity gap at **2161-2166**. Fresh instrumentation explicitly records:

```text
GAP binder .../read-inline-bad.cbl:13:24-13:26 qq under untagged QQ
```

Missing identity correctly avoids inventing a refusal, as ordered. It does **not** make this common missing diagnostic nonblocking. These real user-name gaps are absent from the author's 104-group list because its input probes do not exercise this ordinary reassignment.

Evidence: `reassign.tsv`, `multiwrite.tsv`, `identity-reassign.txt`, `identity-compute.txt`, `extra-values.tsv`.

## R9-B4 — Qualified references still use the wrong token and a spelling-only declaration lookup

**Classification (b), blocking.** Original retained probe `T/namecase/review-r7/new/qual-record-bad.cbl` reports **17:24 (FIELD)** while naming **grp**, whose token is **17:33**. This reproduces freshly in all eight level/budget cells. It is accepted by the author's generic PASS-CBL84 rule.

The new minimal `qualified/nested-bad.cbl` also demonstrates the wrong binding:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 A.
          05 GRP.
             10 JUNK PIC 9 VALUE 1.
       01 B.
          05 GRP.
             10 FIELD PIC 9 VALUE 2.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           COMPUTE L = FIELD OF grp OF B.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

- **BASE:** exit 0 at every level/budget.
- **HEAD:** `17:24: error: [CBL-84] grp is not declared; did you mean GRP (declared at 10:14)? Names are case-sensitive.`
- Correct reference token: **17:33**. Correct declaration: **B's GRP at 13:14**. **10:14** belongs to unrelated A.
- Exact control `FIELD OF GRP OF B`: BASE/HEAD byte-identical; returns **2** in all 16 executions.

At `src/cps/transform_expr.ml:2825`, `at` is the whole qualified operand's start. **2852-2857** then chooses the first declaration whose spelling is GRP, rather than the ancestor belonging to the uniquely resolved FIELD. Both mistakes predate this diff; this round explicitly makes wrong reference/binding positions blocking.

The inherited r2 inputs rerun by r3 expose additional wrong-token cells, listed individually in `wrong-positions.tsv` and `wrong-positions.txt`: LINKAGE qualifiers, qualified conditions/writes, SEARCH/SEARCH ALL table names, MAP containers, and REDEFINES targets. Examples: `lk_qual.pasted` **41:24 → 41:35**; `tbl_search_all.pasted` **41:12 → 41:23**; `map_name_lower.full` **22:12 → 22:36**; `redef_target.full` **10:11 → 10:29**. There are **40** such supplemental budget cells across **20** source labels. REDEFINES still intentionally passes the alias-entry location at `src/cps/transform_expr.ml:4535-4560`, rather than the written target token.

# Identity design and COPY

The answer to question 2 is **no**. Physical-node tags and carry helpers improve the walk, but the claimed invariant is not implemented throughout:

| Remaining lookup | Source |
| --- | --- |
| Install/read/write records deduplicate by spelling and source span; separate creations need not receive fresh identities | `transform_utils.ml:259-296` |
| Re-lowered leaves recover an old identity from (name, operand span) | `transform_utils.ml:304-311`; `transform_expr.ml:10800` |
| Untagged writes choose records by case-insensitive spelling and operand equality, then containment and smallest span/sequence | `transform_expr.ml:2270-2300` |
| Shared result rebinders select the singleton exact-spelling installation contained in the callee's transitive source body | `transform_perform.ml:6257-6270` |
| Shared arguments select body emissions by spelling and containment | `transform_perform.ml:6360-6364` |
| SEARCH selects references by equal anchor locations | `transform_expr.ml:2371` |
| One scope per sequence overwrites previous scopes | `transform_expr.ml:2229`, `Hashtbl.replace occ_scopes` |

These are actual searches, despite comments saying “no spelling or span search anywhere below” and “never looked up by spelling.” In particular, the singleton installation/source-containment fallback was reintroduced for shared results.

**Two distinct parsed occurrences can share the entire (name, span), including filename.** `src/parser/parse.ml:143-176` maps every COPY expansion back to the copybook's physical origin. Fresh `identity-copy.txt` shows two AST qQ operands, one in P and one in R, both at `copybooks/read.cpy:1:28-1:30`, collapsed into **one USE record, sequence 0**. Repeated lowering/pasting also deliberately reuses source spans. Thus this tuple is not an occurrence identity.

The new COPY probes use both the project copybooks include path and the scratch copybooks path. Exact inline/shared controls compile BASE-identically; selected controls return **10** (copied loops) and **24** (copied reads). I did not establish a further COPY-specific false refusal or wrong binding beyond the direct identity collision. That limitation does not establish the requested no-heuristics invariant.

The parser addition is **unconditional metadata**, not literally Cardano-only parser state: both LENGTH forms add an identifier span for every target. Its consumers are the Cardano CPS path and the Cardano-gated PURP004 validator branch. Midnight lowering does not read this table and is routed before Cardano CPS (`src/cabol.ml:700-728`). The expression AST is unchanged. Source inspection supports unchanged Midnight behavior; no Midnight files were modified and no fresh Midnight output qualification was performed.

# Budget-split history

Fresh r4 CLI results use the retained r4 executable in `review-r5/r4-src/`. Fresh r8 results use the statically linked historical `r8/state-full-r8.exe`, through parser → production transform → Field_analysis → compile_from_cps; they agree with the retained r8 CLI table. Its process exit 0 is not interpreted as compiler success: the harness's result text is inspected.

Each entry below is **default / b0**, uniform across the four CLI optimization levels where CLI reruns are listed. `WF qq` means the unlocated backend refusal.

| Shape | BASE | r4 HEAD | r8 HEAD | r9 HEAD |
| --- | --- | --- | --- | --- |
| R7 SEARCH shared, no inner loop | compile / compile | C84 18:29→12:28 / same | C84 18:29→12:28 / same | C84 18:29→12:28 / **compile** |
| Inner qq loop, SEARCH qq (the two duplicate “b0-only” guard labels) | compile / WF qq | C84 **introduction** 18:28→12:28 / same | compile / **wrong guard** 18:49→12:28 | compile / **wrong guard** 18:49→12:28 |
| Inner qq loop, SEARCH QQ (`upper-lower-upper-twice`) | compile / WF qq | C84 19:29→18:28 / same | compile / wrong guard 18:49→12:28 | compile / C84 **SEARCH** 19:29→18:28 |

The first row is the blocking retained-refusal regression. The second row's r4 introduction refusal is superseded by the introduction exemption; its r8/r9 guard refusal is still wrong. In the third row, default lowering has an exact outer QQ binding and already compiled in r8; the shared body has the inner qq and r9 now reports the actual SEARCH operand/binding there. This third split does not itself demonstrate a new r9 regression or a wrong r9 position. Do not treat the three b0-only pins as three successful SEARCH repairs.

# COVERAGE-GAP table

| Shape | Fresh outcome | Classification |
| --- | --- | --- |
| Shared SEARCH without an inner counter, b0 | BASE-identical silent compile | **(c), blocking retained regression, B1** |
| Exact assignment followed by lower-case read, inline/one P/two P | Same unlocated BE-CPS-WF as BASE | **(c), blocking ordinary code, B3** |
| Exact assignment followed by lower-case write or SEARCH, same routes | BASE-identical silent compile | **(c), blocking ordinary code, B3** |
| Multi-target COMPUTE/UNSTRING with an exact first target and case-only second target | Silent compile or unchanged unlocated failure, depending on form/level | **(c), blocking ordinary single-loop code, B3** |
| Author's 10 `use` groups: INSPECT, UNSTRING and qualified-array duplicate leaves | Real source-derived qq / GRP_q_FIELD leaves lack identities; another recorded occurrence supplies the refusal in the supplied bad probes | Internal coverage gaps; no additional missed refusal established in those programs |
| Author's 94 `write-anchor` groups | Generated binder plumbing | Not user-name coverage failures |

Other unchanged backend failures whose exact twin also fails are recorded individually as unchanged failures in `classification.tsv`, not promoted to successful scope evidence. Examples include counters outside TIMES/UNTIL wrapper scope, MAP k/v reads after paragraph return, and several CALL/array/LENGTH-after-call exact controls. `double-install-read-shared-bad` also remains unlocated at b0 in an uncommon repeated/two-loop composition; its exact shared backend support was not established, so it is not an additional blocker.

Question 6's synthetic-anchor claim survives the spot-check: the listed `loop_N`, `body_result_N`, `ignore_N`, `mloop_N`, `mzero`, `times_n_N` and `__cabol_perf_fn_*` anchors correspond to compiler constructors at `transform_perform.ml:3365,3687,4221,2162,1221,1366,4107,4169,4254,6156` and `transform_utils.ml:646`. In these probes they are not source user-name uses. The supplied list's 104 groups are **94 write-anchor + 10 use**, not a complete census of possible user-name gaps; B3 adds a real `binder` gap.

# Reruns, judge and compatibility

The historical driver completed **7,088 compiler invocations / 3,544 BASE–HEAD cells / 506 source labels**. It includes every r3 extra/repin, r4 root/probes, r5–r7 probe directory, and r8 focused/chains/probes/probes2/extra/order-probes program. All run at default and b0; every r5–r8 shape additionally runs O0/O1/O3. The supplemental **1,540 invocations / 770 cells / 355 labels** cover the 344 r2 inputs inherited by r3, all ten r8 controls at all four levels/budgets, and the controller inline-shadow control.

Every historical outcome is classified in `classification.tsv`:

| Historical table | Correct / unchanged within the stated scope | (a) | (b) blocking | (c) blocking | Inconclusive bounded recursion |
| --- | ---: | ---: | ---: | ---: | ---: |
| `r9.tsv` | 3,509 | 0 | 16 | 4 | 15 |
| `supplement.tsv` | 730 | 0 | 40 | 0 | 0 |

“Correct / unchanged” does not certify BASE backend bugs or malformed setup inputs as valid language behavior. Equal unlocated failures with an unsupported exact twin remain outside the established in-scope requirement. Recursive timeout/stack-overflow observations are not successful evidence.

All **1,568 both-successful historical pairs** preserve BASE UPLC bytes. All **388 both-successful pairs** across `new.tsv`, `reassign.tsv`, `multiwrite.tsv` and `qualified.tsv` also preserve bytes. The introduction grid exercises pattern, VARYING and MAP k/v against WS, REDEFINES, LINKAGE, SCRIPT-PARAMETERS and SELECT. No BASE-accepted exact program in that grid is newly refused. Some LINKAGE/parameter cases keep BASE's independent CBL-57/SUB-PARAM-1 rejection; these are not accepted introduction examples.

R8's original parameter-pattern false refusal is fixed: both original QQ and renamed RR controls now compile BASE-identically and return **1**, including supplied Data parameter application. Original sibling-read/write/SEARCH, chain-0/1/2, inner-SEARCH binding and LENGTH OF operand probes now give the requested diagnostics, apart from the separate B1/B2 cases above. New LENGTH-OF also names its identifier token. The selected numeric value checks reproduce **10/6** for sibling controls, **18** for order-exact-use, **12** for shared-read, and **3** for SEARCH exit.

Across `values.tsv`, `extra-values.tsv` and `qualified-values.tsv`, there are **344 actual pluc executions: 312 successes and 32 failures**. The failures are sixteen new LENGTH-counter executions and sixteen copied counter-write executions; both sides fail, and neither is claimed as a successful value check. No full historical evaluator matrix was rerun. Successful value evidence includes the **99** reassignment controls and **2** qualified controls described above.

The author's judge rerun over the fresh historical table reports **0 FAIL**: PASS-STRICT 614, PASS-CBL84 832, PASS-INTENDED 54, PASS-SAME 1325, PASS-BOTHFAIL 711, PASS-TIMEOUT 8; determinism **54/54**. This is **not acceptance**: it explicitly exempts B1, pins B2's wrong guard, and checks only “located CBL-84 exists” for B4's original qualifier probe. The new B3 programs are absent from its source set. The judge's eval section has no rows in this rerun; the separate evaluator evidence above is the actual fresh value evidence.

A freshly relinked production-seam `state-full-r9.exe` gives **20/20 MATCH** in `twocomp.tsv`, across standalone/after-success/after-failure/repeated-failure sequences and controls. No cross-compilation state leak was found.

# Sweep reconciliation

The two changed files are exactly:

1. `examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol`
2. `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol`

Both are recorded **base_rc=124, head_rc=124, TIMEOUT** in r9. They are the same two 30-second timeout cases identified in r8. The sweep harness calls two timeouts BOTHFAIL; that is a harness classification weakness, not compiler rejection evidence. Host load as the cause of elapsed time was not independently established.

Sequential **180-second bounded retries** freshly compile both files on BASE and HEAD:

| File | BASE / HEAD SHA-256 |
| --- | --- |
| CU-132 | `18c9d6baee4bb2adb05a5af68434a8f2cec85d42db05bcaae946cc0e62d04944` |
| CU-229 | `3fbdcb14778aa2a230c856bc5298273ddbc4c5d89063cd45e5edf9318b745a4b` |

Thus the qualified result is again **674 IDENTICAL / 140 BOTHFAIL / 0 DIFF**, not 672/142. No HEAD refusal of a BASE-compiling tracked file was found. Independently hashed all 672 supplied successful artifact pairs and compared complete stderr plus exit codes for all 140 non-timeout failing pairs. The supplied set exactly matches current `git ls-files`: **814 files**, with no source-content changes against BASE in those extensions. This was an artifact audit plus fresh retries of the two disputed rows, not a new compilation of all 814 files. Evidence: `sweep-evidence.txt`, `sweep-retry.tsv`.

# Commands, checks and limits

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
git diff --check d27caadd0 2099a1d48
python3 T/namecase/review-r9/driver.py compile
python3 T/namecase/review-r9/supplement.py
python3 T/namecase/review-r9/judge.py
python3 T/namecase/review-r9/newprobes.py
python3 T/namecase/review-r9/copycheck.py
python3 T/namecase/review-r9/reassign.py
python3 T/namecase/review-r9/multiwrite.py
python3 T/namecase/review-r9/qualified.py
python3 T/namecase/review-r9/twocomp.py
python3 T/namecase/review-r9/suites.py
```

The initial COPY drafts used quoted names and an inline period; these produced setup errors and were corrected in scratch before the final `new.tsv` run. Exploratory unsupported MOVE/ADD/SUBTRACT multi-target syntax remains equal parser rejection in `multiwrite.tsv`; it is not semantic evidence. The valid multi-target COMPUTE/UNSTRING witnesses are separate.

Build and diff check pass. Focused executables were built together under timeout 900, DUNE_CACHE disabled, Dune **-j 1**, then run sequentially with 300-second bounds, scratch TMPDIR/OUnit logs and the real HEAD CLI:

| Suite | Passed |
| --- | ---: |
| CBL-84 | 278 |
| CBL-37 binder scope / string-digits parity | 20 / 3 |
| CBL-58 | 47 |
| CBL-61 | 61 |
| CBL-67 binder / Bool-UTXO / mixed comparison | 85 / 25 / 14 |
| CBL-77 | 134 |
| SEARCH indexed | 34 |
| Located CPS | 45 |
| **Total** | **746** |

The author reports seven M8 located checks; the focused `test/cps/test_located_cps.exe` actually run here contains **45** passing tests. Golden-UPLC, example-source-map and register-number results were read as supplied evidence, not independently rerun. No full `dune test` ran.

All compiler/API probes were bounded; the historical driver uses 12-second bounds, extended to 20 seconds for recursive cycle probes. Every explicit UPLC evaluation used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. The BASE executable/worktree was not modified. No code fix, commit, push, stash operation, golden regeneration or publication was performed. No environment variables were printed. Tracked worktree status is clean.

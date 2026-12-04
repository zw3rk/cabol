Reviewer: codex gpt-6.1-sol, lane 69 review r5 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

R4-B1 and R4-B2 are fixed on their original probes. Two blockers remain: binder metadata does not follow a performed paragraph's exit into subsequent statements/paragraphs, and the SEARCH VARYING change extends the owner's PERFORM-only decision. The re-pinned SEARCH acceptance cell also emits code that faults on a nonempty byte-string map.

Reviewed `git diff 885d72cc2 29d6f197a`, including all four changed files. Candidate HEAD is `29d6f197a138bef517e550a06ad4944bc4f27c52`; BASE is `af229f6837bc112259f0257159cc48f8fce26b92`. Read REVIEW-R4.md, its probe drivers/sources, the r5 order, author report and r5 evidence. Evidence paths below are relative to `T/namecase/review-r5/`. The header uses the machine's local date, preserving the requested decision date.

# BLOCKING findings

## R5-B1. A counter exposed by a performed paragraph is absent from subsequent reference checks

Relevant code: `src/cps/transform_expr.ml:4725-4757` propagates binders present **before** a call, but computes no callee exit scope. `:4775-4793` rechecks paragraphs independently. The existing statement threading at `:4197-4240` only recognizes syntactic loop/SEARCH introductions, not binders exposed by `PERFORM P` or successive members of a THRU range. Therefore a counter that the real lowering makes observable after P is missing from the diagnostic context.

Minimal source, `final-probes/return-read-bad.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. AFTER-PARA.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM P.
           COMPUTE L = L + qq.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM.
       END CONTRACT AFTER-PARA.
```

The reference at **12:28** must report CBL-84 naming `QQ` at **15:28**. BASE, r4 HEAD and r5 HEAD instead all exit 1 with the same unlocated diagnostic:

```text
error: [BE-CPS-WF] Free variable in CPS (compiler bug): qq
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

Replacing line 12 with `MOVE 1 TO qq.` (`return-write-bad.cbl`, reference **12:22**) silently compiles on all three revisions. Replacing the reference with exact `QQ` compiles byte-identically on BASE/r4/r5. The exact **read** control evaluates to **7** on BASE and r5: P adds 3 to L and exposes the counter's exit value 4. This establishes the binding through the production compiler/evaluator, rather than assuming scope from source text.

All default/budget-0 results:

| Probe | BASE | r4 HEAD | r5 HEAD |
| --- | --- | --- | --- |
| `return-read-bad` | unlocated BE-CPS-WF | same | same |
| `return-write-bad` | silently compiles | same bytes | same bytes |
| `return-read-exact` | compiles, value 7 | same bytes | same bytes, value 7 |
| `thru-exit-read-bad` | unlocated BE-CPS-WF | same | same |
| `thru-exit-write-bad` | silently compiles | same bytes | same bytes |
| `thru-exit-read-exact` | compiles, value 7 | same bytes | same bytes, value 7 |
| `sequential-read-bad` | unlocated BE-CPS-WF | same | same |
| `sequential-write-bad` | silently compiles | same bytes | same bytes |
| `sequential-read-exact` | compiles, value 7 | same bytes | same bytes, value 7 |

The THRU variant uses `PERFORM P THRU Q.` and puts `COMPUTE L = L + qq.` in Q after P's loop (`validated/thru-exit-read-bad.cbl`, **18:28**, binding **14:28**). The sequential variant uses `PERFORM P.` followed by `PERFORM Q.`, with the same read in Q. These exercise the requested THRU/inter-paragraph interaction directly.

The return and THRU read/write results also reproduce at **O0, O1 and O3**, at both budgets. Exact twins retain BASE bytes at every tested level. This is a remaining lane-contract defect, already present on BASE/r4, rather than a newly introduced byte regression. The review requirement explicitly makes surviving silent case mismatches and unlocated case-mismatch failures blocking.

Evidence: `final-probes.tsv`, `validated.tsv`, `extra-checks.tsv`, `exit-levels.tsv`, `eval.tsv`, `sequential-eval.tsv`; sources in `final-probes/` and `validated/`. The full measured hashes are in the TSVs. Acceptance requires located CBL-84 for these bad references while retaining the exact controls' bytes and value 7.

## R5-B2. SEARCH VARYING was reclassified without a SEARCH contract decision

Changed code: `src/cps/transform_expr.ml:2043-2047,2084-2092` removes the live-binder case check from SEARCH VARYING. `test/reg_CBL67_binder_select_data.ml:1682-1700` changes an exact CBL-84 refusal into compile-only acceptance and attributes that change to the 2026-11-12 decision. That decision names **undeclared PERFORM VARYING counters**. It does not replace the existing SEARCH rule. This extension needs a separate owner decision; the current PERFORM ruling does not authorize the re-pin.

Minimal source, `search/minimal-search.cbl`:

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

At default and budget 0: BASE compiles; r4 HEAD refuses CBL-84 at **13:29**, naming `QQ` at **12:28**; r5 HEAD compiles byte-identically to BASE (SHA-256 `8d4935faa29ae0902a4f61360e746a0ddd605f636056dc1c275be52b91de2412`).

### What the re-pinned r11 cell actually compiles

`search/r11.cbl` reproduces the test's complete generated source. Its table is **not INDEXED BY**:

```cobol
       01 T PIC 9 OCCURS 2 TIMES VALUE 7.
```

Inside `PERFORM VARYING K, V IN M`, where M is `MAP-OF BYTESTRING TO BYTESTRING`, it executes:

```cobol
           SEARCH T VARYING k
           AT END CONTINUE
           WHEN T(k) = 7 CONTINUE
           END-SEARCH
           IF K = 1 ACCEPT ELSE ACCEPT END-IF
```

| Input, O0/O1/O2/O3, default and budget 0 | BASE | r4 HEAD | r5 HEAD |
| --- | --- | --- | --- |
| Actual r11, non-INDEXED table | compiles | CBL-84 at 22:29, K at 21:28 | compiles, BASE-identical bytes |
| Same r11 with `INDEXED BY TI` | CBL-83 at 22:29 | CBL-84 at 22:29 | CBL-83 at 22:29 |
| Indexed table, unrelated undeclared `z` | CBL-83 | CBL-83 | CBL-83 |

CBL-83 has **not** been disabled. Its existing production rule is specifically for INDEXED BY tables (`src/cps/transform_expr.ml:13219-13254`; `src/cps/transform.ml:4951-4959`). On a non-INDEXED table, BASE retains legacy position binding for an undeclared name. Therefore actual r11's new acceptance is not evidence that an INDEXED table now accepts undeclared VARYING names. On an INDEXED table, the supposed “new introduction” still fails CBL-83: the author has not established one general SEARCH introduction rule.

There is also value evidence against treating the re-pin as a successful behavior cell. With the test suite's authentic SPENDING context and datum `Constr 0 [Map [(B #41, B #41)]]`, actual r11's BASE and r5 artifacts both exit **6**, `Type mismatch: Expected integer constant`, at **all four optimization levels and both budgets**. r4 rejects before emitting this code. The changed assertion only checks compilation; it does not check a value or successful execution. The original BASE fault is not a new runtime regression, but r5 newly removes r4's refusal and enshrines this faulty program as an acceptance cell.

Evidence: `search-minimal.tsv`, `search.tsv` (96 compiles), `search/*.cbl`, `eval.tsv` (16 r11 executions), `search.py`, `search_min.py`, `eval.py`. Restore the existing SEARCH refusal within this lane's agreed scope, or obtain and implement a separate SEARCH decision with value-level coverage.

# Nonblocking notes

1. The fixpoint is deterministic and terminating as written. It visits a fixed site list in walk order and paragraphs in source order, appending contexts monotonically. Each context contains only finitely many source binder/location pairs; extension introduces no fresh locations and removes inherited copies of direct pairs. The possible bounded lists are finite, including cyclic call graphs. Ten repeated conflicting-site diagnostics, alternating budgets, were byte-identical (`determinism.json`). This establishes deterministic behavior, not completeness of scope propagation; R5-B1 remains.
2. “Deduplicated sets” is slightly stronger than the implementation: equality is ordered-list equality, and duplicate candidates in one iteration are filtered against `cur`, not against other new candidates (`:4761-4765`). This can retain redundant contexts. I found no resulting correctness failure and make no performance claim.
3. The fresh r5 sweep TSV really contains **814 rows: 674 SAME-OK / 140 SAME-FAIL / 0 DIFF**, including the three corrected COPY sources. There is no longer an r4-style discrepancy between the TSV and a correction note.

# What I verified

## 1. R4-B1 and R4-B2 reruns

Reran every `review-r4/minimal-*.cbl`, every `review-r4/probes/*.cbl`, and the controller's unchanged `ctl-r4/inline-shadow.cbl`: **47 sources, 188 compiles**, BASE versus r5, default and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. Results are in `r4-rerun.tsv`; full stderr and emitted UPLC are in `out/`.

- `minimal-write`: CBL-84 **23:22**, naming qq **17:28**, both budgets. BASE silently compiles at default and fails unlocated at b0.
- `minimal-read`: CBL-84 **23:28**, naming qq **17:28**, both budgets. BASE fails unlocated.
- `minimal-match-read`: CBL-84 **35:28**, naming AMT **27:12**, both budgets. BASE fails unlocated.
- SPENDING twins `two-loops-same`, `two-loops-read`, `two-arms-read` also refuse with located CBL-84.
- `minimal-shadow-counter` and controller `inline-shadow`: BASE/r5 compile byte-identically at both budgets and all **eight** executions return **18**. This fixes both performed-paragraph and inline R4-B2.
- Every pair in this rerun where both compilers succeeded had identical UPLC bytes: **40 successful pairs**. The supplementary r4 controls `two-loops-independent`, `ws-homonym-exact`, `shadow-pattern-samefold` also preserve bytes at both budgets (`final-probes.tsv`).
- Original pasted/shared called-read controls return **6/12**; called-write controls return **0**, BASE/r5, both budgets (**16 executions**, `eval.tsv`). Original single-site bad paths remain located CBL-84.
- Exact self/mutual recursion probes exceed the **12-second** per-compile bound on BASE and r5; downstream recursive compilation remains inconclusive. Case-mismatch cycle probes reach located CBL-84 on r5 at both budgets. `both-sites-exact` retains the same pre-existing free-variable failure; GO TO retains the same syntax refusal.

## 2. Per-call-site sets and execution roots

Independent probes in `probes/` and `final-probes/`, compiled against BASE/r5 at both budgets:

| Shape | r5 result |
| --- | --- |
| Three distinct scoped sites QQ/qq/Qq, reference qQ | CBL-84 at 28:22, QQ at 12:28 |
| Same three sites, reference QQ exact at only the first | CBL-84 at 28:22, qq at 17:28 (`three-sites-one-exact`) |
| MAIN -> A -> C -> P and MAIN -> B -> D -> P, different loop spellings | CBL-84 at 31:22, qq at 17:28 |
| Different contexts for P THRU Q and Q THRU R, Q performs S | CBL-84 in S at 29:22, qq at 17:28 |
| MAIN performs A; only A's local loop performs P | CBL-84 in P at 21:22, qq at 16:28 |
| Mutual P/Q cycle with inherited QQ | Located CBL-84; checker terminates |
| Unperformed DEAD paragraph has conflicting qq site | DEAD's context does not contaminate reachable exact P; byte-identical success |
| Three different binders, P reads only exact WS L | Byte-identical success |

Exact controls for the nested-chain, THRU-context, performed-only-path and unreachable-caller shapes compile byte-identically. The remaining THRU/return counterexamples are R5-B1.

ENTRY-POINT is not a validated Cardano route: both compilers reject both exact/bad entry-caller probes with **TARGET003**, `ENTRY-POINT requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` (`src/validation/validator.ml:515-517`). Midnight in turn excludes Cardano paragraphs (`:540-542`), and this checker is Cardano-gated. Thus the new `caller=None` arm is not qualified by a successful production Cardano ENTRY execution; it has no such validated route. The existing CBL-84 suite's two Midnight isolation cells pass. No claim of new Midnight runtime qualification is made.

## 3. Introduction boundaries and restored outer scope

The optional `is_introduction` flag is passed as true only at the plain and WITH TEST AFTER PERFORM VARYING pre-pass sites (`:4465,4519`). It skips the flow-binder check only in `R_unknown`; declaration/index checks still run. Lowering contexts do not populate the flow-binder metadata. The separate SEARCH change is R5-B2.

Independent declared-name probes produce byte-identical **r4/r5 full diagnostics** at default/b0:

| Declared QQ kind | Reference position | Named declaration |
| --- | --- | --- |
| WS | 12:28 | 9:11 |
| LINKAGE | 21:28 | 18:20 |
| SELECT | 14:28 | ENVIRONMENT at 3:8 |
| SCRIPT-PARAMETERS | 13:28 | 8:11 |
| REDEFINES alias | 13:28 | 10:11 |
| INDEXED BY | 13:28 | 9:41 |

Every row is CBL-84. Evidence: `validated.tsv`, with the valid SPENDING LINKAGE probe in `final-probes.tsv`. Earlier malformed LINKAGE/inner-scope drafts in `new.tsv` are setup rejections, not semantic evidence; the corrected sources/results are in `validated/` and `final-probes/`.

With the inner qq loop enclosed in an IF list, a later `MOVE 1 TO qq` in the outer QQ loop gives CBL-84 at **17:22**, naming outer QQ **11:28**, at both budgets (`validated/inner-out-of-scope.cbl`). Its exact outer-QQ twin compiles BASE-identically. The IF is necessary to test a scope that actually ends: a direct loop's counter deliberately remains observable through the rest of its enclosing statement list.

## 4. Byte identity sweep spot check

Read and counted the fresh `T/namecase/r5/sweep.tsv`, inspected its driver, and independently compiled **22 tracked sources**: **18 SAME-OK / 4 SAME-FAIL / 0 DIFF**, including all three COPY files with `-I copybooks`:

- `test/contracts/blockchain_types_test.cabol`
- `test/contracts/test_copy_suppressing.cabol`
- `test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol`

Successful output bytes match; failing cases have identical exit/stdout/complete stderr. Other sample rows cover examples, corpus translations, language-family packages, theorem fixtures, BLS and source-map fixtures. Tracked `.cbl/.cabol/.cabal` source bytes are unchanged from BASE. Evidence: `spot.py`, `spot.tsv`, `spot.log`. This corroborates the sweep; it does not repeat all 814 compiles or cover the new synthetic counterexamples.

## 5. New cells, build and focused checks

The six new conflict cells compare the complete diagnostic, including CBL-84, exact message, literal reference position and binding position (`test/reg_CBL84_case_sensitive_names.ml:1420-1441`). Four shadow compile cells assert success, and four shadow value cells use real pluc and compare the full integer-18 result (`:1489-1536`). They cover the requested original r4 counterexamples at both budgets. They do not cover callee exit scopes. The r11 replacement asserts compilation at O0..O3 and supplies neither a diagnostic nor a value assertion.

Commands completed successfully:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 \
  test/reg_CBL84_case_sensitive_names.exe test/reg_CBL37_binder_scope.exe \
  test/reg_CBL67_binder_select_data.exe test/reg_search_indexed.exe \
  test/cps/test_located_cps.exe
git diff 885d72cc2 29d6f197a --check
```

Built r4's CLI from a `git archive 885d72cc2` snapshot under `review-r5/r4-src`, with `timeout 900 env DUNE_CACHE=disabled direnv exec . dune build --root <scratch>/r4-src -j 1 src/cabol.exe`; build succeeded. Reused the permitted BASE CLI read-only after checking its worktree's clean status and exact af229f683 HEAD.

Ran executables directly under timeout 300, `-runner sequential`, pinned pluc first on PATH, `CABOL_REVIEW_CLI` set to the actual candidate, and all temporary/OUnit outputs under this review directory:

| Suite | Result |
| --- | --- |
| reg_CBL84_case_sensitive_names | 176/176 |
| reg_CBL37_binder_scope | 20/20 |
| reg_CBL67_binder_select_data | 85/85 |
| reg_search_indexed | 34/34 |
| test/cps/test_located_cps | 45/45 |

Logs: `build.log`, `build-r4.log`, `build-tests.log`, `suites.tsv`, individual suite logs. The remaining author-reported suites and make gates were inspected as supplied evidence, not independently rerun. The first SEARCH driver used unsupported `-O0` spelling; it was corrected to `-O 0` and all 96 comparisons were rerun. Only the final successful driver results are used above.

All explicit UPLC execution used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. No source/test fix, full dune test, push, stash operation, commit, golden regeneration or product publication was performed. The worktree remains clean; all review artifacts are under the authorized scratch directory.

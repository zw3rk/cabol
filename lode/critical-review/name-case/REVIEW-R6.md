Reviewer: codex gpt-6.1-sol, lane 69 review r6 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The original R5-B1 return/THRU/sequential probes now pass, and R5-B2 is reverted correctly. Two blocking scope defects remain. The exit analysis misses bindings exposed through conditional completion paths and a post-test UNTIL wrapper. The wrapper omission also makes HEAD reject an exact-spelling program that BASE compiles and evaluates to 10.

Reviewed all three files in `git diff f1ae8b541 5baa571b4`. Candidate HEAD is `5baa571b47f17e9db67d7352c3c4cac329937f5a`; BASE is `af229f6837bc112259f0257159cc48f8fce26b92`. Read REVIEW-R5.md, its probe drivers/sources, the r6 order, author report and supplied r6 evidence. Reused the requested clean BASE executable without modifying its worktree. All evidence paths below are relative to `T/namecase/review-r6/`, unless explicitly prefixed otherwise. The header uses the machine's local date and preserves the requested decision date.

# BLOCKING findings

## R6-B1. Conditional paragraph completion can expose counters and MATCHING binders that the exit set discards

Relevant changed code: `src/cps/transform_expr.ml:4721-4729` collects only direct paragraph calls/THRU and `escaping_binders` of the top-level statement. That helper returns nothing for IF/EVALUATE/MATCHING (`:4242-4264`), and their nested walks discard the resulting scopes (`:4268-4312`). The comments at `:4700-4703` and `:4238-4239` assert containment too broadly. The production paragraph substitution can splice the caller's continuation into the completing branch, keeping its bindings visible. A halting alternative does not require a binding for the caller continuation.

Minimal program, `probes/if-exit-read-bad.cbl`:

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
           IF L = 0
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM
           ELSE GOBACK RETURNING L END-IF.
       END CONTRACT AFTER-PARA.
```

The reference at **12:28** must give located CBL-84 naming **QQ at 16:28**. BASE and HEAD instead both exit 1 with:

```text
error: [BE-CPS-WF] Free variable in CPS (compiler bug): qq
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

Changing only that reference to exact `QQ` makes BASE and HEAD compile byte-identically and evaluate to **7**. P adds 3 to L and exposes the counter's exit value 4. This is a real binding exposed by the lowering, rather than an inference from a syntactic nesting rule. Replacing the read with `MOVE 1 TO qq.` at **12:22** silently compiles on both compilers, also with identical emitted bytes.

The failure reproduces with ordinary EVALUATE and with MATCHING:

| Shape | BASE | HEAD | Exact control |
| --- | --- | --- | --- |
| IF: loop in THEN, ELSE GOBACK | Bad read: unlocated BE-CPS-WF; bad write compiles | Same | Byte-identical; read returns 7 |
| EVALUATE: loop in WHEN 0, WHEN OTHER GOBACK | Bad read: unlocated BE-CPS-WF; bad write compiles | Same | Byte-identical; read returns 7 |
| MATCHING: WHEN CONSTR 0 (QQ), WHEN OTHER GOBACK | Bad Data read: unlocated BE-CPS-WF; bad write compiles | Same | Byte-identical; Data comparison returns 1 |
| MATCHING: two CONSTR arms bind QQ, WHEN OTHER GOBACK | Same | Same | Byte-identical; Data comparison returns 1 |

The EVALUATE counter reference is **12:28**, binding **17:28** (`evaluate-exit-read-bad.cbl`); its write is **12:22**. The authentic SPENDING MATCHING read is `CALL "data-equals" USING qq QQ RETURNING L.` at **22:37** in `match-halt-data-bad.cbl`. Its exact `QQ QQ` twin executes against a real V3 context with redeemer `Constr 0 [I 4]` and returns **1**, using the established Data builtin. The lower-case read remains an unlocated free variable. The corresponding MATCHING bad writes also compile silently.

These results hold at **default, O0, O1 and O3**, at both **default budget and budget 0**. IF/EVALUATE exact read/write controls preserve BASE bytes in all 32 pairs; their exact reads return 7 in all 32 executions. The two MATCHING Data exact controls preserve bytes in all 16 pairs and return 1 in all 32 executions. These are surviving lane-contract defects, even though BASE also mishandles the bad references.

Evidence: `discriminating.tsv`, `matching.tsv`, `matching-data.tsv`, `eval.tsv`, `matching-data-eval.tsv`; named sources in `probes/`, emitted artifacts and full stderr in `out/`. The simpler IF/EVALUATE variants with a continuing, unbound alternative fail even with exact `QQ` on BASE; they do not establish escape. Likewise MATCHING with WHEN OTHER CONTINUE fails on its exact control. The blocking cases above specifically establish completing paths on which the binding is retained. Simply unioning every nested binder would not model this distinction.

## R6-B2. A post-test UNTIL wrapper loses callee exit metadata, including a BASE-compatible exact binding

Relevant code: `src/cps/transform_expr.ml:4209-4229` threads exits only for a bare paragraph call or THRU; `:4251-4259` recognizes only a wrapped VARYING/MAP loop's own introductions. A `PerformTestAfter (PerformUntil ...)` contributes no exits from the calls in its body. The r6 addition can therefore retain an older paragraph's counter while omitting the newer counter that the actual lowering exposes.

Minimal exact-spelling compatibility counterexample, `probes/wrapper-shadow-exact.cbl`:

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
           PERFORM WITH TEST AFTER UNTIL L > 3
           PERFORM R
           END-PERFORM.
           COMPUTE L = L + qq.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM.
       R.
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           ADD 1 TO L
           END-PERFORM.
       END CONTRACT AFTER-PARA.
```

R introduces a **new** undeclared `qq` counter, as the owner's PERFORM ruling permits. The final reference spells that binding exactly. BASE compiles at both budgets and all tested levels, and all eight BASE executions return **10**: each paragraph adds 3 to L, then the exposed `qq` contributes 4.

HEAD instead exits 1, at every tested level/budget, with:

```text
<source>:15:28: error: [CBL-84] qq is not declared; did you mean QQ (declared at 18:28)? Names are case-sensitive.
```

This violates the explicit BASE compatibility requirement. The declaration it should recognize is the exact **qq at 22:28**, exposed by R through the wrapper. The false refusal is not an unauthorized case-only reference.

The omission also leaves the original kind of bad reference undiagnosed. `wrapper-exit-read-bad.cbl` has only the post-test wrapper calling P, where P introduces QQ, followed by `COMPUTE L = L + qq.`. BASE and HEAD fail unlocated with free variable `qq` at **14:28**, instead of CBL-84 naming **QQ at 17:28**. Its exact `QQ` twin compiles BASE-identically and returns **7**. The `MOVE 1 TO qq.` variant at **14:22** silently compiles on both compilers. Exact read/write controls retain BASE bytes in all 16 pairs; the read controls return 7 in all 16 executions.

All results above were repeated at **default, O0, O1 and O3**, at both budgets. Evidence: `shadow.tsv`, `discriminating.tsv`, `eval-write-shadow.tsv`, `eval.tsv`, and `probes/wrapper-*.cbl`. The ordinary pre-test UNTIL and TIMES probes do not establish the same escape: their exact controls outside the wrapper fail BE-CPS-WF on BASE. The post-test counterexamples are the discriminating production route.

# Nonblocking notes

1. MAP-OF key/value bindings do **not** escape in the tested paragraph-return shape. Both exact K and exact V reads after the call fail unlocated BE-CPS-WF on BASE and HEAD, at both budgets (`boundary.tsv`, `probes/map-{k,v}-exact.cbl`). The collector nevertheless exports those pairs through `escaping_binders` at `src/cps/transform_expr.ml:4246-4249`, so the result is an over-approximation as well as the under-approximation above. HEAD changes their bad lower-case reads into CBL-84. I did not establish a BASE-accepted exact-program failure from MAP alone. The real MAP lowering explicitly puts the empty-list exit outside its per-iteration key/value TLets (`src/cps/transform_perform.ml:3905-3918`).
2. The new cells accurately pin the requested original counterexamples, but do not cover the blocking completion paths. Twelve refusal cells compare complete CBL-84 text, reference position and binding position; six exact read cells execute real pluc and require the full integer-7 result; six exact write cells check compilation only (`test/reg_CBL84_case_sensitive_names.ml:1682-1769`). They do not themselves assert BASE byte identity or write values. The independent comparisons/evaluations below cover those original controls.
3. The exit fixpoint uses finite source binder/location pairs and set equality; its collection is monotone in membership. I found no additional termination defect in that new collector. This is not evidence that its syntactic exit model is complete.

# What I verified

## 1. Original R5-B1 return/THRU/sequential probes

Independently compiled all 12 r6 sources, BASE versus HEAD, at default/O0/O1/O3 and both budgets: **192 compiles** (`levels.tsv`). All **48 HEAD bad-reference results** have the required exact CBL-84 message and positions:

| Shape | Read reference | Write reference | Named declaration |
| --- | --- | --- | --- |
| Return | 12:28 | 12:22 | QQ at 15:28 |
| THRU exit | 18:28 | 18:22 | QQ at 14:28 |
| Sequential calls | 19:28 | 19:22 | QQ at 15:28 |

The message is exactly `qq is not declared; did you mean QQ (declared at <site>)? Names are case-sensitive.` BASE still fails the bad reads with BE-CPS-WF and silently compiles the bad writes.

All **48 exact BASE/HEAD pairs** preserve UPLC bytes. All **48 exact read executions** return **7**, using the specified pluc. Exact writes also preserve BASE behavior: return/sequential writes return **3**, and the THRU write returns **0**, across all levels/budgets/sides (**48 executions**). Thus value 7 is the read-control result; claiming it for these unchanged write programs would be incorrect. Evidence: `levels.tsv`, `eval.tsv`, `eval-write-shadow.tsv`.

## 2. Exit binder boundaries and production behavior

In addition to the blocking cases above, compared the following BASE/HEAD shapes at default and budget 0 (`boundary.tsv`):

| Probe | BASE | HEAD |
| --- | --- | --- |
| P performs Q; Q exposes QQ; caller reads exact QQ | Compiles, value 7 | Identical bytes, value 7 |
| Same transitive path, caller reads qq | Unlocated BE-CPS-WF | Located CBL-84 at 12:28 naming QQ at 17:28 |
| P THRU Q, P performs R exposing QQ, Q reads exact QQ | Compiles, value 7 | Identical bytes, value 7 |
| Same THRU path, Q reads qq | Unlocated BE-CPS-WF | Located CBL-84 at 16:28 naming QQ at 18:28 |
| IF/EVALUATE loop or callee call with an unbound continuing alternative | Exact and bad controls fail BE-CPS-WF | Same |
| MAP key/value after paragraph return | Exact and bad controls fail BE-CPS-WF | Exact fails unchanged; bad gets CBL-84 |
| MATCHING after paragraph return, WHEN OTHER CONTINUE | Exact and bad controls fail BE-CPS-WF | Same |
| TIMES / pre-test UNTIL enclosing a paragraph call, tested in caller and in callee | Exact and bad controls outside wrapper fail BE-CPS-WF | Same |
| Post-test UNTIL enclosing call in caller | Exact compiles, bad read fails unlocated | Exact bytes match, bad read still fails unlocated: R6-B2 |
| Author's nested-leak, bad rr / exact RR | Both fail BE-CPS-WF | Same |

All eight transitive/THRU exact evaluations return 7. The author's nested-leak sources were run untouched from `T/namecase/r6/`; the exact RR control does not compile on BASE, so it does not establish an escaping binder. A blanket claim that every nested scope is contained is nevertheless refuted by R6-B1/R6-B2.

`extra.tsv` also corroborates counter escape when both IF arms or both EVALUATE alternatives introduce QQ, even without a halting alternative. These are supporting compile probes; the named final discriminating controls provide the value evidence.

MATCHING value evidence uses `data-equals`. Earlier arithmetic drafts in `matching.tsv` compile their exact controls but fault at execution because the binders carry raw Data; `matching-eval.tsv` records that fault. Those arithmetic executions are excluded from successful value claims. The corrected Data controls in `matching-data*.tsv` all execute successfully.

## 3. SEARCH revert and the r11 assertion

Reran all five r5 SEARCH sources against BASE/HEAD at default/O0/O1/O3 and both budgets: **80 compiles** (`search.tsv`).

- `minimal-search.cbl`: HEAD gives CBL-84 **13:29**, naming **QQ at 12:28**. BASE compiles with the same default SHA-256 recorded in r5, `8d4935faa29ae0902a4f61360e746a0ddd605f636056dc1c275be52b91de2412`.
- Actual r11: HEAD gives CBL-84 **22:29**, naming **K at 21:28**. BASE compiles.
- Indexed r11 with `k`: BASE gives CBL-83; HEAD gives CBL-84, restoring r4's existing case-mismatch precedence.
- Indexed unrelated `z`: BASE and HEAD keep CBL-83 **22:29**, with the same complete message. Unrelated non-indexed r11 keeps its CBL-67 comparison refusal.

The entire `check_cbl84_varying` function and `t_r11_case_rebind_lower_refuses` test region are text-identical to r4 (`885d72cc2`). The restored test checks an exact CBL-84 diagnostic line, including position and declared site, at O0..O3 (`test/reg_CBL67_binder_select_data.ml:1581-1627,1688-1700`). The SEARCH and CBL-67 focused suites pass. R5-B2 is fixed within the specified scope.

## 4. All r4 and r5 probe sources, compared with recorded r5 HEAD

- **51 r4 sources, 204 compiles**: every root-level `.cbl`, every `probes/*.cbl`, plus controller inline-shadow. This includes the four supplementary root sources outside the old 47-source glob. BASE/HEAD, default/b0. All **46 both-successful pairs** are byte-identical. Every HEAD result matches its recorded r5 HEAD outcome.
- **56 r5 sources, 224 compiles**: all sources in `final-probes/`, `validated/`, `search/`, and `probes/`. BASE/HEAD, default/b0. All **28 both-successful pairs** are byte-identical. Compared with r5 HEAD, exactly **26 HEAD observations** change: **20** for R5-B1 exit-reference fixes (including duplicate/earlier probe forms), **6** for the three SEARCH revert forms. No other outcomes change.
- Exact self/mutual recursion still reaches the **12-second per-compile bound** on both compilers. These timeouts match the earlier review and remain inconclusive downstream compilation evidence. Case-mismatch cycle probes still reach located CBL-84. Original malformed setup probes retain their setup errors and are not counted as successful scope evidence.

Evidence: `r4-rerun.tsv`, `r5-rerun.tsv`, `r4-rerun-comparison.json`, `r5-strict-comparison.json`, source-qualified compiler outputs in `out/`. Comparison used the prior review's recorded hashes/full diagnostics, with only the source-path prefix normalized for diagnostics; the strict r5 comparison maps each original source directory separately. No r5 executable was rebuilt for this comparison.

The new blockers are outside those older probe sets; unchanged older outcomes do not qualify the new exit model.

## 5. Fresh sweep and byte identity spot check

Counted `T/namecase/r6/sweep.tsv`: **814 rows, 674 SAME-OK / 140 SAME-FAIL / 0 DIFF**. Read its driver and independently recompiled **22 tracked sources** with both compilers: **18 SAME-OK / 4 SAME-FAIL / 0 DIFF**, comparing successful stdout bytes and failing exit/stdout/complete stderr (`spot.tsv`, `spot.log`). Every invocation supplied `-I copybooks`, including:

- `test/contracts/blockchain_types_test.cabol`
- `test/contracts/test_copy_suppressing.cabol`
- `test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol`

The other samples span examples, corpus translations, family packages, theorem fixtures, BLS and source-map fixtures. Verified tracked `.cbl/.cabol/.cabal` bytes are unchanged from BASE. This corroborates the supplied sweep; it does not rerun all 814 files or cover the synthetic exact-program regression in R6-B2.

## 6. Build, focused tests and remaining limits

Commands completed successfully:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install \
  test/reg_CBL84_case_sensitive_names.exe test/reg_CBL37_binder_scope.exe \
  test/reg_CBL67_binder_select_data.exe test/reg_search_indexed.exe \
  test/cps/test_located_cps.exe
git diff f1ae8b541 5baa571b4 --check
```

Ran the five executables directly, each under `timeout 300`, with `-runner sequential`, `CABOL_REVIEW_CLI` set to the actual candidate, and the specified pluc directory first on PATH. Temporary files, OUnit logs and caches were redirected under this review directory:

| Suite | Result |
| --- | --- |
| reg_CBL84_case_sensitive_names | 200/200 |
| reg_CBL37_binder_scope | 20/20 |
| reg_CBL67_binder_select_data | 85/85 |
| reg_search_indexed | 34/34 |
| test/cps/test_located_cps | 45/45 |

Logs: `build.log`, `build-tests.log`, `suites.tsv`, individual suite logs. Read the author's remaining reported focused-suite, golden, example-source-map and register checks as supplied evidence; did not independently rerun those broader gates while the host's full gate was running. No additional blocker was found in the SEARCH revert or new assertion implementations. The incomplete exit model and demonstrated exact-program refusal prevent acceptance despite the passing suites.

All explicit UPLC execution used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. All direct probe compiles were bounded (normally 12 seconds; sweep spot checks 90 seconds). No code/test fix, full dune test, push, stash operation, commit, golden regeneration or publication was performed. No environment variables were printed. The worktree remains clean; review artifacts are confined to the authorized scratch directory.

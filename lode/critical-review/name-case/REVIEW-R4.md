Reviewer: codex gpt-6.1-sol, lane 69 review r4 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The original R3-B1 probes now pass, including their exact byte/value controls. Two blocking cases remain: an exact match from one call site masks a case mismatch at another, and inherited binder metadata rejects a paragraph's separate, exactly used local counter at its introduction.

Candidate: `family/name-case-20261111`, HEAD `ecabde3a3e26d210f34b2d974c95283acd13358b`; BASE `af229f683`. Reviewed `git diff f1e61a3ed ecabde3a3 -- src test`, excluding the main-side changes introduced by merge `4c092824e`; the lane-only changes are also isolated by `git diff 4c092824e ecabde3a3 -- src test`. Read the three prior reviews, round-3 probes, round-4 order and author report. The header uses the environment's local date and preserves the requested substitution-decision date.

Evidence paths below are relative to `T/namecase/review-r4/`. Product source and tracked tests were not edited.

# BLOCKING findings

## R4-B1. An exact binder at one PERFORM site suppresses a mismatch at another site

Changed code: `src/cps/transform_expr.ml:4690-4696` unions direct call-site binders, and `:4725-4735` checks the paragraph with that flattened union. `refuse_cbl84_unknown_binder`, at `:1984-1996`, returns immediately if **any** exact spelling exists in the list. The union loses which binders coexist at each call site. Thus the `QQ` from the first loop exempts the `QQ` reference executed under the second loop's `qq` binding.

Minimal program, `minimal-write.cbl`:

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
           IF 1 = 1
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           PERFORM P
           END-PERFORM
           END-IF.
           IF 1 = 1
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           PERFORM P
           END-PERFORM
           END-IF.
           GOBACK RETURNING L.
       P.
           MOVE 1 TO QQ.
       END CONTRACT AFTER-PARA.
```

The second loop binds `qq` at **17:28**. P's destination at **23:22** is a case-only mismatch on that call path. The IF bodies keep the two loop scopes separate; neither counter introduction is itself a reference to the other loop's counter.

| Probe | BASE | HEAD |
| --- | --- | --- |
| `minimal-write`, default | exit 0, silently compiles | exit 0, same UPLC SHA-256 `f09c180b342567a8507383e61b84514d4cc047883725454ed655f7762f53c4a1` |
| `minimal-write`, budget 0 | exit 1, unlocated BE-CPS-WF for QQ | identical unlocated error |
| `minimal-read`, default and budget 0 | exit 1, unlocated BE-CPS-WF for QQ | identical unlocated error |

`minimal-read.cbl` replaces only line 23 with `COMPUTE L = L + QQ.`; its bad read is **23:28**. Complete error:

```text
error: [BE-CPS-WF] Free variable in CPS (compiler bug): QQ
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

The requirement is a located CBL-84 at that reference naming `qq` and 17:28. This remains blocking even though BASE also has the defect: eliminating silent case-only compilation and unlocated case-only failures is the lane's explicit contract.

This also reproduces with two separate MATCHING arms binding `amt` and `AMT`, both performing P, whose body reads `amt`: `minimal-match-read.cbl` gives the same unlocated free-variable error on both revisions and budgets. The full SPENDING counter variants are `probes/two-loops-{same,read}.cbl`; the same defect is not limited to the smaller R1 preamble above. In contrast, changing both loops to bind `QQ` (`minimal-exact.cbl`) compiles byte-identically on BASE/HEAD at both budgets. A paragraph reading only exact WS `L` from the different-case loops also compiles identically (`two-loops-independent.cbl`).

Evidence: `extras.tsv`, `controls.tsv`, `results-2.tsv`, emitted UPLC. The correction must preserve call-site distinctions sufficiently that an exact match at one site cannot pardon a mismatch at a different site; these are not simultaneously live co-binders.

## R4-B2. The recheck mistakes a separate local counter introduction for a reference to the caller's counter

Changed code: `src/cps/transform_expr.ml:4728-4735` prepends the caller's metadata and reruns the whole paragraph. At `:4440-4441` that walk checks the VARYING name against the **outer** context before installing the counter's own binding at `:4450-4457`. An undeclared local counter `qq` is consequently rejected against inherited `QQ`, even though every actual use exactly matches its own counter binding.

Minimal program, `minimal-shadow-counter.cbl`:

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
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           PERFORM P
           END-PERFORM
           GOBACK RETURNING L.
       P.
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           COMPUTE L = L + qq
           END-PERFORM.
       END CONTRACT AFTER-PARA.
```

| Revision | Default | Budget 0 |
| --- | --- | --- |
| BASE | exit 0; evaluates to integer **18** | exit 0; evaluates to integer **18** |
| HEAD | exit 1, CBL-84 at **16:28** | same refusal |

HEAD's message is `qq is not declared; did you mean QQ (declared at 11:28)? Names are case-sensitive.` BASE's UPLC SHA-256 is `eb91b995754c7a03a1e69aac90c4d6bdc361baf765b6df0c2bc390e2cf0ce40f` at both budgets. Evaluation used the prescribed absolute pluc path with `--arg '(con unit ())'` (the R1 context argument is unused).

This program has separate outer `QQ` and inner `qq` iteration bindings, each used exactly; the diagnostic points at the new inner binding, not at a misspelled use. There is no DATA declaration for either counter, and this is not a pair of conflicting DATA declarations in the CBL-61/CBL-77 ambiguity class. BASE's emitted lambdas and value 18 establish that it actually runs the two distinct counters. Refusing this exact-spelling program breaks the byte-identity requirement. The SPENDING twin `probes/shadow-counter.cbl` also newly refuses, so the result is not peculiar to R1.

Evidence: `shadow-counter.tsv`, `shadow-counter-evidence.txt`, `minimal-shadow-counter.*.base.uplc`, `results-2.tsv`.

# Nonblocking notes

1. The author's `T/namecase/r4/sweep.tsv` still contains **671 SAME-OK / 143 SAME-FAIL**, not 674/140. `sweep-note.txt` separately documents the three COPY recompilations that produce the corrected **674/140/0** total. The corrected total is consistent with my spot checks; the TSV should be reconciled before being described as the corrected sweep itself.
2. The two comment repairs at `src/cps/transform_v3_helpers.ml:1483-1490` and `src/cps/transform.ml:8305-8309` accurately describe exact source/CPS spelling and the empty production `vars` fallback. They change no executable code. No other blocker was found in the lane-only diff.
3. The new refusal cells at `test/reg_CBL84_case_sensitive_names.ml:989-1014` compare the complete diagnostic string, including CBL-84, message, reference position and binder site. Source offsets are computed from independent source needles. The 24 exact twins assert successful compilation; four additional cells assert read values 6/12. They do not independently assert BASE byte identity, which is supplied by the external comparisons. They miss the conflicting-call-site and local-counter-introduction cases above.

# What I verified

## 1. Original R3-B1: fixed on all requested paths

Reran all eight `counter-called-*` / `called-write-*` sources from `review-r3/extra`, copied unchanged into `probes/`, against BASE and HEAD, at default and `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`.

| Case-only reference | HEAD position, both budgets | Named binding |
| --- | --- | --- |
| counter read, pasted | 26:28 | QQ at 21:28 |
| counter read, shared | 27:28 | QQ at 21:28 |
| counter write, pasted | 26:23 | QQ at 21:28 |
| counter write, shared | 27:23 | QQ at 21:28 |

Every refusal is the exact located CBL-84 message. BASE reads give unlocated BE-CPS-WF; BASE writes compile. All **eight** exact BASE/HEAD route/budget comparisons produce byte-identical UPLC. All **16** exact executions succeed: reads return 6 pasted / 12 shared; writes return 0, identical to BASE. Evidence: `results-2.tsv`, `out/`, `eval.tsv`, `probes.py`, `extras.py`.

## 2. Coverage beyond the original probes

The original and generated probe set contains 41 sources, compiled at both budgets with both compilers (164 individual compiles, 82 BASE/HEAD comparisons). Independently generated coverage includes the following. Single-binder mismatches all give located CBL-84 on HEAD, naming the corresponding binder/site:

- THRU with the bad read in the middle paragraph of P THRU R (`thru-bad`, 28:28).
- Three-level nested calls MAIN -> P -> Q -> R (`nested-bad`, 30:28).
- P performed both outside and inside the loop (`both-sites-bad`, 27:28).
- Direct recursion and mutual P/Q cycles (`self-cycle-bad`, 27:28; `mutual-cycle-bad`, 29:28). These reach the CBL-84 recheck, establishing termination of the new fixpoint on cycles. Exact cycle compiles exceed the 35-second per-compile bound on both BASE and HEAD; their downstream compilation is inconclusive, not a new regression or a successful runtime check.
- MAP key **and value** binders (`map-key-bad` / `map-value-bad`, 26:15; sites 21:28 / 21:31), and MATCHING / WHEN CONSTR (`match-bad`, 28:24, amt at 21:12).
- Inline TIMES (`times-bad`, 28:28), paragraph TIMES (`para-times-bad`, 26:28), inline UNTIL (`until-bad`, 28:28), and WITH TEST AFTER VARYING (`test-after-bad`, 26:28).

Successful exact twins preserve BASE UPLC bytes. `both-sites-exact` has the same unlocated out-of-scope QQ failure on BASE and HEAD because its outside call has no QQ binding; it is not claimed as an accepted exact control. GO TO is unsupported: `go-to.cbl` produces the same located syntax rejection on BASE and HEAD, with `GO TO is not supported: use PERFORM / EVALUATE instead of jumps` (`src/parser/syntax_helper.ml:274-277`).

Evidence: `probes.py`, `probes/`, `results-2.tsv`, `out/`. R4-B1 is the exception when different call sites carry different-case binders.

## 3. False-refusal and scope checks

R4-B2 is the new false refusal. Additional comparisons, each at both budgets:

| Probe | BASE | HEAD |
| --- | --- | --- |
| WS `qq`, caller VARYING `QQ`, P reads exact WS `qq` (`ws-homonym`) | compiles | CBL-84 at **counter operand** 22:28, naming WS qq at 10:11 |
| Same program with exact WS/counter `qq` (`ws-homonym-exact`) | compiles | byte-identical success |
| Caller K, P introduces MAP k/v and uses exact k (`shadow-map`) | compiles | byte-identical success |
| Caller AMT, P introduces MATCHING amt and reads exact amt (`shadow-pattern-samefold`) | compiles | byte-identical success |
| QQ bound only in a completed MATCHING arm, followed by a call to P writing unrelated qq (`out-of-scope`) | compiles | byte-identical success |
| Two separately scoped QQ/qq loops, P reads only exact WS L (`two-loops-independent`) | compiles | byte-identical success |

The WS homonym case is **not** CBL-61/77: there is only one DATA declaration. Its refusal occurs before call-site union processing, at the case-variant VARYING storage operand, and is the same class as the explicitly approved round-3 alias-K re-pins. It is not evidence that P's exact WS read is newly refused by the union. In contrast, R4-B2 has no such storage declaration and introduces a separate flow-local counter.

Evidence: `results-2.tsv`, `extras.tsv`, `controls.tsv`, `shadow-counter.tsv`.

## 4. Byte compatibility and determinism

Independently reran a deterministic sample of **20 tracked sources**, including all three COPY corrections compiled with `-I <worktree>/copybooks`: **17 SAME-OK with identical SHA-256 / 3 SAME-FAIL with byte-identical complete stderr / 0 DIFF**. The sample includes examples, idiomatic corpus translations, language-family package sources, theorem fixtures, loop/map sources and golden source-map fixtures. Evidence: `spot.py`, `spot.tsv`, `spot-out/`. This spot check corroborates the corrected sweep; it does not repeat all 814 files or invalidate the new synthetic counterexample.

Repeated the same diagnostic compile eight times, alternating default and budget 0, with two candidate binder spellings/sites and a `qQ` reference matching neither exactly. Complete stderr is byte-identical every time; it deterministically names QQ from the first source-order site. Evidence: `determinism.cbl`, `determinism.log`, `extras.log`.

## 5. Build, focused suites and limits

HEAD and detached BASE builds both succeeded under timeout 900:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build --root "$R/base-wt" -j 1 @install
```

The requested direct worktree command was blocked because shared repository metadata lives outside the writable roots. As in round 3, I created a shared bare mirror under `review-r4/base.git`, then ran `git --git-dir="$R/base.git" worktree add --detach "$R/base-wt" af229f683`. The BASE worktree was removed after verification; build evidence remains in `build-base.log`. No approval escalation was attempted.

Built four focused executables together under timeout 900, DUNE_CACHE disabled and `-j 1`, then ran each directly with `-runner sequential`, timeout 300, and OUnit/TMPDIR files under this review directory:

| Suite | Result |
| --- | --- |
| reg_CBL84_case_sensitive_names | 162/162 |
| reg_CBL58_perform_occurs_capture | 47/47 |
| reg_CBL77_ambiguous_names | 134/134 |
| test/cps/test_located_cps | 45/45 |

The first CBL-77 invocation omitted its required CLI setting; a retry omitted pluc on PATH. Both failed closed as setup errors. The final invocation configured the actual HEAD CLI and pinned pluc and passed 134/134 (`cbl77-final.log`); those earlier setup runs are not product failures. All actual evaluation used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (directly, or as the first PATH entry for suites). `git diff 4c092824e ecabde3a3 --check` passed.

No full dune test, source fix, push, stash operation, commit, or Midnight product-runtime qualification was performed. Midnight isolation is supported here by the unchanged Cardano-only checker gate and the passing CBL-84 suite's Midnight twin cells, not by a new Midnight deployment claim.

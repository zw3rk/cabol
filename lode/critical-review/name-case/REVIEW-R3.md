Reviewer: codex gpt-6.1-sol, lane 69 review r3 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

# Verdict: REVISE

The original round-2 B1 re-pins and B2 USING-clause fix pass. The original B3 after-loop probes also pass. However, flow-local case mismatches still escape CBL-84 across a PERFORM call: a read crashes unlocated, and a write compiles silently. This violates the owner's explicit acceptance condition. The exact-only lookup_var change has no observed production regression; its context table is empty throughout the current production pipeline.

Review candidate: family/name-case-20261111, HEAD 9bd58d51cdd213c178910eaa34d99ba8373bd7f5. Comparison BASE: af229f683. Also inspected git diff 56faa61a3 9bd58d51c, including the merge of c81482db2 at 03cfbeb6d. The date above is the review environment's local date (America/Denver); the substitution decision date is reproduced as requested.

All evidence paths below are relative to this review directory, T/namecase/review-r3, unless explicitly identified as repository paths. No product code or tracked tests were edited.

# BLOCKING

## R3-B1. A performed paragraph loses the caller's flow-local binder context

Code: src/cps/transform_expr.ml:4379-4383 checks only the PERFORM target spelling; it does not check the called body with the active binder context. The paragraph walk at :4595-4598 starts each paragraph with the original ctx. Therefore a counter installed at :4394-4403 is absent while checking a paragraph executed inside that loop. The new after_stmt/escaping_binders machinery (:4132-4171) does not close this boundary either. Relevant changed location: src/cps/transform_expr.ml:4595.

Minimal read reproducer, extra/counter-called-pasted-lower.cbl:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. AFTER-PARA.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX.
             10 FILLER PIC X.
          05 RDM.
             10 FILLER PIC X.
          05 SCRIPT-INFO.
             10 DATUM.
                15 N PIC 9.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           PERFORM P
           END-PERFORM.
           GOBACK RETURNING L.
       P.
           COMPUTE L = L + qq.
       END CONTRACT AFTER-PARA.
```

Here QQ is bound at 21:28; the bad reference is 26:28. The shared twin adds a second PERFORM P in the loop (reference then 27:28). These are references inside an executing loop's binder scope, not an assumption about whether a binder should escape END-PERFORM.

| Program / route | BASE, default and budget 0 | HEAD, default and budget 0 |
| --- | --- | --- |
| counter-called-pasted-lower | exit 1, unlocated BE-CPS-WF for qq | identical unlocated BE-CPS-WF |
| counter-called-shared-lower | exit 1, unlocated BE-CPS-WF for qq | identical unlocated BE-CPS-WF |
| counter-called-pasted-exact (QQ) | compiles, evaluates to integer 6 | byte-identical UPLC, integer 6 |
| counter-called-shared-exact (QQ) | compiles, evaluates to integer 12 | byte-identical UPLC, integer 12 |

Actual complete read diagnostic, on every mismatched route/budget:

```text
error: [BE-CPS-WF] Free variable in CPS (compiler bug): qq
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

It must instead be a located CBL-84 at the qq reference naming QQ and 21:28. The exact controls were compiled and evaluated on both revisions through the public CLI and the required pinned pluc; their values establish that the counter really is available in P. Evidence: extra.tsv, extra-out/{11,12,13,14}.*, counter-values.txt, context-arg.txt.

The same minimal program with P's statement replaced by `MOVE QQ TO qq.` is a silent acceptance, not merely a diagnostic problem: extra/called-write-{pasted,shared}-lower.cbl. The bad destination is 26:23 (27:23 shared), naming the same QQ binding at 21:28. BASE and HEAD both exit 0 at default and budget 0 on both routes, with byte-identical BASE/HEAD UPLC for each cell. Exact-destination twins also compile. Evidence: called-write.tsv and called-write-*.uplc.

This is pre-existing on BASE, but BLOCKING for this lane's explicit requirement that every case-only reference to a flow-local binder produce the located CBL-84, with no silent compile or unlocated CPS crash. Removing lookup_var's fallback cannot fix it: ctx.vars is empty, and no binder-site metadata reaches P's checks. Acceptance needs the called-paragraph read/write cells to refuse with the exact located CBL-84 while preserving the exact controls and their values.

# Nonblocking notes

1. Stale descriptions remain at src/cps/transform_v3_helpers.ml:1483-1485 and src/cps/transform.ml:8305-8309: they describe source-level case-insensitivity and lookup_var mapping every spelling to the declared binder. That is no longer the contract, and the production ctx.vars table is empty. test/reg_WOB_semantics.ml:234-247 also retains a synthetic-context case-insensitive lookup expectation; it has no test/dune stanza, so it is not a failing registered suite.
2. The existing exact-name after-loop behavior remains outside this decision. For example map3_after_loop_exact.pasted compiles identically, while its shared twin has the same unlocated k failure on BASE and HEAD. The pre-existing issue is recorded in lode/DEBT.md under DEBT-NAMECASE-R3-AFTER-LOOP-SCOPE. The direct case-variant twins now correctly refuse CBL-84. Exploratory nested/out-of-scope exact failures are not counted as separate lane regressions here.
3. Midnight product execution was not qualified: its default public compile route reports the same runtime-environment-unavailable failure on both revisions for the valid smoke programs. An additional optional experimental-direct-handoff BASE smoke exceeded its 60-second bound and was not used as correctness evidence. The Cardano gate, unchanged Midnight validation code, CLI refusal comparisons, and Midnight IR twin cells are the evidence for target isolation below.

# What I verified

## 1. Round-2 B1-B3 and the four route/budget combinations

Recompiled all 344 sources in review-r2/probes and review-r2/probes4 with both revisions at the default budget and CABOL_DEBUG_PERFORM_CALL_BUDGET=0: 688 comparisons of the original probes. Evidence: probes.tsv (original rows identified by /review-r2/), probes-out/, compare.py. There were 166 byte-identical successful comparisons; 426 HEAD CBL-84 refusals; all 135 BASE-success-to-HEAD-refusal cases were CBL-84. No successful original exact control changed UPLC.

The specific round-2 blockers now give:

| Probe | HEAD reference location | Named declaration/binding |
| --- | --- | --- |
| using2_lower_clause.full / using3_lower_clause.full | 22:33 | SCRIPT-CONTEXT at 11:11 |
| map3_after_loop_upper.pasted | 23:17 | k at 22:28 |
| map3_after_loop_upper.shared | 27:17 | k at 26:28 |
| pv3_undecl_after_lower.pasted | 44:28 | QQ at 41:28 |
| pv3_undecl_after_lower.shared | 48:28 | QQ at 45:28 |

Each row gives, at both budgets, `<file>:<line>:<col>: error: [CBL-84] <reference> is not declared; did you mean <spelling> (declared at <site>)? Names are case-sensitive.`

For B1 I additionally reproduced both alias-K counter forms, with pasted and twice-performed bodies, at both budgets (repin-probes.tsv). SEARCH VARYING k is 16:29 pasted / 20:29 shared; PERFORM VARYING k is 16:28 / 20:28. Both name K at 10:11 with the exact message `k is not declared; did you mean K (declared at 10:11)? Names are case-sensitive.` BASE compiles every mismatch; HEAD refuses every mismatch. All exact K controls compile with byte-identical BASE/HEAD UPLC.

USING-clause pasted/shared CLI twins, exact controls, and undeclared controls were also run at both budgets (extra.tsv, using-* sources). The original B1-B3 cases pass; R3-B1 above is the remaining failure of the broader requirement.

## 2. lookup_var caller audit and tracked-source compatibility

Searched all src/ and test/ occurrences, including qualified calls and context record construction/updates. There are eleven production call sites of Transform_context.lookup_var:

| File:line | Input and generated-name analysis |
| --- | --- |
| src/cps/transform_expr.ml:10302, :10305, :10308, :10314 | SELECT, WS, unknown, and defensive identifier fallbacks. This seam also receives generated accumulator-initialization reads (transform_perform.ml:3188), REDEFINES base-field reads, and 88-parent plumbing. The latter retain the declaration/storage spelling; fresh overrides resolve before this helper. |
| src/cps/transform_perform.ml:3339 | The authored PERFORM VARYING counter. TIMES/fixpoint temporaries are fresh CPS names constructed directly, not looked up by an altered spelling here. |
| src/cps/transform_validate.ml:1586, :1659, :1760, :1931, :2030 | INSPECT tally counter, scalar needles/policy identifier, and replacing target. These are AST names, not synthesized case-normalized aliases. |
| src/cps/transform_v3_helpers.ml:2226 | with_iter_list's final fallback for its target name. FIELD-INDEX/hierarchical LINKAGE handling occurs before it; generated traversal temporaries are passed directly to CPS constructors. |

The key invariant is stronger than a collection of spot probes: production sets ctx.vars only to [] in src/cps/transform_context.ml:585. transform_data_division (transform.ml:8327 onward) inherits that table, and no production record update populates it. The field is immutable. Thus lookup_var returns id unchanged on both BASE and HEAD for every production call, including compiler-generated names. Its new exact comparator cannot change current public compilation by itself. The only nonempty Transform_context.vars construction found is the synthetic, unregistered test noted above.

Checked the specific risks: COPY/REPLACING preserves expanded spellings and exact copybook controls are byte-identical; implicit <table>_IDX names come from the same table-name concatenation and are passed/bound directly or through exact overrides; ScriptInfo identity names use their canonical preamble spelling and the unchanged purpose gate; fresh internal names have no case-insensitive alias table dependency. Keyword parsing/folding is separate and unchanged. Midnight's own backend does not call this CPS helper. The unrelated UPLC codegen_textual.Env.lookup_var is already exact and is unchanged.

Compiled all 814 tracked .cbl/.cabol/.cabal sources from the current tree with BASE and HEAD at the default budget: 253 examples, 456 test sources, 104 lode sources, and the comparison source. No tracked source file in that set differs between the two revisions (`git diff --name-only af229f683 9bd58d51c -- '*.cbl' '*.cabol' '*.cabal'` is empty), so both compilers received the same program bytes. The selection includes test/contracts, fixtures, all tracked corpus idiomatic translations, language-family packages, and critical-review probes; it does not repeat the earlier sweeps' directory exclusions.

Results: **674 SAME-OK with byte-identical UPLC; 140 SAME-FAIL with identical exit codes and byte-identical complete stderr; zero new refusals, acceptances, UPLC differences, or timeouts.** Every successful cell has an actual UPLC file and a 64-digit SHA-256 on both sides. The 140 failures comprise 113 non-Midnight failures plus all 27 Midnight sources (19 exit 4, 8 exit 2). The new exact-spelling false-refusal/crash exception list is **empty**; there are no file:line exceptions to report. CU-229 completed on both revisions with matching UPLC under its 900-second bound. Other individual compiles had a 300-second bound. No tracked source produced CBL-84.

Evidence: tracked.txt, sweep.tsv, sweep-out/, sweep-summary.json, sweep.log, compare.py. The original review probes also provide 166 successful BASE/HEAD comparisons at default/budget 0 with identical UPLC, including exact COPY/REPLACING and binder controls. This is a compile/byte-identity check, not a claim that every corpus program accepts all inputs.

## 3. USING target isolation and undeclared names

Yes, the new check is Cardano-only: src/validation/validator.ml:610-613 returns immediately for MidnightZkirV1. Exact name lookup at :658-663 is followed by the case-only CBL-84 branch; a name with no match in any case still takes the original PURP004 branch at :697-717.

using3_undeclared_clause.full gives byte-identical complete stderr on BASE and HEAD at both budgets:

```text
<file>:22:8: error: [PURP004] PROCEDURE DIVISION USING ZZZ-CTX names no LINKAGE SECTION 01 record (LINKAGE declares: SCRIPT-CONTEXT).
```

ENTRY-POINT USING remains under validate_midnight_entry_points, validator.ml:460-488: membership and duplicate detection still uppercase the names; this function was not changed. Separate Midnight CLI probes changed only ENTRY-POINT USING START-VALUE to start-value, or added PROCEDURE DIVISION USING run-inputs with an exact RUN-INPUTS declaration. Both revisions pass the semantic validation and reach the same MIDNIGHT-PRODUCT-ENVIRONMENT exit 4, with byte-identical complete stderr. Replacing the entry argument with ZZZ-VALUE still gives the same TARGET014 at 19:1 on both. Evidence: midnight-probes/{entry-exact,entry-lower,entry-undeclared,proc-lower}.*. The CBL84 suite's Midnight exact/case-variant IR cells also pass. No claim of a completed Midnight product artifact is made from an environment failure.

## 4. Re-pins preserve discriminating assertions

Both files change requested behavior: lowercase k is a case-only reference to the WS alias K, not a new unrelated counter under the owner's ruling.

- test/reg_CBL37_binder_scope.ml:220-258 requires BASE success, HEAD failure, and the exact CLI `:line:col: error: [CBL-84] message` for each re-pinned cell at O1 and default/O3. search-lower (:426) pins 16:29 and varying-lower (:488) pins 16:28, both naming K at 10:11. The exact search-upper control remains. Suite: 20/20 passed. Additional four-path CLI reproductions and exact controls are described above.
- test/reg_CBL37_string_digits_parity.ml:2764-2833 and :2961-2976 re-pin precisely five rows: r8-search-case, -delimiter, -return, -unstring, and r8-varying-case. The first four assert CBL-84 at internal 16:28 (CLI 16:29); the last at internal 16:27 (CLI 16:28). The exact message and declared K site (11:11, or 10:11 for return/varying) remain asserted by check_row at :3969 onward. The new invariant exception at :4125-4126 is restricted to the five-name allow-list at :4077. Other successful rows do not acquire a general permission to fail. Suite: 3/3 passed, including the matrix cell runner.

These are legitimate re-pins, not weakened assertions. The small allow-list does not replace the per-row exact diagnostic assertion.

## 5. Remaining diff and checks

Reviewed the production changes in git diff 56faa61a3 9bd58d51c. The parser additions only record existing identifier spans for USING and MAP/FOR EACH binders; no AST or grammar contract is changed. MAP declared-at token positions are covered by CBL67 and CBL84. The merged lane-72 DATA MOVE changes are exercised by reg_CBL85_move_data_to_group (28/28). The changed reg_CBL40_duplicate_name_paths suite also passed 84/84, including its more specific PERFORM-vs-IF source-map attribution assertions and fail-closed reference-compiler resolution. No additional blocking finding beyond R3-B1 was established.

Builds succeeded, DUNE_CACHE=disabled and -j 1, each under timeout 900:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
# BASE uses the same loaded dev shell and a scratch build root:
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build --root "$R/base-wt" -j 1 @install
```

The sandbox refused git worktree metadata under the primary repository's shared .git. I created a bare shared mirror under review-r3/base.git, then used `git --git-dir="$R/base.git" worktree add --detach "$R/base-wt" af229f683`. This kept all metadata and scratch writes under the authorized review directory. The detached BASE worktree was removed with `git --git-dir="$R/base.git" worktree remove --force "$R/base-wt"` after the comparisons; its build log and comparison artifacts remain.

Focused executables were built together with `dune build -j 1` under timeout 900, then invoked directly, sequentially, each under timeout 1800. CABOL_REVIEW_CLI named the actual HEAD CLI; the historical binder-scope reference came from the configured pinned cache. TMPDIR, OUnit logs, and OUnit caches were directed into this review directory. pluc on PATH was explicitly pinned to /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc; all direct evaluator invocations used that absolute path.

| Executable | Result |
| --- | --- |
| reg_CBL84_case_sensitive_names | 110/110 |
| reg_CBL37_binder_scope | 20/20 |
| reg_CBL37_string_digits_parity | 3/3 |
| reg_CBL57_linkage_readonly | 33/33 |
| reg_CBL57_r2_probes | 25/25 |
| reg_CBL58_perform_occurs_capture | 47/47 |
| reg_CBL61_ws_linkage_clash | 61/61 |
| reg_CBL67_binder_select_data | 85/85 |
| reg_CBL77_ambiguous_names | 134/134 |
| reg_search_indexed | 34/34 |
| reg_WOB_occurs_index | 25/25 |
| reg_CBL85_move_data_to_group | 28/28 |
| test/cps/test_located_cps | 45/45 |
| reg_CBL40_duplicate_name_paths (separate final check) | 84/84 |

The separate CBL40 target was built under timeout 900 and run directly under timeout 300 with the same CLI/evaluator and scratch-directory settings. Evidence: build-head.log, build-base.log, build-tests.log, suites.sh, suites.tsv, per-suite logs, build-cbl40.log, cbl40.log. `make test-register-numbers` passed its 34 unit tests and found no register collisions (register.log). No full dune test, push, stash operation, source fix, or attribution commit was performed.

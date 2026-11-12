Reviewer: codex gpt-6.1-sol, lane 69 review r8 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

The original R7-B1..B5 minimal witnesses now pass their requested diagnostics. The round-8 implementation still loses per-binding and per-use provenance outside those witnesses. New probes establish an exact BASE-accepted program refused by HEAD, surviving unlocated/silent mismatches across sibling paragraphs, and a shared SEARCH naming the wrong binding. An existing strict-judge pin also accepts a diagnostic pointing into an unrelated exact loop guard. LENGTH OF still points at LENGTH instead of the identifier operand.

Reviewed HEAD `5264f628271d9db24624a4393eae0899bc9cec23`, branch `family/name-case-20261111`, all seven files in `git diff 2cb1f990b 5264f6282`, against the supplied clean `af229f683` executable. Read REVIEW-R7, earlier reviews/probes, the r8 order, report, driver, judge, two-compilation harness and sweep evidence. No product source or tracked test was edited. All new evidence below is relative to `T/namecase/review-r8/`; historical inputs retain their existing paths.

# BLOCKING findings

## R8-B1. An exact SCRIPT-PARAMETERS program is refused at a new, unused pattern binding

Minimal program, `focused/param-pattern-exact.cbl`:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       SCRIPT-PARAMETERS SECTION.
       05 qq USAGE DATA.
       WORKING-STORAGE SECTION.
       01 L PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           EVALUATE MATCHING qq
           WHEN CONSTR 0 (QQ)
           MOVE 1 TO L
           WHEN OTHER CONTINUE
           END-EVALUATE.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

The only value reference is **qq at 13:30**, exactly naming the parameter at **8:11**. **QQ at 14:27** is the new pattern binding, not a misspelled reference to qq. It is unused. There is no PERFORM VARYING here and no declared-counter-reference exception to apply.

- **BASE:** exit 0 at default/O0/O1/O3 and both budgets. The emitted curried audit form, applied with parameter `Constr 0 [I 4]` and unit context using the specified pluc, returns **1**.
- **HEAD:** exit 1 in all eight cells, `14:27: error: [CBL-84] QQ is not declared; did you mean qq (declared at 8:11)? Names are case-sensitive.`
- Renaming only the unused pattern binding to **RR**, `focused/param-pattern-control.cbl`, makes HEAD accept. At every corresponding level/budget its bytes equal BASE's original QQ program. BASE original and both compilers' RR control give **24/24 successful executions returning 1**.

The rejection is before the post-splice check: `src/cps/transform.ml:7745-7752` checks the pattern binding with `check_plain_write_target`; `src/cps/transform_expr.ml:4420-4422` invokes the bare-reference check, whose SCRIPT-PARAMETERS branch at **2746-2747** refuses the case difference. The existing pattern-shadow exemption at **2739-2741** handles WS/REDEFINES, but does not protect this new binding from the SCRIPT-PARAMETERS branch.

This is newly exposed review evidence, not a claim that this static path was introduced in the round-8 diff. It violates the lane's exact-program compatibility requirement. Retaining static checks does not justify applying a reference check to an independent binding introduction.

Evidence: `param-pattern.tsv`, `param-eval.tsv`, sources and `out/param__*`. The baseline CLI emits its normal declared-unvalued parameter warning; the value check explicitly supplies the parameter to the real emitted program. No deployment claim is made.

## R8-B2. Multiple same-spelling paragraph installations still make valid mismatches disappear

Minimal program, `focused/sibling-read-bad.cbl`:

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
           PERFORM R.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM.
       R.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           ADD 1 TO L
           END-PERFORM.
           COMPUTE L = L + qq.
       END CONTRACT AFTER-PARA.
```

The read **qq at 22:28** is under R's own **QQ at 19:28**. P's QQ at 15:28 is a different installation. The exact control changes only the read to QQ.

| Program | BASE | HEAD |
| --- | --- | --- |
| Bad read | exit 1, unlocated BE-CPS-WF for qq | same unlocated BE-CPS-WF |
| Exact read | exit 0 | exit 0, byte-identical to BASE; value **10** |
| Bad write replacing the read with `MOVE 1 TO qq.` | exit 0 | exit 0, identical bytes: missing refusal |
| Bad SEARCH after R's loop | exit 0 | exit 0, identical bytes: retained refusal missing |

The read and exact-control results hold at all four levels and both budgets. The write and SEARCH variants in `focused/` have an extra T declaration, so their operand/binding line numbers are shifted by one; they also reproduce at all four levels/budgets. The exact read returns 10 in all sixteen BASE/HEAD executions: P and R each add 3, then R's retained counter contributes 4.

A discriminating variant changes only R's bound to `UNTIL QQ > 1`: BASE and HEAD exact controls return **6** at both budgets (3 + 1 additions, plus R's exit counter 2), rather than 8 from P's older exit counter 4. The bad read still fails unlocated on both. Thus the binding at the final reference is established at value level, not inferred from equal-valued counters (`sibling-discriminating.tsv`).

The post-splice walk has not retained a reliable installation identity for every scope entry. `install_at` at **src/cps/transform_expr.ml:2099-2103** identifies an installation using spelling plus an enclosing location wrapper. When that does not identify it, **2248-2257** falls back to `resolve_install`. That function still selects installations by **source containment** at **2131-2154**, and at **2158** only permits the non-containing fallback when there is exactly one same-spelling record. A real retained binding can therefore lose its site merely because another installation has the same spelling. The candidate is then dropped at **2457-2459**, rather than refused.

The source-containment fallback expressly prohibited by order rule 2 remains, despite removal of the old function named `fallback_install`. The report's claim that the binding site comes only from its own installation is too strong.

Evidence: `focused.tsv`, `extra.tsv`, `selected-compile.tsv`, `selected-eval.tsv`; named read/write/SEARCH sources.

## R8-B3. The “spliced copy” fallback borrows an exact use from another source reference

Existing witness, unchanged `review-r5/probes/two-nested-chains-bad.cbl`:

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
           PERFORM A
           END-PERFORM
           END-IF.
           IF 1 = 1
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3
           PERFORM B
           END-PERFORM
           END-IF.
           GOBACK RETURNING L.
       A.
           PERFORM C.
       B.
           PERFORM D.
       C.
           PERFORM P.
       D.
           PERFORM P.
       P.
           MOVE 1 TO QQ.
       END CONTRACT AFTER-PARA.
```

The mismatched source reference is the **QQ write at 31:22** in P, reached under **qq at 17:28**. **12:49** is the QQ operand in the *other loop's exact guard*, under QQ at 12:28. It is neither P's destination nor a call-site operand standing for it.

- **BASE default:** silently compiles. **BASE b0:** unlocated BE-CPS-WF for QQ.
- **HEAD default:** CBL-84 at **31:22**, naming qq at 17:28.
- **HEAD b0:** CBL-84 at **12:49**, naming qq at 17:28. The diagnostic associates an exact guard from the first loop with the second loop's binder.
- This split holds at default/O0/O1/O3. The smaller `chains/chain-1-write-bad.cbl` reproduces the same defect with one intervening paragraph per branch.

The fresh public-API recording harness shows, at b0 (operand columns below converted to diagnostic 1-based columns):

| Sequence | Actual recorded emission |
| --- | --- |
| 0 | WRITE QQ at **31:22** |
| 2 | USE QQ at **12:49**, exact first-loop guard |
| 4 | USE qq at **17:49**, exact second-loop guard |
| 5 | ARG QQ, body operand **31:22**, second-loop call |
| 6 | ARG QQ, body operand **31:22**, first-loop call |

The read fallback at **src/cps/transform_expr.ml:2435-2450** does not identify “their reference's” emission: it filters **only by spelling**, then picks the smallest sequence. It can therefore label generated/copied plumbing with a different source reference's exact emission. The analogous write fallback at **2537-2545** also filters only by spelling. Deduplication by spelling and source span at `transform_utils.ml:251-277` is not a unique identity for each lowered occurrence either.

This violates rules 1 and 4's provenance requirements even though the original R7-B5 `order-exact-use-bad` now chooses the correct first error. I do not claim a separately proven new wrong-first-spelling example; the concrete defect here is the false source witness and borrowed ordering key.

The author's `NEW_CBL84_PER_BUDGET` table **pins this incorrect 12:49 result** as PASS-STRICT. The b0 **three-sites** positions at 28:22 and **determinism** at 33:22, by contrast, are actual P destination operands. Different binding choices on their different lowering routes are not automatically location defects. The two-nested-chains cell is specifically wrong because its chosen reference comes from another route.

Evidence: `focused.tsv`, `chains.tsv`, `records-b0.txt`, rebuilt `order.ml/order.exe` and original source.

## R8-B4. Shared SEARCH substitutes the caller's binding for the callee's inner binding

Minimal program, `focused/search-inner-site-bad.cbl`:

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
           END-PERFORM
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           SEARCH T VARYING qq
               AT END CONTINUE
               WHEN T(qq) = 7 CONTINUE
           END-SEARCH
           END-PERFORM.
       END CONTRACT AFTER-PARA.
```

Both loops spell their counter QQ. The SEARCH reference **qq at 19:29** is inside P's own QQ loop, whose binding site is **18:28**, not the caller's 12:28.

- **BASE bad:** exit 0 at both budgets and all four levels.
- **HEAD default:** correct CBL-84 at 19:29 naming QQ at **18:28**.
- **HEAD b0:** CBL-84 at 19:29 naming QQ at **12:28**, the wrong binding.
- The exact twin changes SEARCH VARYING qq and T(qq) to QQ. BASE and HEAD compile it byte-identically at every level/budget.

At **src/cps/transform_expr.ml:2303**, the walk suppresses every SEARCH anchor inside a shared-function body. **src/cps/transform_perform.ml:6206-6210** copies SEARCH references to the caller location, where the walk then resolves them only against the caller's scope. That loses the callee's own dominating inner binding. The copied records in `records-b0.txt` explicitly move the reference at 19:29 to anchors at the two PERFORM sites, 14:12 and 13:12. A source anchor is not a substitute for the binding environment at the actual SEARCH.

This is a per-binding error even though spelling, refusal code and reference position are right. It directly disproves rule 5's “full lowering environment” claim for locally shadowed shared callees.

Evidence: `focused.tsv`, `records-b0.txt`, named exact/bad sources. No successful runtime value is asserted for these SEARCH loops; compile/binding provenance is the reviewed contract.

## R8-B5. LENGTH OF reports the expression keyword instead of the source identifier operand

The existing `review-r7/new/length-of-inline-bad.cbl` contains:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 L PIC 9(3) VALUE 0.
       01 OUT PIC X(20) VALUE "".
       01 ARR PIC 9 OCCURS 5 TIMES.
       01 GRP.
          05 FIELD PIC 9 VALUE 2.
       01 FLAG PIC 9 VALUE 1.
          88 YES-FLAG VALUE 1.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3
           COMPUTE L = LENGTH OF qq
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

The full standalone program is retained unchanged at that historical path and rerun in `focused.tsv`. Its operative lines are 17-19: **qq is at 18:34**; **18:24** is the L of LENGTH.

- **BASE bad:** unlocated BE-CPS-WF for qq.
- **HEAD bad:** CBL-84 at **18:24**, correctly naming QQ at 17:28 but pointing at LENGTH.
- **Exact twin:** replacing qq with QQ compiles BASE/HEAD byte-identically.
- Results repeat at all four levels and both budgets. The paragraph variant similarly reports **22:24**, not its qq token at **22:34**.

`length_operand_loc` at **src/cps/transform_expr.ml:9616-9620** returns `expr.loc`, the complete LENGTH OF expression. The new unresolved-use recording at **10776-10782** reuses it as the name operand's provenance. This helper's older use for other LENGTH diagnostics does not make its expression-start position the identifier token required by order rule 1. The r8 judge's strict table explicitly accepts the expression-start positions.

This finding concerns diagnostic location, not a new successful runtime LENGTH capability: the exact counter control retains BASE's legacy list-length behavior.

# Judge, isolation, determinism and original witnesses

The copied r8 driver/judge were rerun on fresh output, with compiler timeouts reduced from 120 to 12 seconds for cycle probes. All other source/flags/BASE executable match the author. **5,296 compilations / 2,648 BASE-HEAD cells / 388 sources**. Every non-cycle result, diagnostic and successful hash matches the author's final table. There are 48 cycle observations differing only between the shorter timeout and the author's Stack overflow/longer-bound outcome; all 48 of my cycle invocations timed out, and those cells remain inconclusive.

| Copied judge outcome | Cells |
| --- | ---: |
| PASS-STRICT | 262 |
| PASS-CBL84 | 720 |
| PASS-INTENDED | 104 |
| PASS-SAME | 947 |
| PASS-BOTHFAIL | 591 |
| PASS-TIMEOUT | 24 |
| FAIL | 0 |

**The judge is still not strict for every refusal.** `T/namecase/r8/judge.py:444-447` accepts any diagnostic with CBL-84's shape when its twin compiles. `:383-387` similarly accepts merely located CBL text for intended refusals. Those 720 + 104 cells do not compare the complete expected code/message/operand position/binding site. I copied one real condition-para bad/exact cell into `judge-mutation/`, replaced its HEAD diagnostic with `bogus.cbl:999:999: error: [CBL-84] wrong message; declared at 888:888`, and reran the unchanged judge logic: **PASS-CBL84, zero failures**. This is a concrete oracle failure, not a theoretical concern.

The strict tables do compare complete expected text, but include the wrong two-nested-chains and LENGTH positions identified above. BOTHFAIL now does require equal stderr for non-cycle cells; cycle exceptions are explicit and not successful correctness evidence. `minimal-search` is restored as an intended CBL-84 refusal with the exact r7 reference/binding locations.

All original R7 minimal witnesses now pass:

| r7 requirement | Fresh HEAD result, all four levels and both budgets |
| --- | --- |
| B1 two-spellings | qQ at 16:28 → qq at 15:28 |
| B2 original/inline/pasted/shared/exit SEARCH | required refusals restored |
| B3 paragraph/IF-arm/repeated binding sites | correct own sites in original witnesses |
| B4 shared-read | 18:28 → QQ at 12:28, including b0 |
| B4 INSPECT REPLACING/TALLYING | operand tokens at 18:20 / 18:33 |
| B5 order-exact-use | rR at 16:28 → RR at 15:28 |

**order-search's change to 13:29 is correct under rule 4.** Fresh recording tables show the SEARCH mismatch at sequence **2**, followed by the COMPUTE qQ mismatch at sequence **4**, at both budgets. The earlier exact QQ guard at sequence 1 is not a mismatch. R7's 17:28 result should not be retained.

Rebuilt `state-full.exe` against current installed HEAD libraries, using the production parser → transform → Field_analysis → Backend.Compile.compile_from_cps seam. The supplied two-compilation driver rerun against that rebuilt harness gives **20/20 MATCH** across standalone/after-ok/after-fail/after-repeated-fail and accepted controls. Fresh-process determinism gives **52/52 PASS**. Reset of the new SEARCH table is present in `transform_utils.ml:277-292`. No cross-compilation state leak was found; within-compilation provenance remains defective.

Also reran the eight r3 repin probes, the r2 inputs inherited by r3, and the controller's inline-shadow control: `supplement.tsv`, **1,412 compilations / 353 sources**, default and b0. The main historical matrix already contains all current r7 `minimal/` and `new/` sources and r3-r6 driver inputs. Supplemental results are recorded individually, not passed through a filename-only correctness oracle.

# Value checks and exact compatibility

All **947 both-successful historical pairs** preserve BASE UPLC bytes. New focused exact controls for the sibling paragraphs and nested SEARCH likewise preserve bytes. The SCRIPT-PARAMETERS false refusal above is outside the supplied driver's source set.

The complete fresh evaluator rerun yields **592 PASS-EVAL / 0 FAIL**, with **710 SKIP-EVAL** cells. Skipped failed/missing evaluations are not successful value evidence. Authentic V3-context MATCHING evaluations are included, using the existing real-context argument.

Additional explicit value reruns at default/O0/O1/O3, both budgets, both compilers:

| Exact control | Executions | Value |
| --- | ---: | --- |
| two-spellings | 16 | 12 |
| binding-site | 16 | 3 |
| shared-read | 16 | 12 |
| order-exact-use | 16 | **18** |
| search-exit | 16 | 3 |
| wrapper-shadow | 16 | 10 |
| new sibling-read | 16 | **10** |

The unchanged search-inline exact program instead exhausts pluc's 1 GiB arena on both compilers in all sixteen runs. It compiles byte-identically, but does **not** establish a successful integer result. The report's grouped “12, 3, 12” value claim must not be read as those values for order-exact-use/search-inline/search-exit; the actual measurements above are in `selected-eval.tsv`. The new parameter witness/control is separately evaluated with its supplied Data parameter in `param-eval.tsv`.

New WS pattern-shadow/LENGTH and declared INDEXED BY controls preserve BASE bytes where BASE accepts. LINKAGE-binding refusals remain with the inherited write restrictions. No claim of safety for all homonyms follows from the R_unknown filter: the SCRIPT-PARAMETERS introduction counterexample fires earlier, through the static path.

# Sweep and check evidence

Independently reran the **complete 814-file set** against BASE, with `-I <worktree>/copybooks`. Final result: **674 IDENTICAL / 140 BOTHFAIL / 0 DIFF** (`sweep-final.tsv`). Every successful pair's actual emitted UPLC hashes match, and all 140 failures have equal exit codes and byte-identical complete stderr.

The first survey used a 30-second per-compile bound. CU-132 and CU-229 timed out on both sides; these are preserved as inconclusive observations in `r8-sweep.tsv`, not treated as valid BOTHFAIL proof. Sequential 180-second bounded retries compiled both files on both compilers with matching hashes (`sweep-retry.tsv`), completing the final 674/140 result. The supplied r8 sweep independently has that same 674/140 split. Source contents in this extension set have no diff between `af229f683` and HEAD.

The set reconciliation is exact: **799 .cabol files**, plus **15 .cabal files**, and **zero tracked .cbl files**. The 15 additions are two Haskell package descriptions and thirteen cbl57_span fixtures; `sweep-set-diff.txt` lists them. They account for **4 IDENTICAL / 11 BOTHFAIL** in the author's 814-file table, leaving r7's **670 IDENTICAL / 129 BOTHFAIL** on its .cabol-only list. The source set is unchanged against BASE. Checked the full retained stderr artifacts for all 140 supplied BOTHFAIL rows: all are byte-identical, not just equal exit classes.

Build and focused commands:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
git diff --check 2cb1f990b 5264f6282
python3 T/namecase/review-r8/driver.py compile
python3 T/namecase/review-r8/driver.py eval
python3 T/namecase/review-r8/driver.py matching-eval
python3 T/namecase/review-r8/judge.py
python3 T/namecase/review-r8/suites.py
python3 T/namecase/review-r8/twocomp.py
```

Build and diff check pass. The suite driver runs executables sequentially with a 300-second bound, scratch TMPDIR/OUnit outputs, the real HEAD CLI, and the specified pluc on PATH. Results:

| Focused suite | Passed |
| --- | ---: |
| CBL-84 | 278 |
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
| **Total** | **746** |

# Nonblocking notes and limits

The original r7 review's stated suite total was arithmetically wrong. The per-suite counts above are **746**, not the 926 I repeated in an interim update; all listed executions still passed. This correction changes the summary count, not a test result.

The author's golden-UPLC, example source-map and register-number gates were read as supplied evidence, not independently rerun. No full `dune test` was run. No performance or release-readiness claim is made.

All explicit UPLC execution used `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. All fresh compiler/API invocations were bounded; the BASE executable/worktree was not modified. No code fix, commit, push, stash operation, golden regeneration or publication was performed. No environment variables were printed. Tracked worktree status remains clean.

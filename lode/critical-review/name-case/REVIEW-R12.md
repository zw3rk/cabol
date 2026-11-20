Reviewer: codex gpt-6.1-sol, lane 69 review r12 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-14

# Verdict: REVISE

The original straight-line R11-B1 and SEARCH-VARYING R11-B2 witnesses are repaired. Their generalizations are not fully correct: conditional overwrites still select a stale callee installation at b0, guaranteed loop overwrites can name the initial installation at default, and a SEARCH ALL neighbour produces a false case diagnostic on its caller's exact loop condition. The oracle no longer follows mutated HEAD diagnostics, but one COPY binding expectation is still an unchecked literal coordinate.

Reviewed branch `family/name-case-20261111`, HEAD `293132613645b45feb4accb0486527eb144e13d5`, specifically `git diff 5c7d11bee 293132613`. BASE is `af229f6837bc112259f0257159cc48f8fce26b92`, independently confirmed with `git -C T/datagroup/r3/base-wt rev-parse HEAD`; its supplied executable was used read-only. No main merge is included. Read r11 review and probes, r12 order/report, source diff, oracle/analyzer/judge/mutation code, supplied judgement/sweep/Midnight/same-process evidence, and affected compiler paths.

Here `T` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`; artifact paths below are relative to `T/namecase/review-r12/` unless explicitly prefixed otherwise. No product source, tracked test, source corpus, or supplied evidence script was edited. All explicit review artifacts are in this directory.

# BLOCKING findings

## R12-B1 — Result provenance remains wrong through conditional and loop overwrites

**Classification (b): wrong binding.** This is ordinary flow code, not a missing-ID injection or an unsupported spelling control.

Minimal conditional witness, `minimal/if-read-bad.cbl`:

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
           IF 1 = 1 COMPUTE QQ = 1 END-IF.
       R.
           COMPUTE QQ = 2.
       END CONTRACT PROBE.
```

P's **18:29** write necessarily overwrites R's **20:20** write. Changing only `qq` to `QQ` compiles on BASE and HEAD at both budgets and every requested optimization level; all **16 exact-control executions return 1**, with paired UPLC bytes identical.

| Conditional cell, uniform at default/O0/O1/O3 | BASE | HEAD |
| --- | --- | --- |
| Bad read, default budget | BE-CPS-WF free `qq` | Correct reference **14:24**, correct binding **18:29** |
| Bad read, b0 | BE-CPS-WF free `qq` | Reference **14:24**, **wrong binding 20:20** |
| `MOVE 9 TO qq`, default budget | Compiles | Correct refusal **14:22 → 18:29** |
| `MOVE 9 TO qq`, b0 | Compiles | **Wrong binding 14:22 → 20:20** |

The freshly linked production-transform trace records:

```text
INSTALL 1 QQ ...:18:29
INSTALL 3 QQ ...:20:20
RESULT __cabol_perf_fn_P_9 QQ [1,3]
RESULT __cabol_perf_fn_R_7 QQ [3]
```

Removing the unconditional nested-callee union fixed the straight-line witness. It did not make the return-point union path-sensitive: `src/cps/transform_perform.ml:6528-6531` still traverses both IF arms, `:6539-6544` retains the installation union, and **`:6685-6690` sorts it largest-first**. The lambda walk takes the first matching tag (`src/cps/transform_expr.ml:2380-2387`). Here that selects R's overwritten installation. This witness establishes the error on a definite, evaluated path; I do not require an arbitrary unique pin for an unknown branch with two genuinely possible last writes.

The new three-deep shared-call matrix repeats calls at every level and places the overwrite in P, R, or S. Straight-line and COPY REPLACING overwrites pin the live installation at both budgets. The one-branch IF variants reproduce stale b0 pins at all three depths. See `new/deep-*-if-then-*`, `new/deep-*-if-else-*`, `new.tsv`, and `new-values.tsv`.

**A guaranteed loop overwrite also fails at default.** Starting with the full minimal program above, replace P's IF line with:

```cobol
           PERFORM WITH TEST AFTER UNTIL 1 = 1
           COMPUTE QQ = 1
           END-PERFORM.
```

This is `minimal/post-until-read-bad.cbl`. The loop body runs once on every call; there is no zero-iteration alternative. Its reaching installation is **19:20**. HEAD default reports **14:24 → 11:20**, naming the initial zero instead. HEAD b0 correctly names **19:20**. The MOVE twin has the same wrong default binding. All four levels agree. The exact read control compiles BASE-byte-identically at both budgets and all levels, and all **16 executions return 1**. The analogous TEST AFTER VARYING variant also names **11:20** at default; its BASE b0 exact control has the separate free-J backend limitation, so no BASE b0 execution claim is made for that variant.

The ordinary test-before UNTIL/VARYING neighbours are retained too. Some have unsupported b0 exact controls; these are explicitly not value-success evidence. `minimal/until-write-bad.cbl` also exposes an ordinary default coverage gap: it compiles without a name refusal, while its read twin reaches BE-CPS-WF and the transform records `GAP binder ... qq under untagged QQ`. That is a common result-provenance gap, not a new exact-program rejection. The guaranteed TEST AFTER witness is the stronger blocking evidence and does not depend on that gap.

Evidence: `minimal.tsv`, `minimal-values.tsv`, `postloop.tsv`, `postloop-values.tsv`, `identity.txt`, `new.tsv`, `new-values.tsv`. The B1 source/line attribution is the result collection and rebinder path above; the default loop manifestation also involves the loop continuation's lost installation provenance. No code fix was attempted.

## R12-B2 — SEARCH ALL neighbour reports an exact caller counter against MAIN's binding

**Classification (b): wrong token/binding context. No class-(a) claim:** BASE's same b0 cell fails in the backend.

`minimal/search-all.cbl`:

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
           COMPUTE qQ = 0.
           PERFORM P.
           PERFORM P.
           GOBACK RETURNING L.
       P.
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1
           PERFORM S
           END-PERFORM.
       S.
           SEARCH ALL T
               WHEN T(T_IDX) = 7 COMPUTE L = QQ
           END-SEARCH.
       END CONTRACT PROBE.
```

The reported reference **17:49** is the loop's `UNTIL QQ`, whose exact counter introduction is **17:28**. MAIN's `qQ` at **12:20** is not its binding. This is not a wrong SEARCH-VARYING spelling: SEARCH ALL has no VARYING clause here.

| Cell, uniform at default/O0/O1/O3 | BASE | HEAD |
| --- | --- | --- |
| Default budget | Compiles | Compiles; identical UPLC |
| b0 | BE-CPS-WF free `QQ` | **CBL-84 at 17:49, naming qQ at 12:20** |

The two-caller neighbours `new/search-all-0-{0,1}.cbl` call the SEARCH paragraph through two separate exact-QQ callers, with and without another shared wrapper. They reproduce the same false b0 condition diagnostic. Their eight default BASE/HEAD executions return **1**. The plain SEARCH-VARYING versions with both callers binding QQ compile, including the repaired HEAD b0 route. Mixed-case caller controls correctly refuse against the mismatching caller's local binding.

The new transitive SEARCH coverage code at `src/cps/transform_perform.ml:6393-6431,6555-6595` handles SEARCH anchor records. This remaining diagnostic is an **ordinary read/callarg** path: body reads are still copied at **`:6754-6787`**, and the deferred body/caller-scope selection is at `src/cps/transform_expr.ml:2511-2570`. `identity-search-all.txt` records the loop-condition USE occurrence and the false diagnostic in the current production transform. I have not established a narrower unique root cause than that read/scope path; the CLI witness itself is unambiguous.

This also limits what the oracle proves: `T/namecase/r12/needles_extra.py` explicitly pins the retained `nested-use/read-exact` b0 refusal under `SHARED-CONDITION-OUTWARD`, against MAIN's binding. Matching that expectation is not independent evidence that a loop's own exact condition should resolve outside its introduction.

Evidence: `search-all.tsv`, `identity-search-all.txt`, `new.tsv`, `new-values.tsv`. The original R11-B2 SEARCH-VARYING and COPY REPLACING anchor witnesses themselves are repaired; this finding is the requested SEARCH ALL/read neighbour, not a claim that those original witnesses still fail.

## R12-B3 — One COPY binding expectation is still an unchecked hard-coded position

**Qualification blocker under the explicit “every expectation from probe source” requirement.** The old live HEAD-output dependency is repaired; this is a narrower remaining defect.

At **`T/namecase/r12/oracle_gen.py:152-166`**, `review-r10_ws-copy__bad` gets a special branch:

```python
cb = probe.parent / "copybooks" / "fields10.cpy"
bind = f"{cb}:1:14"
bindtok = "grp"
# ... diagnostic embeds {cb}:1:14 ...
```

That branch does not read the copybook, locate its GRP declaration, apply the replacement, or assert that the binding token exists at the expected coordinate. Its reference pin is checked against the probe; its binding pin is not source-derived or source-validated.

Independent source mutation: copy this source/copybook into `source-relocation/`, add two spaces before the copybook's sole `05 GRP` declaration, and run the same generator's `needle_rows()` for that label with the relocated source path. Names, COPY REPLACING operations, and behavior are preserved. The binding moves from **1:14 to 1:16**. The current CLI correctly reports **1:16**, but the generator still emits **1:14**, successfully and without a source assertion. See `audit.log`, `source-relocation/head.txt`, and `audit.py`.

I do **not** assert that this literal was copied from HEAD, or that regeneration still dynamically reads HEAD diagnostics: provenance of the literal is not established. The demonstrated problem is that one supposedly source-derived expectation does not depend on the binding source at all. The universal claim and self-audit therefore remain too strong.

The substantial repair is verified independently:

| Oracle/judge test | Fresh result |
| --- | --- |
| Regenerate unmodified source oracle | Byte-identical to supplied oracle; self-audit clean |
| Judge supplied 7,112 cells | 7,056 PASS + 32 PASS-VALUE + 24 PASS-SCOPE; 0 FAIL |
| Forge CBL-84/CBL-83 positions to 999:999 | **3,111 changed cells; all 3,111 FAIL** |
| Swap live multiwrite/nested-result binding to overwritten binding | **48 changed cells; all 48 FAIL** |
| Replace map-key reference 26:19 with the other real K at 26:15 | **2 changed cells; both FAIL** |
| New token mutation: nested-after read diagnostic says qQ instead of source qq | **8 changed cells; all 8 FAIL** |
| New source mutation: move COPY binder by two columns | **Generator incorrectly retains 1:14; CLI reports 1:16** |

For the position, binding, and occurrence mutations I regenerated the oracle after mutating the diagnostic table; its pins did not move. This directly defeats r11's HEAD-fed regeneration path. The token mutation additionally checks byte-exact spelling. The analyzer reads source/COPY text; the generator's imports and carried non-refusal inventory do not supply live HEAD diagnostics. Its AST self-audit only examines its own file and selected `.open()` arguments, not all imported code or all reading APIs; that audit alone is not a proof. The source relocation above is the concrete remaining failure.

Evidence: `audit.py`, `audit.log`, `oracle-regen/`, `mutations.log`, `judgement-{999,binding,occurrence,token}.tsv`, `token-mutation.log`. No supplied oracle or source corpus was regenerated in place.

# Retained repairs, missing-ID invariant, and coverage

Freshly reran all **50 r11 extra/nested-search/nested-use sources**, BASE/HEAD, default/b0, default/O0/O1/O3: **800 compiler invocations / 400 paired cells**. `retained.tsv` and `retained-values.tsv` contain **332 successful fresh executions**. The original straight-line nested-after bad read/write now name the caller's last write at both budgets; exact twins return 1. The original nested SEARCH-VARYING and COPY REPLACING exact cells no longer acquire the false MAIN binding. Unsupported original exact routes remain separately identified rather than counted as successes.

The four retained byte-drift pairs are `nested-search-outer-1-step-0` at b0 across the four levels: fresh BASE and HEAD executions all return **0**. HEAD uses **96,000 less CPU and 600 less memory** in each paired evaluation. Other successfully paired retained cells have identical UPLC. Fresh Flat serialization gives fee decreases of **261.5416** (default/O0/O3) and **305.5416** (O1), using `flat_bytes*44 + mem*0.0577 + cpu*0.0000721`; see `costs.tsv` and `costs.py`. No wall-clock speedup is inferred from contention or compiler counts.

**Missing-ID collision repair passes.** A freshly linked parser → production transform harness removes parser IDs without changing AST statements or source spans. On the r11 same-span COPY witness, dropping only the second qQ occurrence now gives separate records: first user USE sequence 0, second **plumbing USE sequence 4**, a plumbing gap, and no CBL-84. Dropping the first occurrence leaves a legitimate refusal from the still-identified second occurrence; dropping both yields gaps without refusal. Thus a whole-program refusal in the first-drop control must not be misattributed to the ID-less occurrence.

There are **24 targeted fault-injection runs**: first/last/all matching IDs, default/b0, over the COPY collision, minimal SET read/reference/binder cases, and nested SEARCH. Missing SEARCH IDs create plumbing body/call copies and `GAP plumbing ... search anchor`. Missing all relevant binder IDs makes the bad read gap under an untagged binder. No dropped occurrence was observed borrowing an unmarked user record or deciding a verdict. The relevant no-ID guards are at `src/cps/transform_utils.ml:312-329,460-479,490-506,518-534,551-563`; `fault.ml`, `faults.txt`, and `fault-build.log` preserve the actual harness/results. This is fault-injection qualification, not a claim that ordinary parser output omits IDs.

# COVERAGE-GAP table

| Shape | R12 observation | Classification |
| --- | --- | --- |
| Retained straight-line nested shared result overwritten by caller | Correct last-write pin at both budgets; exact twins evaluate | Original R11-B1 witnesses repaired |
| Three-deep shared calls; straight-line overwrite at each depth | Correct pin at both budgets/four levels | Covered in new matrix |
| Three-deep shared calls; overwrite through COPY REPLACING at each depth | Correct source-copy binding pins; exact controls supported | Covered in new matrix |
| Overwrite on one IF branch only | Stale callee binding at b0 on a definite true path, including three-depth neighbours | **(b), BLOCKING R12-B1** |
| Guaranteed TEST AFTER UNTIL/VARYING overwrite | Default names initial zero rather than mandatory body write; exact controls authenticate value 1 | **(b), BLOCKING R12-B1**; VARYING BASE b0 exact remains unsupported |
| Ordinary test-before UNTIL result followed by read/write | Default read can gap then backend-fail; MOVE can compile silently | **(c), common ordinary result-flow gap**, included in B1; no extra class-(a) claim |
| Retained transitive SEARCH VARYING, plain/COPY REPLACING | Original false MAIN binding gone; exact controls compile on HEAD | Original R11-B2 witnesses repaired |
| SEARCH VARYING called from two differently bound callers, with/without shared wrapper | Mismatch controls name a real caller binding; both-QQ exact controls compile | Covered; no additional wrong pin isolated in these cells |
| SEARCH ALL with exact counter read through nested shared calls | b0 falsely reports caller's own exact condition against MAIN | **(b), BLOCKING R12-B2**; BASE b0 backend-fails |
| Two SEARCH COPY expansions with different REPLACING text | Real expanded-token refusals; no reproduced original cross-expansion exact refusal | Covered; no new blocker claimed from these alone |
| Missing parser IDs, including same-span COPY collision | Fresh plumbing record/gap; still-identified occurrences remain independent | Invariant repaired in targeted fault injections |
| Source-only oracle, relocated COPY declaration | Hard-coded binder coordinate survives source move | **Qualification BLOCKING R12-B3** |
| Recursive historical probes / unsupported b0 exact controls | Bounded failures or timeouts; never counted as successful values | Coverage limit, not a fabricated compiler regression |

# Verification, commands, and limits

`timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install` passes. The four focused executables build with the same disabled-cache, timeout and `-j 1` policy. `git diff --check 5c7d11bee 293132613` passes. Suites run sequentially against the current CLI, with scratch TMPDIR/OUnit files and the prescribed pluc:

| Fresh focused suite | Result |
| --- | ---: |
| reg_CBL84_case_sensitive_names | 328 passed |
| reg_search_indexed | 34 passed |
| test_located_cps | 45 passed |
| test_cps_producer_seams | 18 passed |
| **Total** | **425 passed** |

Fresh current-library same-process check: **48/48 MATCH**, including failure/success/repeated-failure prefixes and the r12 target set. I rebuilt `state_full.exe` against HEAD's installed libraries. The supplied `T/namecase/r12/twocomp.py` instead points at the r11 executable while claiming source is unchanged; that is not valid current-link evidence by itself. The independent rebuilt run resolves that evidence limitation; it does not cure consistent wrong bindings.

The new neighbouring/minimal matrices contain **135 sources / 2,160 compiler invocations / 1,080 paired cells**. Their **360 pairs that compile on both compilers have identical UPLC**. Their **888 fresh executions all succeed**, across `new-values.tsv`, `minimal-values.tsv`, and `postloop-values.tsv`; cells that do not compile are excluded. No new BASE-success exact-spelling rejection was found in those controls. This does not imply that a malformed case-only source compiling on BASE is an authorized exact program.

All **four supplied sweep DIFFs** were freshly retried sequentially with **300 seconds per compile**, using the same sources/options/includes:

| Source | Fresh BASE/HEAD result |
| --- | --- |
| CU-130 spectrum-finance-cardano-dex | rc 0/0, byte-identical UPLC |
| CU-174 escrow-with-collateral | rc 0/0, byte-identical UPLC |
| CU-175 guaranteed-coupon-bond | rc 0/0, byte-identical UPLC |
| examples/midnight/r7_dyn_if_defer.cabol | rc 4/4, byte-identical MIDNIGHT-PRODUCT-ENVIRONMENT diagnostic |

Evidence: `retry.py`, `retries.tsv`, `retry.log`, `retry-out/`. A timeout/return-code difference under the short limit was not behavioral evidence. I read the supplied 814-file sweep and 24-source Midnight table; this review freshly resolves the four requested DIFFs, not a new complete Midnight runtime qualification.

HISTORICAL_RERUN_PENDING

Reproduction commands (expand `T` as defined above):

```sh
python3 T/namecase/review-r12/probes.py
python3 T/namecase/review-r12/retained.py
python3 T/namecase/review-r12/followups.py
python3 T/namecase/review-r12/postloop.py
python3 T/namecase/review-r12/extra_checks.py
python3 T/namecase/review-r12/audit.py
python3 T/namecase/review-r12/retry.py
python3 T/namecase/review-r12/twocomp.py
python3 T/namecase/review-r12/suites.py
```

Every compiler/evaluator/harness process was bounded. Explicit UPLC evaluation used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. No full `dune test`, lake/Lean, code fix, commit, push, stash operation, golden update, or publication was performed. Final tracked worktree status is clean.

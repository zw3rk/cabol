Reviewer: codex gpt-6.1-sol, lane 69 review r10 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-12

# Verdict: REVISE

Three compiler blockers remain. COPY REPLACING can refuse an exact BASE-compiling program and name the other expansion's binding. Ordinary SET destinations are unchecked, and exact SET writes hide provenance from subsequent references. Shared paragraph results still recover installation identity by spelling and source containment; two ordinary COMPUTE writes, or two expansions of one copybook, make a subsequent mismatch disappear. The required universally strict judge is also not implemented.

Reviewed branch `family/name-case-20261111`, HEAD `5e5ce6df458ca6fe63cf7e51e720e35619d9f67f`, all 14 files in `git diff 1091f1c3b 5e5ce6df4`, against the supplied clean BASE `af229f6837bc112259f0257159cc48f8fce26b92` executable. Read REVIEW-R9, its probes/history/supplement, the r10 order, author report, judge, matrices, gap census, sweep artifacts and same-process evidence. No product source or tracked test was edited. Paths below are relative to `T/namecase/review-r10/` unless otherwise stated.

# BLOCKING findings

## R10-B1 — COPY REPLACING crosses SEARCH occurrence identities and refuses exact programs

**Classification (a), and also (b): an exact BASE-compiling program is refused against the wrong expansion's binding.**

Minimal terminating witness: `replace-finite/inline-upper-lower-exact.cbl`; copybook `replace-finite/copybooks/cpsrch.cpy`:

```cobol
           SEARCH T VARYING qQ
               AT END CONTINUE
               WHEN 1 = 1 CONTINUE
           END-SEARCH
```

Complete main file:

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
           IF 1 = 1
           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1
           COPY cpsrch REPLACING ==qQ== BY ==QQ==.
           END-PERFORM
           END-IF.
           IF 1 = 1
           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1
           COPY cpsrch REPLACING ==qQ== BY ==qq==.
           END-PERFORM
           END-IF.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

Each expanded SEARCH spells its own surrounding counter exactly. BASE exits 0. HEAD instead reports:

```text
.../copybooks/cpsrch.cpy:1:29: error: [CBL-84] QQ is not declared; did you mean qq (declared at .../inline-upper-lower-exact.cbl:18:28)? Names are case-sensitive.
```

The reported QQ belongs to the first expansion, bound at **13:28**, not to the second expansion's qq at **18:28**. Reversing the two counter spellings reverses the false attribution. Giving both loops the same spelling compiles on both compilers.

This holds at **default and b0, default/O0/O1/O3**, inline, once-performed/pasted and twice-performed/shared: **48 exact-program cells falsely refuse**. The same-spelling controls compile in all 24 cells. All **96 emitted BASE/control artifacts** actually evaluate to integer **0** using the prescribed pluc; this is a terminating runtime witness, not just a compile-only comparison.

Cause: `src/cps/transform_expr.ml:2356-2364` still selects SEARCH records by `loc_equal anchor loc`, discarding the stored occurrence ID (`_` at 2363). Both COPY expansions have the same physical copybook anchor. Consequently each expansion's SEARCH record is considered in the other expansion's scope. Parser identity allocation itself works: `identity-replace-finite.txt` shows distinct parser IDs for the two expanded VARYING operands at the same `cpsrch.cpy:1:29` span. The walk subsequently ignores that distinction.

The shared path also retains source-containment and spelling tests at `src/cps/transform_perform.ml:6558-6569` (`in_body_loc anchor`, `n = v`, `q < sq`, `in_body_loc def`). These are user SEARCH references, not generated plumbing.

Evidence: `replace-finite.tsv`, `replace-finite-values.tsv`, `identity-replace-finite.txt`. Earlier exploratory `replacing.tsv` / `replace-min.tsv` have the same compile defect, but their outer loop bound permits SEARCH to reset the counter indefinitely; their evaluator failures are not the successful value evidence above.

## R10-B2 — Untagged SET destinations bypass ordinary case checks and mask later references

**Classification (c), blocking ordinary single-loop code.** FIX-B exempts every `SetIndex` destination, including supported plain numeric SET assignments to flow-local counters.

Minimal witness: `minimal-set/read-bad.cbl`:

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
           SET QQ TO 99
           COMPUTE L = qq
           END-PERFORM.
           GOBACK RETURNING L.
       END CONTRACT PROBE.
```

The `qq` at **13:24** is a case-only use under the live QQ. Both BASE and HEAD retain the unlocated BE-CPS-WF for qq, across all eight optimization/budget cells. Its exact `QQ` control compiles BASE-identically and returns **99** in all 16 BASE/HEAD executions.

Two smaller write variants also silently compile BASE-identically in every cell:

- `minimal-set/dest-bad.cbl`: loop body is just **`SET qq TO 99`**, under QQ at **11:28**. The destination is at **12:16**.
- `minimal-set/write-bad.cbl`: **`SET QQ TO 99`**, then **`MOVE 1 TO qq`**. The case-only MOVE destination is at **13:22**.

The larger `new.tsv` witnesses reproduce this inside an inline loop, a once-performed paragraph and a twice-performed paragraph. `copy.tsv` additionally has a single `VARYING IDX` loop followed by `SET idx TO 99`; the case-only destination is silent. Some shared exact controls still encounter BASE's independent backend limitations; the inline and once-performed controls establish the ordinary supported failure without relying on those cells.

Cause: `src/cps/transform.ml:4867-4892` records/checks the SET destination before lowering, then returns an **untagged TLet**. The dynamic counter's binding is known only to the later scope walk. That walk checks write emissions only through node tags (`src/cps/transform_expr.ml:2273-2286`) and pushes the untagged SET binder over the tagged counter (`:2297`). The destination emission is never checked, and later case-only references encounter `(QQ, None)`.

Fresh production-transform instrumentation records the real user-name gap:

```text
GAP binder .../new/set-read-bad-inline.cbl:14:24-14:26 qq under untagged QQ
```

These are neither generated names nor necessarily table-index operations. Avoiding a false refusal in the supplied indexed-table cells does not authorize silently accepting these ordinary references. No reverse false SET refusal was established in the supported controls.

`SET qq UP BY 1` and its exact twin both receive the same parser rejection: this grammar supports `SET ... TO ...`, not that UP BY form. Those setup refusals are not case-coverage evidence.

Evidence: `minimal-set.tsv`, `minimal-set-values.tsv`, `new.tsv`, `copy.tsv`, `identity-set-read-bad-inline.txt`, `identity-set-move-bad-inline.txt`.

## R10-B3 — Shared result identity still depends on singleton spelling/containment searches

**Classification (c), blocking ordinary straight-line COMPUTE writes in one performed paragraph, and the expressly required COPY/shared path.**

Minimal witness: `live/multiwrite-2-read-bad.cbl`:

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
           COMPUTE QQ = 1.
           COMPUTE QQ = 2.
       END CONTRACT PROBE.
```

| Budget, uniform at default/O0/O1/O3 | BASE | HEAD |
| --- | --- | --- |
| default | unlocated BE-CPS-WF qq | correct CBL-84 **14:24 → 18:20** |
| b0 | unlocated BE-CPS-WF qq | **same unlocated BE-CPS-WF qq** |

Changing only the read to QQ compiles on both compilers, and all **16 executions return 2**. Replacing the read with **`MOVE 1 TO qq`** (`live/multiwrite-2-write-bad.cbl`, **14:22**) correctly refuses at default but **silently compiles at b0**, BASE-identically. This is ordinary code with an authenticated live binding, not the unsupported exact twin of the earlier uncommon two-loop gap. A single loop with `COMPUTE QQ = 99` in the paragraph has the same shared-result omission (`live/loop-write-2-*`).

The retained heuristic is explicit at `src/cps/transform_perform.ml:6408-6420`: select installations with **`n = r && in_body st`**, retain the identity only for **`[q]`**, otherwise leave the result untagged. `in_body` itself is the source-containment closure at **6344-6398**. The two COMPUTE destinations have two valid parser identities; the shared result therefore loses both. `identity-live-multiwrite-2-read-bad.txt` and its write counterpart record `qq under untagged QQ` at the actual post-call operand.

COPY provides a discriminating second witness:

- `copyresult/same-read-bad.cbl` initializes QQ, calls P twice, reads qq, calls R, and returns L. P and R each contain `COPY loopr10.`; the copybook has one `VARYING QQ` loop adding 1 to L.
- At b0 HEAD retains the unlocated read failure; `same-write-bad.cbl` silently compiles.
- `copyresult/separate-read-bad.cbl` / `separate-write-bad.cbl` change only R's COPY to an **identical copybook under a different filename**. HEAD now correctly refuses the earlier qq reference in all four b0 cells.
- Both exact controls compile on BASE and HEAD at every budget/level and return **7**, all 32 executions. The BASE UPLC for corresponding same/separate inputs agrees. This is a verdict dependence on source containment, not language behavior.

`identity-loop-copy-2-read-bad.txt` already shows distinct parser IDs **8 and 11** and separate INSTALL sequences for the two copied QQ introductions at the identical copybook span. Allocation is fixed; the subsequent containment/singleton recovery defeats it.

Evidence: `live.tsv`, `multiwrite-values.tsv`, `live-values.tsv`, `copyresult.tsv`, the `identity-live-*` and `identity-copyresult-*` logs.

# Identity design assessment

**No: user-name verdicts are not exclusively occurrence-ID plus traversed-CPS-scope decisions.**

The parser's physical-token-object → ID table (`parser.mly:296`, consumed at `:871`; `ast.ml:856`) is real. Separate COPY expansions receive distinct IDs. ID-keyed install/use/write allocation and plain-write tagging repair the specific r9 reassignment witnesses. Qualified resolution now locates each component and selects the resolved leaf's ancestor; the nested B/GRP witness reports **17:33 → 13:14** correctly.

However, the author's removed-lookups list is inaccurate:

| Lookup retained in HEAD | Actual use |
| --- | --- |
| `transform_perform.ml:6344-6398`, `:6408-6420` | Transitive source containment + exact spelling + singleton installation selects user result identities; **B3**. |
| `transform_perform.ml:6514-6528` | `body_spans` selects body use emissions by **name and source containment** before allocating ID-bearing call copies. Carrying an ID after this selection does not make the selection occurrence-based. |
| `transform_perform.ml:6558-6569` | SEARCH copy selection and `bound_before` use anchor/definition containment, spelling and lowering order. |
| `transform_expr.ml:2356-2364` | SEARCH scope selection by equal anchor spans, ignoring the stored parser ID; **B1**. |
| `transform_expr.ml:2229`, `:2403-2428` | `Hashtbl.replace occ_scopes` retains one scope per sequence; the winner is read by `body_real_exact` and affects deferred checking. It is not structurally removed or demonstrably verdict-independent. |
| `transform_utils.ml:300-311`, `:348-358`, `:372-382`, `:396-406`, `:421-432` | Legacy name/span/anchor dedup/recovery remains on the no-parser-ID branches. |
| `transform.ml:4867-4892` | User SET destinations deliberately omit installation/emission tags; **B2**. |

The direct mixed-call-site read/write probes in `scope-direct.tsv` exercise one body occurrence under exact and case-differing callers, in both orders, one/two calls and every budget/level. Their 64 mismatch cells refuse with the appropriate caller binding; their 32 exact cells compile. They did **not** isolate an additional failure caused specifically by last-writer `occ_scopes`. Earlier nested-wrapper drafts (`scopes.tsv`) hit the existing may-halt/no-opt-in boundary at b0 and do not establish that invariant.

I also did **not** isolate an additional user verdict caused specifically by the `None` legacy-dedup branch. The demonstrated blockers do not need that claim: the retained searches for parser-identified user occurrences already decide actual verdicts. Calling these remaining mechanisms generated plumbing, or calling the scope overwrite “defused,” does not establish the controller's no-heuristics ruling.

# COVERAGE-GAP table

| Shape | Outcome | Classification |
| --- | --- | --- |
| Case-only SET destination under one counter | Silent BASE-identical compile | **(c), blocking ordinary code, B2** |
| Exact SET then case-only read / MOVE / SEARCH | Unlocated failure or silent compile on supported inline/pasted paths | **(c), blocking ordinary code, B2** |
| Two ordinary COMPUTE writes in one shared paragraph, then case-only read/write | b0 unlocated failure / silent BASE-identical compile | **(c), blocking ordinary code, B3** |
| One loop plus ordinary assignment in a shared paragraph | Same missing result provenance | **(c), blocking ordinary code, B3** |
| Two paragraphs expanding one loop copybook, then case-only read/write | b0 gap disappears when only the second copybook filename changes | **(c), blocking required COPY/shared path, B3** |
| Original `double-install-read-shared-bad`, b0 | Same BE-CPS-WF qq on BASE and HEAD | **(c), retained nonblocking uncommon two-loop gap under this round's classification** |
| Supplied 56 `use` gap reports | Qualified synthetic field spellings; separate qualified checks decide the tested references | No additional missed refusal established in those supplied programs |
| Supplied 16 `search-binder` reports | Untagged SET/index machinery | Supplied cells alone show no extra blocker; the blanket “designed silence” explanation does not cover B2 |
| Supplied 4 `callarg-body` reports | LENGTH-OF conduit/body lookup omissions | No extra missed refusal established in those supplied exact controls |

The supplied census is indeed **76 reports in five normalized rows: 56 use + 16 search-binder + 4 callarg-body**. It is not proof of zero plain-name gaps. It surveys only its selected **HEAD-compiling** inputs; it omits the new ordinary SET/result inputs and excludes read programs that die later in the backend. B2/B3 produce real plain-name `binder` gaps through the production transform. An unattached SET write emission can also evade the walk without itself generating a gap report.

# Historical reruns and r9 disposition

The independent driver completed **11,072 bounded compiler invocations / 5,536 BASE–HEAD cells / 1,166 source labels**. It includes the earlier review directories, r9 new/reassign/multiwrite/qualified programs, the history inputs, the r2 supplement inputs, r8 controls and controller control. Every source runs default and b0; **r5–r9 shapes run default/O0/O1/O3**, including the r9 directories the author's driver ran only at default optimization.

Every outcome is recorded in `classification.tsv` / `classification-summary.txt`; the historical subset is:

| Observed category | Cells |
| --- | ---: |
| Both compile, identical UPLC bytes | 1,925 |
| Both compile, changed code generation in the two acknowledged exact SEARCH controls | 8 |
| HEAD compiles an exact control BASE fails | 46 |
| Located CBL-84, strict expected diagnostic | 1,445 |
| Located CBL-84 assessed outside those exact pins / generic oracle | 1,014 |
| Unchanged failure or unsupported exact control | 1,070 |
| Uncommon retained b0 two-loop gap | 4 |
| Bounded recursion / timeout, inconclusive | 24 |

These categories distinguish observed compilation and refusals from runtime correctness. Equal failures are not successful scope evidence. The two byte-changing historical exact SEARCH labels are the disclosed `search-inner-site-exact` and `search-local-upper-upper-upper-twice`; no other both-successful historical pair changes bytes.

The original four r9 witnesses now behave as requested:

- **R9-B1:** `search-shared-bad` refuses at **18:29 → 12:28** at both budgets and all four levels.
- **R9-B2:** both exact inner-guard labels compile at default and b0, including BASE's formerly failing b0 cells. The separate r10 guard controls execute to **1** and **0**.
- **R9-B3:** read/write/SEARCH after COMPUTE, and the COMPUTE/UNSTRING multiwrite probes, now give the intended located refusals. All three read-exact routes return **99**.
- **R9-B4:** all **64 recorded wrong-position cells across 23 labels**, including the 20 supplemental labels, now have the expected reference token. Nested B/GRP names the correct **13:14** declaration, not A's **10:14**; its exact control returns **2**.

There are **88 fresh successful executions** in `history-values.tsv` for these reassignment, qualified and guard controls. No new (a)/(b) blocker was established in the retained historical set; the new B1 exact programs are additional inputs. The author's original correct-compile improvements therefore do not establish acceptance of the general design.

A freshly relinked parser → production transform → Field_analysis → compile_from_cps harness gives **20/20 MATCH** in `twocomp.tsv`, including compilation after success and after repeated failure. No cross-compilation state leak was found.

# Judge assessment

The author's judge rerun on the fresh, expanded historical table reports **0 FAIL**:

| Judge status | Cells |
| --- | ---: |
| PASS-SAME | 1,879 |
| PASS-STRICT | 1,445 |
| PASS-CBL84 | 964 |
| PASS-BOTHFAIL | 1,066 |
| PASS-HEADCOMPILES | 100 |
| PASS-INTENDED | 54 |
| PASS-KNOWN-CRASH | 4 |
| PASS-TIMEOUT | 24 |
| PASS-DET | 56 |

This is **not a strict judge without exemptions**. At `T/namecase/r10/judge.py:1079-1081`, the generic twin rule accepts any located CBL-84-shaped diagnostic, without comparing either position. Intended refusals at **1017-1022** similarly accept a located code rather than an exact reference/binding pin.

A discriminating mutation in scratch changes **both positions to 999:999** in all eight `r6__return-read-bad` cells. The unmodified judge still reports **PASS-CBL84 in all eight** (`judge-audit.txt`, `judge-audit/r10-judge.tsv`). Thus the report's 0 FAIL cannot establish the requested position/binding accuracy. The generated pin generator takes expectations from HEAD diagnostics and checks token spelling; that alone cannot distinguish two different valid same-spelled binding sites.

The former named DEFAULT_ONLY/B0_ONLY exemptions are removed. I read the 20 HEAD_COMPILES source labels: their references are exact under the authorized introduction/shadowing contract; this includes case-variant *introductions*, which are permitted. Their rows nevertheless bypass byte equality, so report their changed bytes explicitly as above. No HEAD_COMPILES entry was established to authorize a genuine bad reference.

The KNOWN_B0_CRASH is factually pre-existing: fresh BASE and HEAD both give the unlocated BE-CPS-WF qq on all four b0 cells. The judge branch at **978-982** itself only checks HEAD's crash substring, not BASE's result, so the independent BASE comparison is essential. The evaluation section in this fresh judge run has **no rows**; the separate value tables, not an empty eval summary, are the fresh evaluation evidence.

# COPY and non-Cardano compatibility

Normal two-expansion read and SEARCH probes give the correct reference/binding for one exact and one case-only expansion, in either order, inline/pasted/shared (`copy.tsv`). Their exact read control returns **12**. Repeated WORKING-STORAGE copybook declarations and qualified references also work in these probes. `ws-copy.tsv` additionally expands one declaration as GRP/value 2 and the other as grp/value 3: the exact qualified control returns **5** in all 16 executions; the bad B qualifier refuses at **16:53**, naming B's expanded grp at its copybook declaration span. These successes do not cover the cross-expansion anchor and result-recovery failures in B1/B3.

The only compiler targets in this AST are Cardano UPLC V3 and Midnight ZKIR V1. Parser metadata is unconditional, but Midnight routes before Cardano CPS (`src/cabol.ml:704-728`) and does not consume `occ_identities`; grammar changes preserve the semantic operands/qualifier lists. The plain CPS tags affect Cardano analysis, and the flow refusal walk remains Cardano-gated.

Fresh Midnight compilation comparison used the same output directory for BASE then HEAD, preserving each result before the next compile, so embedded output paths do not manufacture differences. With `--midnight-backend experimental-direct-handoff --midnight-summary-json`:

- **9 successful sources, all 320 emitted artifact pairs byte-identical**: privacy_bulletin_board, inspect replacing/tally, map_data_insert, field_public_return, map_insert_twice, map_insert_abi, disclosed_scalar_ledger_write and map_read_js.
- **3 both-side 60-second timeout pairs**, no completed artifacts: r7_dyn_if_defer, r7_dyn_until and r7_dyn_varying. These remain inconclusive.

Evidence: `midnight-repro.tsv`, `midnight-repro.log`, preserved artifact trees. The initial default official-backend attempts encounter the same unavailable serializer/key/proof gate and/or compile bounds; those failures and separate-output-root artifacts are not counted as successful byte comparisons. No Midnight runtime suite was run. No changed non-Cardano output was established in the completed sample; this is not full Midnight runtime qualification.

# Sweep reconciliation

Independently rehashed the supplied **673 successful artifact pairs**, compared complete stderr and return codes for **140 non-timeout failing pairs**, and checked that the swept set is exactly the **814 tracked** `.cbl/.cabol/.cabal` files. Those source contents have no diff against BASE. Result: **673 HASH-IDENTICAL / 140 STDERR-IDENTICAL / 1 TIMEOUT-PAIR / 0 DIFF**.

Fresh sequential **300-second bounded** CU-229 retries time out on **both** BASE and HEAD (`sweep-retry.tsv`). Therefore the supplied **673 IDENTICAL / 141 BOTHFAIL** total is confirmed only with the explicit qualification that one BOTHFAIL is an inconclusive timeout pair, not a compiler refusal. The successful CU-229 result established by r9's 180-second retry is historical evidence; this round did not reproduce completion. No cause for the timing difference was established.

The author's “CU-132 improved / lane improvement” comparison uses r9's stale pre-retry 672/142 table. R9's review already established CU-132 and CU-229 BASE-identical after longer bounds. The current CU-132 success is not independently established as a compiler improvement.

This was a complete audit of the supplied sweep artifacts plus fresh CU-229 retries, not recompilation of all 814 files.

# Checks, commands and limits

Build and `git diff --check 1091f1c3b 5e5ce6df4` pass. All Dune builds used **-j 1**, disabled cache and wall-clock bounds:

```sh
timeout 900 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install
# Additional focused test executables built with the same prefix.
python3 T/namecase/review-r10/driver.py compile
python3 T/namecase/review-r10/judge.py
python3 T/namecase/review-r10/newprobes.py
python3 T/namecase/review-r10/copyprobe.py
python3 T/namecase/review-r10/resultprobe.py
python3 T/namecase/review-r10/liveprobe.py
python3 T/namecase/review-r10/copyresult.py
python3 T/namecase/review-r10/replace-finite.py
python3 T/namecase/review-r10/scope-direct.py
python3 T/namecase/review-r10/ws-copy.py
python3 T/namecase/review-r10/minimal-set.py
python3 T/namecase/review-r10/history-values.py
python3 T/namecase/review-r10/evidence.py
python3 T/namecase/review-r10/live-evidence.py
python3 T/namecase/review-r10/multiwrite-evidence.py
python3 T/namecase/review-r10/compat.py
python3 T/namecase/review-r10/midnight.py
python3 T/namecase/review-r10/twocomp.py
python3 T/namecase/review-r10/suites.py
python3 T/namecase/review-r10/classify.py
```

Final compile/evaluation tables and scripts are preserved under the review directory. Exploratory unsupported UP BY, nested EXIT and may-halt/no-opt-in inputs are classified as setup/backend limitations, not successful semantic evidence. COPY drafts with an inline period or colliding include filename were corrected in scratch before the final `copy.tsv`; case-only scratch filenames were also made distinct for the scope grid on this case-insensitive filesystem.

Focused executables ran sequentially with the actual HEAD CLI, scratch TMPDIR/OUnit files and the prescribed pluc:

| Suite | Result |
| --- | ---: |
| CBL-84 | 278 passed |
| CBL-37 binder / string-digits parity | 20 / 3 passed |
| CBL-61 | 61 passed |
| CBL-67 binder / Bool-UTXO / mixed comparison | 85 / 25 / 14 passed |
| CBL-77 | 134 passed |
| SEARCH indexed | 34 passed |
| Located CPS | 45 passed |
| CPS producer seams | 18 passed |
| **Completed suites total** | **717 passed** |
| CBL-58 | **300-second runner bound**, after cases 0–16 succeeded; case 17 (times-search) incomplete |

The initial producer-seams invocation used the wrong working directory and failed to find fixtures. Rerunning from `test/backend` gives 18/18; no fixture or assertion was changed. CBL-58's interrupted run is inconclusive, not a passing full suite or an established compiler regression. The author's golden-UPLC, example-source-map and register-number results were read as supplied evidence, not freshly rerun. No full `dune test` or Midnight runtime suite ran.

All compiler/API probes were bounded (normally 12 seconds, 20 for recursive cycle shapes; 60 for Midnight; 300 for CU-229). Every explicit UPLC execution used only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, with evaluator and process bounds. Failed preliminary evaluations are preserved and not counted as successful values. The BASE worktree/executable was not modified. No code fix, commit, push, stash operation, golden regeneration or publication was performed. No environment variables were printed. Tracked worktree status is clean.

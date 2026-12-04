**Independent Astra review of the repaired publication maps and separate occurrence checker — 2026-09-08**

**Map disposition: REQUEST CHANGES.** The exact patch is reproducible, its inventory is correct, and executable UPLC is unchanged. However, it still contains two confirmed ownership failures outside the author's 58 controls: a loop's initial COUNTER value acquires the separate TOTAL assignment's source, and six authored EVALUATE range bounds collapse to MAIN-LOGIC. These account for **14 incorrect occurrences in four generated maps**, plus the corresponding four proposed golden peers. They prevent approval of this publication patch.

**Checker source disposition: APPROVE for its stated, bounded proposal-consistency role.** No blocking defect was found in that role. It checks an externally pinned manifest against retained bytes and occurrences and reports consistency without granting acceptance. Its PASS on the map proposal is expected even for the newly identified wrong owners: those owners are in the pinned manifest. This approval does **not** approve that manifest's ownership claims, install the checker, replace an existing gate, accept a golden, or authorize artifact application.

**This review is not supervisor artifact acceptance.** Both proposals remain unapplied. The rejected `20ae95...` proposal remains rejected. No whole-repository review, compiler/frontend edit, existing test expectation edit, artifact application, build, compiler execution, evaluator run, push, GLM/Sol dispatch, or agent spawn occurred. Work was limited to source-map ownership, the separate local Python checker, and retained evidence. Only new review scripts, evidence, and this report were written outside the frozen dossier and repository. The controller's separate private envelope work was not reviewed or changed.

Root `CLAUDE.md` and the applicable `AGENTS.md` alias were read, including the Astra-only provider override and resource limits. Ancestor and scoped repository searches found no applicable `CONTEXT.md`. The two prior independent reviews and the complete proposal-author report were read. Their findings were checked against actual source and outputs rather than treated as acceptance authority.

**Exact reviewed inputs and preservation**

Frozen dossier: `/private/tmp/cabol-completion-20260908/repaired-integrated-publication-proposal`.

| Input | Independently verified SHA256 |
|---|---|
| `MANIFEST.json` | `efdb2ed729cc3f17288d960bacac86ed4b0c56950526ddad52df8fe7508867ad` |
| Full external `REPAIRED-INTEGRATED-PUBLICATION-PROPOSAL-REPORT.md` | `cc8a3bac69c62595e26f21ba3db7398a750696a1ae48846afcca851d7be38a98` |
| `PROPOSED-REPAIRED-PUBLICATION-MAPS.patch` | `a4bb9a5bcce3346fd77e5d8ec1476cd60ae2978c73a70deeedf4f5dfb2b06835` |
| `audit-proposal/PROPOSED-OCCURRENCE-AUDIT.patch` | `333a8f078e03339cd916bd346575cabedd3cf01ffe71bb655783fa40677e1cc7` |
| `audit-proposal/scripts/check_publication_occurrence_candidates.py` | `7d319ba6e376b476397901a7967c948b4298b10a8fee1a830a3bb98336b424b7` |
| `audit-proposal/occurrence-manifest.json` | `c20c2d885f4ba2b5e67b66dc94ae0a5bbe5f229ff9fc63942a53e8dd64294ad7` |
| `CONSTANT-ORIGIN-REPAIR-INDEPENDENT-ASTRA-REVIEW.md` | `6edefcf21cf1946ed3db1d377bcad0a0b53e79ed3fe69c39931e93b89a7b4a96` |
| `PUBLICATION-MAPS-SOURCE-AWARE-INDEPENDENT-ASTRA-REVIEW.md` | `58fa779bf0e44df82a2b293a50357eadb3f323c70c72a1502d7ecfa58a661308` |

The source snapshot is `16ead07a250f02c64a6570ae4c6bca1e3d1c1675`. The independently approved repair source is `613428689eac2831b330cae6f639bd5e694a3e41`. The controller was at `d235fb78471c267d76c0657787d16375457c9695` at the first and final reads; its tracked difference from the source pin was documentation/evidence only. Its status contained the four pre-existing untracked `_build_*` directories. They were not used.

All **737 retained evidence entries** were checked by actual byte length and SHA256, both before substantive verification and at the final preservation check. All **251 changed-file rows** equal the changed subset of the independently checked **510 baseline rows**. All **676 actual A/B artifact entries** were checked against retained files and execution records, with unique generation/path identities. These are actual file checks, not a recount of manifest assertions.

The complete baseline inventory has **4,586 file/symlink entries**. Every baseline payload was also checked against its Git blob identity at `16ead07a...`. The same exact path inventory and allowed payloads were verified in both A/B trees. Symlink type and target were checked. The retained source archive payload was read without extraction and matched the baseline; A/B archive hashes match `a41f7b29fe8693e0f07ab21a196de61e601c99c658a4d4f2ba0e442794fbdafe`. Exactly 167 generated map paths differ from the baseline in each tree. Golden peers remain unchanged inside both trees; the proposed peer updates are a separate projection in the patch.

The final source/build check independently matched all **590 listed source/config paths** from the pinned baseline to the `613428689...` Git objects and actual repair worktree, and matched all **236 listed actual cached build inputs**. The actual reused native compiler and both retained copies match the approved SHA256 `eb06a89f60db8780a42a0c1c4b8b863ac32b2fe003a0e80d44152536458ca59f`, 15,403,528 bytes. The initial `parser.conflicts` diagnostic mismatch and its classification remain preserved in the author evidence. This is retained-source/build association and byte verification; I did not perform a fresh hermetic build or independently recreate the executable.

All 20 files in the rejected proposal's manifest were also rechecked unchanged. No prior failure record was replaced with a passing result.

**Publication-byte and occurrence verification**

The independent verifier checked the exact source hashes, output paths, argv arrays, IDs, finished/zero-exit status, artifact records, and baseline/golden comparisons for **169 programs per generation**, 338 retained compiler records. No compiler record was rerun. Actual retained bytes prove **338 A/B UPLC/map pair equalities** and **169 baseline UPLC identities**.

Both complete proposed patches were reconstructed in memory using the actual before/after content and exact unified-diff ordering, including missing-final-newline markers. The reconstructed map patch is exactly 6,616,408 bytes with the reviewed hash. The separate code patch reconstructs exactly as the addition of one checker script. No patch was applied.

| Independently reproduced map delta | Result |
|---|---:|
| Changed tracked paths | 251 |
| Example maps | 83 |
| Golden fixture candidate maps | 84 |
| Proposed golden peers | 84 |
| Unique changed generated maps | 167 |
| Changed files modifying only `mappings` | 134 |
| Changed files modifying `mappings` and `names` | 117 |
| Tracked changed-map bytes before / proposed after | 3,425,127 / 3,413,792 |
| Changed occurrences, excluding duplicate golden peers | 74,288 |
| Occurrences with unchanged / changed names | 71,787 / 2,501 |
| Occurrences with changed / unchanged source positions | 74,258 / 30 |
| Changed occurrences with a new non-null / null name | 33,643 / 40,645 |

Only `mappings` and `names` change. JSON field inventories, version 3, source arrays, and exact output `file` identities remain correct. An independently written stream VLQ decoder agreed with the historical decoder on **676 map documents**: baseline, repaired A, repaired B, and rejected candidate, for each of the 169 outputs. All generated-coordinate sequences and segment counts agree. The 169 repaired maps pass the unchanged physical-source and generated-position validators. Every one of the 74,288 supplied occurrence records and every transition in the proposed occurrence manifest was matched to independently decoded tuples, emitted bytes, and physical source lines.

Direct rejected-to-repaired comparison confirms **163 changed maps and 3,548 changed occurrences**, with unchanged UPLC and generated coordinates throughout. All 247 paths from the old patch remain in the new scope. The four newly changed paths are minimal_test compact/pretty maps and their golden peers. The two remaining defects below are **unchanged occurrence tuples between the rejected and repaired candidates**. A review restricted to the 3,548 repair-only transitions would miss them.

Positions and hashes establish the exact payload and scope. They do not prove that the source at a valid position produced the mapped operation.

**Finding M1 — the COUNTER initializer is assigned to the independent TOTAL producer (publication blocker)**

All source and generated coordinates in this report are zero-based Source Map v3 line and byte-column. Editor line numbers are one greater.

In `test/golden/sourcemaps/perform_until_test/perform_until_test.cabol`:

```text
26:11  MOVE 0 TO COUNTER.
27:11  MOVE 0 TO TOTAL.
30:11  PERFORM UNTIL COUNTER > LIMIT-VALUE
```

The retained UPLC calls the loop with two independent zero arguments:

```text
[loop_1_1916 (con integer 0) (con integer 0)]
...
(lam self_1903 (lam COUNTER_1904 (lam TOTAL_1905 ...)))
```

The emitted lambda parameter order independently establishes that the first zero initializes COUNTER and the second initializes TOTAL. The review's Python control finds this exact call and parameter order in both layouts and binds each captured argument to its decoded map occurrence. Equal numeric value is not used to infer ownership.

| Occurrence | Compact generated | Pretty generated | Baseline owner/name | Repaired owner/name | Assessment |
|---|---|---|---|---|---|
| Segment 267, initial COUNTER | 0:1862 | 48:125 | 26:11, `COUNTER` | 27:11, `0` | Incorrect: points to `MOVE 0 TO TOTAL` |
| Segment 269, initial TOTAL | 0:1878 | 48:141 | 26:11, `COUNTER` | 27:11, `0` | Correct producer statement; useful paired control |

The rejected candidate has the same repaired tuples at both occurrences. Thus the repair fixes the TOTAL attribution but leaves a COUNTER regression relative to the tracked baseline. This affects two unique generated occurrences and both proposed golden peers. The initial COUNTER must retain its COUNTER producer, or a deliberately selected actual loop-use site under an explicit policy; the unrelated TOTAL assignment is neither.

The static source path explains the remaining seam. `transform.ml:1986-1988` wraps a whole statement, while scalar MOVE at `2052-2061` binds a raw operand value inside that wrapper. `transform_stmts` sequences the following statement inside the previous statement's term and has a special PERFORM-with-rest route (`3698-3716`). `transform_perform.ml:439-441,472-488` passes accumulator initializers in the emitted parameter order. CPS `optimize.ml:133-140,354-364` substitutes simple RHS values under existing nested location wrappers before UPLC generation. A producer represented only by an enclosing earlier statement is not attached to the raw constant replacement at that step. UPLC code generation then chooses the nearest remaining wrapper (`codegen_textual.ml:251-261`). This source inspection identifies a provenance boundary to repair; it is not a claim that I captured or executed a new CPS trace.

The approved UPLC substitution change correctly preserves constant wrappers **once those wrappers exist**. It does not establish preservation of an earlier scalar producer through every CPS substitution. These loop arguments are not a fold combining distinct producers, so the conservative folding limitation does not explain this error.

**Finding M2 — authored EVALUATE bounds lose their available statement/range ownership (publication blocker)**

In `test/golden/sourcemaps/evaluate_range_test/evaluate_range_test.cabol`, MAIN-LOGIC is at 23:7, EVALUATE SCORE at 25:11, and the three authored ranges are on lines 26, 28, and 30:

```text
WHEN 0 THRU 49
WHEN 50 THRU 79
WHEN 80 THRU 100
```

The six literal bounds occur as operands of retained `lessThanInteger` comparisons against the unwrapped SCORE value. Independent regex captures bind each emitted comparison operand to its segment. These are authored bounds, not protocol tags or a folded result with multiple producers.

| Literal | Segment | Compact generated | Pretty generated | Authored range line | Repaired owner/name |
|---|---:|---|---|---:|---|
| 49 | 313 | 0:2158 | 52:149 | 26 | 23:7, `49` |
| 0 | 393 | 0:2577 | 59:164 | 26 | 23:7, `0` |
| 79 | 486 | 0:3083 | 66:151 | 28 | 23:7, `79` |
| 50 | 566 | 0:3502 | 73:166 | 28 | 23:7, `50` |
| 100 | 659 | 0:4007 | 80:153 | 30 | 23:7, `100` |
| 80 | 739 | 0:4418 | 87:166 | 30 | 23:7, `80` |

All twelve compact/pretty occurrences incorrectly point to the paragraph. The baseline gave the five nonzero bounds the enclosing EVALUATE statement at 25:11; zero had the unrelated RESULT MOVE at 27:19. The rejected candidate already contains the same paragraph collapse as the repaired candidate. There are positive corrections elsewhere in this fixture, such as removal of false RESULT identity from protocol zeros; those do not establish the authored bound owners.

The source directly shows discarded available location information. `parser.mly:1639-1643` creates a located `RangeCond`. `transform_evaluate.ml:70-85` constructs both synthetic arithmetic operands and comparison/combined conditions with `dummy_loc` and does not use `value_or_cond.loc`. `transform_expr.ml:1555,1660` carries those expression/condition locations. `codegen_textual.ml:252-253` replaces the inherited origin when entering a nested located term, and `backend/compile.ml:193-205` removes origins outside the exact source inventory. Structural propagation then supplies fallback positions. This is a verified source path consistent with the observed loss, without a fresh compiler run.

A bounded repair should preserve the authored range location, or at minimum the actual EVALUATE statement, through desugaring. It should not invent a paragraph owner. The read-only semantic control accepts the enclosing EVALUATE site as well as the matching authored range/literal sites; even that conservative allowance rejects every observed 23:7 tuple. No public source-map schema change is implied.

**Finding D1 — correct the minimal_test explanation in a successor report (nonblocking narrative error)**

The author report says that “THalt emits a delay around that producer.” In the pinned source, `codegen_textual.ml:438-440` makes THalt return its generated child. The delay is introduced by the surrounding TIf lowering at `361-376`; the printer's structural propagation gives that delay its located unit child's source. This does not invalidate the minimal_test map change. The successor report should describe that actual path. The frozen report was left untouched.

**Supported ownership cases and retained limits**

The source and operation review supports the author's original 58 controls, independently bound to retained bytes. In particular:

- Static/dynamic MOVE constants 42/99 feed the `iData`/list update builders at `transform_utils.ml:319-349,370-380`. Their source statements remain separate from the equal-valued comparison operands at the IF uses. Both layouts pass, and four swaps that preserve the provenance multiset reject.
- INSPECT/SEARCH list producers 5/11, 20/10/5, and 17/11/7 retain their separate MOVE statements rather than later IF/WHEN conditions. Additional review covers **all four `iData 7` constants per layout** in inspect_all_test: the needle at segment 668 belongs to INSPECT 37:11; segments 736, 996, and 1128 belong to MOVE lines 36, 34, and 32. Bracket ancestry binds the first to the emitted `needle_...` parameter and the others to their `lu_newd_...` parameters. `transform_validate.ml:1430-1471` independently distinguishes the needle conversion from list updates. This accounts for all eight members of the exact `lu_acc_32` → `7` name class.
- The three size_error protocol zeros in each layout belong to the generated entry preamble at 29:7 and name `0`. `transform.ml:4674-4708,4816-4838` constructs them from protocol tags. They do not read WS-OVERFLOW-FLAG.
- The two test_replace_directive comparison operands retain distinct physical IF sites 35:14 and 35:30, with literal name `12345`. Paragraph collapse rejects. COPY/REPLACE physical files and exact transitions remain pinned; no generalized physical-source rewrite was introduced.

Every one of the four baseline-to-candidate always_accept transitions was inspected in **both layouts**:

| Segment / role | Compact | Pretty | Baseline source | Repaired source |
|---|---|---|---|---|
| 35, CONTRACT_TRANSACTION binder | 0:234 | 6:20 | 22:7 | 12:10 declaration |
| 423, SCRIPT_INFO decoding application | 0:2596 | 60:74 | 17:10 | 22:7 preamble |
| 424, unConstrData builtin | 0:2597 | 60:75 | 17:10 | 22:7 preamble |
| 426, SCRIPT_INFO variable use | 0:2620 | 60:98 | 17:10 | 22:7 preamble |

The separate CONTRACT_TRANSACTION use, segment 652 at compact 0:3782 / pretty 81:52, remains at preamble 22:7. Declaration/use precedence is supported by `span_final_complete.ml:169-178,266-275` and the entry wrapper in `transform.ml:5565-5569,5602-5605`. The generated application and builtin inherit the operand's preamble source. These eight changed and two retained occurrences are supported; blanket declaration relocation would be wrong.

All seven selected NFT helper-zero occurrences at generated columns **3485, 5448, 7246, 8424, 8999, 9128, 9399** were inspected. The first two initialize the INSPECT walkers at 57:11 and 49:11. The next three are protocol tag checks at entry 46:7. The last two are SELECT/UTXO construction helpers at ENVIRONMENT 14:7. The generated entry/ENVIRONMENT policy is explicit in `transform.ml:5602-5624`. They are not seven reads of `MOVE ZERO TO WS-COUNT` at 56:11. Only these seven of the 54 WS-COUNT → 0 occurrences received completed operation-bound ownership controls here.

There are exactly **2,171 COMPUTE → null** changes. Declaration-only CLI facts at `cabol.ml:225-238` no longer supply the old global `_compute_expr_` marker to the printer's multi-argument builtin heuristic. The reviewed AMM comparisons at compact 0:2346 and 0:2699 are respectively WHEN and IF operations, not the unrelated first COMPUTE. The real multiplyInteger at 0:3941 retains the authored arithmetic expression at 221:30. These three controls support removal of those false labels and preservation of that real expression. They do not prove the other 2,168 replacement locations.

The new minimal_test scope is supported. GO-BACK at 13:11 produces THalt VUnit under its statement location; the located unit survives generation/rewrites, and the enclosing branch delay inherits that source. Segments 255/256 are compact 0:1799/0:1806 and pretty 46:167/46:174. Their names remain null/`?`; neither belongs to MAIN at 12:7. This validates four changed occurrences and the four newly proposed map/peer paths, subject to the narrative correction above.

The independently approved distinct-producer folding rule remains conservative: a new constant inherits a common nearest **complete location record** only when both operands have that same record. Distinct/one-sided producers do not justify choosing one operand's exact source; an existing enclosing origin can survive, and otherwise structural fallback can remain. This review neither solves nor certifies precise ownership for all such results. M1 and M2 are not uses of that exception: they involve distinct initial arguments and unchanged authored comparison literals, respectively.

**Exact semantic coverage; unreviewed classes remain**

There are **82 distinct operation-bound semantic occurrences** in this review: the author's 58 independently inspected controls plus 24 new controls. **68 are supported; 14 have confirmed incorrect owners.** Of those 82, **80 are changed occurrences** in the 74,288 delta, and two are unchanged positive variable-use controls. Thus **74,208 changed occurrences were not individually adjudicated for ownership**. They all received byte/tuple/position verification. Representative context for all 30 name-change classes was screened, but screening and exact manifest membership are not a completed ownership proof.

The table gives exact per-class occurrence coverage, counting compact and pretty separately and excluding duplicate peers. A zero means no completed operation-bound adjudication in that class; it does not mean that the whole class is wrong or exempt. Partial coverage does not approve the remaining members.

| Name transition | Full count | Operation-bound occurrences reviewed |
|---|---:|---:|
| WS-COUNT → 0 | 54 | 7 |
| COMPUTE → null | 2,171 | 3 |
| WS-NEW-PHASE → 1 | 16 | 0 |
| WS-NEW-OUTCOME → 2 | 4 | 0 |
| WS-PAID → 0 | 12 | 0 |
| WS-SIG-COUNT → 0 | 4 | 0 |
| VAL-X → 1 | 2 | 0 |
| upd_newd_24 → 99 | 4 | 4 |
| WS-IDX → 2 | 4 | 0 |
| lu_acc_24 → 42 | 4 | 4 |
| INDEX → 1 | 12 | 0 |
| RESULT → 0 | 8 | 2, both incorrect authored bounds |
| RESULT → 1 | 2 | 0 |
| lu_acc_32 → 7 | 8 | 8 |
| lu_acc_77 → 5 | 2 | 2 |
| lu_head_37 → 11 | 2 | 2 |
| WS-MINTED-ASSET-COUNT → 0 | 14 | 0 |
| WS-TOTAL → 0 | 14 | 6 |
| COUNTER → 0 | 16 | 4: two incorrect COUNTER, two correct TOTAL |
| lu_suffix_50 → 15 | 10 | 0 |
| WS-FOUND → 1 | 76 | 0 |
| WS-FOUND → 0 | 36 | 0 |
| lst_64 → 20 | 2 | 2 |
| lu_head_33 → 10 | 2 | 2 |
| lu_newd_27 → 5 | 2 | 2 |
| lu_suffix_50 → 13 | 10 | 0 |
| lst_64 → 17 | 2 | 2 |
| lu_head_33 → 11 | 2 | 2 |
| lu_newd_27 → 7 | 2 | 2 |
| WS-TEST-VALUE → 12345 | 4 | 4 |

Ten further incorrect range-bound occurrences have unchanged literal names and therefore sit outside the name-change classes. Most of the 71,787 changes with unchanged names involve variable uses, binders, structural applications/lambdas/delays/forces, builtin spans, constants, or fallback propagation. Selected instances were reviewed above; their full cross-program ownership was not proved. Exact position-preserving manifests alone cannot discharge those classes. The retained controller 40-positive/44-negative evidence was useful corroboration, not a substitute for this source inspection or the newly found counterexamples.

**Separate checker assessment and fresh controls**

The complete proposed checker source and its unmodified paired test driver were read. The checker:

1. Requires an externally supplied manifest SHA256, rejects different manifest bytes, requires the exact schema tag, and pins the publication patch bytes. It separately pins the baseline historical checker before importing its decoder and position helpers.
2. Requires the exact 169-map inventory and unique snapshot paths. It rejects missing/extra candidate file or symlink paths; verifies every inventoried baseline file's size/hash and every candidate file's expected hash; and checks symlink type/target. Only declared generated map paths receive candidate hashes. Physical sources, COPY inputs, UPLC, and retained golden peers remain otherwise immutable.
3. Binds each map to exact baseline/candidate hashes, stable source arrays and field inventory, exact `file`/UPLC identity, pinned source/output argv, and byte-identical baseline UPLC. Only `mappings`/`names` may differ. At every ordinal it requires unchanged generated coordinates, the complete listed old/new tuple, or exact equality when no transition is listed. Duplicate, out-of-range, redundant, missing, extra, or altered transitions reject.
4. Reconstructs and compares the exact proposed tracked projection, validates physical and generated positions, and checks the selected controls' complete tuples, source lines, and emitted suffix bytes. The corrected suffix check uses the whole generated buffer and includes newline-spanning evidence. It does not normalize names, coordinates, filenames, or operation classes.
5. Returns “exact proposal consistency PASS; no acceptance or promotion.” No map, golden, existing audit, Make/Dune gate, or acceptance policy is changed by its patch.

The original 58-positive/201-negative driver normally writes `paired-controls.json` and `final-full-audits.json` inside the frozen dossier. I ran its unchanged source with **only those report writes intercepted in memory and saved to the independent evidence directory**. Compiler calls were not involved. All **259 result records match the retained records exactly**. Both standalone A/B checker subprocesses passed, in approximately 4.83 and 5.74 seconds, each with a 120-second bound. The driver's original expected owners and negative controls were not edited.

The 201 negatives include occurrence-level wrong-owner checks, emitted anchor mutations, equal-value owner swaps with unchanged provenance multisets, unlisted/omitted/duplicate/out-of-range transitions, wrong known source filenames, name erasure/relocation, source-wide coordinate shifts, generated-position changes, and wrong pins. Some operate below the file-hash boundary in memory; they must not be described as 201 complete filesystem mutation audits.

I added **25 independent negative controls** using virtual reads or in-memory tuples, with no retained-tree mutations. They reject altered candidate/baseline source, altered UPLC, candidate/baseline map bytes, an immutable golden peer, the actual `copybooks/test_suppress.cpy` payload, historical checker changes, altered patch/manifest bytes, missing source/map/UPLC paths, an extra candidate path, file-to-symlink and symlink-target changes, a suffix mutation **after a newline**, and four independently decoded equal-value swaps. The exact rejection diagnostics are preserved.

I also tested the stated boundary: an unused extra file in the **baseline** tree passes. The checker enumerates the candidate path set and verifies all inventoried baseline inputs; it does not enumerate/reject unrelated baseline additions. Such an unused extra path does not alter this proposal's source/output/occurrence binding. This is a scope limit, not a blocker for the stated exclusive archived-tree contract. The independent dossier verification here checked both baseline and candidate path sets exactly. Permission bits, ownership metadata, empty directories, concurrent tree mutation, arbitrary newly supplied manifests, and historical compiler execution are not certified by this checker.

The source-head/build-head/CLI fields in the manifest are trusted, externally pinned attestations; the checker does not independently rebuild or resolve those Git commits. This review separately checked their byte association as described above. A caller's newly chosen manifest hash is not an approval credential.

The new M1/M2 semantic probes demonstrate the central distinction: **all 14 wrong current tuples pass `validate_occurrences` against this frozen manifest**, while correcting each tuple in memory makes the checker reject it as a different proposal. The independent semantic predicate rejects the wrong tuple and accepts the reference producer. That is correct checker behavior for a rejected manifest, and it rules out treating its green result as source ownership approval. A successor map proposal needs a successor manifest and independent review; no blanket exemption is justified.

**Historical audit remains unchanged and failing**

The historical checker bytes remain SHA256 `b80e1395aef061d191a9fca05827e194bb265d2308f75de9e6c9024f42012319` in the baseline, both candidate trees, and controller repository. The unchanged historical command was rerun read-only from generation A:

```text
timeout --kill-after=5s 120s python3 -B scripts/check_golden_sourcemap_candidates.py --root test/golden/sourcemaps --require-changes
exit 1
source-map candidate audit: FAIL: test/golden/sourcemaps/always_accept/always_accept.pretty.uplc.map: original source/name provenance differs from the exact physical-source repair (missing=4, unexpected=4)
```

Its exit/stdout/stderr exactly match the retained historical failure. This was not relabeled green or replaced by the new checker. The narrow historical provenance multiset policy and the new exact occurrence consistency policy remain separate; neither supplies missing semantic approval.

**Commands, results, and retained independent evidence**

Evidence directory: `/private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence`.

The substantive fresh review commands were sequential. Every Python command had a wall-clock bound of 120 seconds or less; review scripts also arm a 120-second alarm. No heavyweight concurrency occurred.

```text
timeout --kill-after=5s 120s python3 -B /private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence/verify_exact.py
exit 0; 48.36s; complete pins/inventory/bytes/patch/decoder/occurrence reconstruction PASS

timeout --kill-after=5s 120s python3 -B /private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence/rerun_paired_readonly.py
exit 0; 58 positive + 201 negative; exact retained 259-record equality; A/B full audits PASS

timeout --kill-after=5s 120s python3 -B /private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence/check_checker_readonly.py
first exit 1: reviewer harness assumed a nonexistent fixture-local COPY path
final exit 0; 25.29s; 25 independent rejections, baseline-extra scope observation, exact historical failure retained

timeout --kill-after=5s 120s python3 -B /private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence/verify_semantic_findings.py
exit 0; 1.01s; 24 additional operation-bound observations: 10 supported, 14 incorrect

timeout --kill-after=5s 120s python3 -B /private/tmp/cabol-completion-20260908/repaired-publication-independent-astra-evidence/final_verify.py
exit 0; 1.38s; 590 source/config paths, 236 cached build copies, native CLI, and all 737 frozen evidence entries preserved
```

The first independent harness failure is preserved with the original harness bytes in `check_checker_readonly-first.py` and `checker-first-harness-failure.txt`. The sole correction selected the actual retained COPY path `copybooks/test_suppress.cpy`; no checker logic, expected rejection, or frozen file changed. Exploratory reads of guessed nonexistent filenames were resolved by scoped file search and were not counted as validation.

The two exact standalone checker argv arrays, exits, stdout/stderr, and elapsed times are retained in `rerun-final-full-audits.json` and `paired-readonly-rerun.json`. Each invokes the proposed script with `--baseline-root` pointing to the frozen baseline, `--candidate-root` pointing to generation A or B, the exact occurrence manifest and externally supplied `c20c2d...` SHA, and the exact map patch, under `timeout --kill-after=30s 120s python3 -B`. The outer read-only runner is separately bounded. The retained author first-checker failure and newline correction evidence were checked as frozen files; neither was overwritten.

Evidence contents:

- `verify_exact.py`, `verification.json`: independent decoder, Git/baseline/archive binding, 737/251/676 inventories, A/B identities, exact patch reconstruction, all 74,288 occurrence checks, and name-class counts.
- `direct-rejected-to-repaired.json`: all 3,548 independently decoded repair-only occurrence differences, with source and emitted context.
- `rerun_paired_readonly.py`, `rerun-paired-controls.json`, `rerun-final-full-audits.json`, `paired-readonly-rerun.json`: unchanged 58/201 controls, redirected reports, and exact A/B commands/results.
- `check_checker_readonly.py`, `checker-independent-controls.json`: 25 extra rejection controls, baseline-extra scope observation, and the unchanged historical audit rerun.
- `verify_semantic_findings.py`, `semantic-findings.json`: exact generated argument/comparison captures, all 14 remaining errors, their correct paired controls, 82-occurrence coverage, and per-name-class review counts.
- `reviewed-source-excerpts.txt`: actual source hashes and numbered passages for the reviewed lowering, optimizer, printer, parser-location, and source-boundary paths.
- `final_verify.py`, `final-preservation.json`: final source/build association, historical checker hashes, frozen input preservation, and controller state at the final read.

Dune, compiler/evaluator tests, fresh A/B generation, Flat/CBOR/cost generation, backend/frontend suites, performance experiments, final composition, and PREP_CEK qualification were deliberately not run under this review's restrictions. Their absence does not weaken the observed byte/ownership counterexamples; it limits any claim about a future source correction or executable behavior.

**Concrete next step**

Keep this exact map patch and occurrence manifest unaccepted. Prepare one bounded source repair with paired tests for (1) two equal-valued scalar MOVE producers feeding distinct loop parameters, and (2) EVALUATE value/range desugaring retaining its available source location. Preserve the 58 original ownership controls, the new equal-valued INSPECT controls, and the conservative distinct-producer folding rule. Check exact unchanged UPLC and meaningful positive/negative owner cases before claiming a fix. Source changes and their execution belong to the controller's separately scheduled implementation/review workflow, not this read-only review.

After that source repair is independently reviewed, regenerate the exact 169-program A/B proposal, retain the rejected evidence, produce new map/occurrence hashes, correct the THalt explanation, and perform a fresh source-aware publication review. The checker source can remain a separate approved consistency-tool proposal, but its current manifest cannot be adopted as an ownership approval. Supervisor artifact acceptance remains a later, separate decision.

This detailed report is a standalone file. The final conversational response is separate and must not replace these report bytes.

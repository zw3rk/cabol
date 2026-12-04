**Independent bounded continuation-delta source/correctness review — 2026-09-08**

**Disposition: REQUEST CHANGES for exact candidate `6cd19287b129c914e7eacad9727b1698ebfcabbe`. Source approval is withheld.** The repair fixes the reported R1 wrapper-chain cases and R2 appended DISPLAY example, including the retained native dummy-wrapper failure. However, it treats internal continuation work as if it were an appended later statement. This loses valid authored uses. Actual retained candidate maps contain six regressed scalar occurrences across both layouts: the dynamic array write index and two Hydra PHASE replacements per layout. Their application and builtin spans account for twelve further changes. All **18** changed O1 tuples are independently bound to these operations.

This is a source-correctness finding supported by source construction, actual retained CLI output/map bytes, and a separately labeled Python source-step characterization. This reviewer ran no Dune, compiler, native test, CLI executable, or evaluator. The native slot remained reserved to the author. The 136 retained executable pairs are byte-identical; the finding concerns source ownership, not a demonstrated runtime behavior change.

This written disposition does not apply a source change or accept a map, golden, occurrence manifest, build artifact, or publication proposal. No source/test edit, integration, commit, push, provider dispatch, or additional agent occurred. All169 maps, current40 qualification, Wave 6, installed-interface qualification, and PREP_CEK remain later gates.

**Exact scope and preserved inputs**

Worktree: `/Users/angerman/Projects/zw3rk/cabol-scalar-continuation-origin-repair-20260908`.

Base: `677b2bef329a8f2aa61aca252620e363000d6804`, tree `7936880d8b7b1d0225a648b715327b1e322c5e28`.

Candidate: `6cd19287b129c914e7eacad9727b1698ebfcabbe`, tree `c36f4e3de049dc9a25b5654c09cb75dfe5c63b84`.

The exact delta contains two commits: RED tests `818ebd1f3`, then source/test repair `6cd19287b`. It changes only `src/cps/optimize.ml` and `test/backend/test_cps_producer_seams.ml`: 144 insertions and 17 deletions. The worktree was clean at review entry and remained on the frozen candidate.

The applicable root AGENTS.md/CLAUDE.md and personal global rules were read. Ancestor and scoped directory checks found no applicable CONTEXT.md through `src/cps`, `src/uplc`, `test/backend`, or `test/cps`. The direct Astra-only, no-additional-agents instruction and native scheduling restriction were followed. Review stayed within shared CPS, the relevant lowering/codegen/printer paths, local tests, and the retained selected-source evidence.

The prior full report was read and preserved byte-for-byte with its required SHA256:

`M1-M2-CPS-PRODUCER-INDEPENDENT-ASTRA-REVIEW.md` — `2309fd552a37f8b557bb137a9afedc27a1cbae7745aee6208e588969bfbc0e8a`.

The earlier report's Python-only reproduction limit remains intact. The subsequent actual native diagnostic in `m1-m2-native-scope-diagnostic` is separate evidence. Every file in that diagnostic matches the author's retained `native-red` copy.

Reviewer evidence: `/private/tmp/cabol-completion-20260908/m1-continuation-delta-independent-evidence`.

At the retained author snapshot, **2026-09-08 07:00:16 UTC**, the author had not yet supplied `MANIFEST.json` or `REPAIR-REPORT.md`. The reviewer preserved all **1,173 then-present files, 48,250,678 bytes**, under `retained-author-evidence`, and recorded actual sizes/hashes in `author-snapshot-inventory.json`. The source and evidence review therefore does not claim an author-sealed dossier or a review of a still-unwritten author report. Missing sealing/report data was requested through `CHECKPOINT.md`. The demonstrated source regression is sufficient for this disposition without waiting for formatting or a new native run.

**Blocking finding R3 — internal continuation work loses its authored statement (P2)**

Primary location: `src/cps/optimize.ml:370–375`, especially `walk use_origin cont_body` at line 374. Related propagation: lines 367–369, 381–382, and 393.

The wrapper walk keeps two contexts: `origin`, the nearest real location in the current leading wrapper chain; and `use_origin`, the context outside that chain. For every TLetCont, it sends the entire `cont_body` through the outside context. The comment correctly says the continuation *can* contain subsequent statements. That does not establish that its whole body belongs to subsequent statements. Lowering also uses TLetCont for intermediate work within one authored statement.

The new leaf rule then pins the free scalar to that outside context, or to its producer when the outside context is empty. This makes the lost authored location persistent through substitution and nearest-origin codegen. Variable binding scope remains correct; source ownership scope does not.

**R3a: actual dynamic array write index**

`test/golden/sourcemaps/array_assign_dynamic_test/array_assign_dynamic_test.cabol` contains:

```text
       01 WS-IDX PIC 9(5) VALUE 2.
...
           MOVE 99 TO NUMS(WS-IDX).
           IF NUMS(WS-IDX) IS NOT EQUAL TO WS-EXPECTED
```

`transform.ml:2072–2086` passes the authored destination index to `ListUpdate.update_at_dynamic_index`. `transform_utils.ml:380` first lifts the new value through `bind_primop PIData`. Its continuation constructs the updater and, at lines 426–432, subtracts one from `idx_term` before calling it. That index calculation is part of the MOVE. The actual appended next statement is the separate `body` argument at line 431, inside the destination binding.

While annotating the WS-IDX scalar, the new TLetCont branch drops the MOVE wrapper before reaching this internal `PSub`. The free index therefore gets the declaration fallback. The previous candidate mapped this occurrence to the actual MOVE use.

The emitted operation was parsed and its result bound to `upd_zi_40_3153`, used as the index in `[upd_at_21_3152 NUMS_21 upd_zi_40_3153]`. This distinguishes the write from the equal-valued read index, which is bound to `fnd_zi_62_3168`. Both layouts have the same operation/segment identities.

| Layout | Literal segment / generated position | Correct old owner | Wrong candidate owner |
|---|---|---|---|
| compact | 492 / 0:2938 | MOVE at 33:11 | WS-IDX declaration at 14:10 |
| pretty | 492 / 77:143 | MOVE at 33:11 | WS-IDX declaration at 14:10 |

All coordinates in these map tables are zero-based. The name remains `2`. Application segment 489 and builtin segment 490 move with that literal in each layout. The read-index literal at segment 327 retains its authored IF operand owner at 34:14 in both layouts and supplies a passing control. Equal numeric value was not used to establish operation identity.

**R3b: actual Hydra PHASE replacement inherits a preceding IF**

`examples/complex/hydra_channel.cabol` has a common continuation containing:

```text
           IF WS-OUT-COUNT IS NOT EQUAL TO 1
              REJECT BECAUSE
                 "must produce exactly one continuing head output"
           END-IF.
           ASSERT OUTPUT 0 AT SCRIPT-HASH HEAD-SCRIPT.
           ASSERT OUTPUT 0 HAS-DATUM FROM HEAD-DATUM
              REPLACING PHASE BY WS-NEW-PHASE
```

The PHASE scalar is used by the datum ASSERT. The earlier IF reads WS-OUT-COUNT and does not read or produce WS-NEW-PHASE.

`transform_validate.ml:740–778` selects the replacement operands. Lines 821–857 lift each field, and lines 887–895 chain those lifts. Earlier fields from HEAD-DATUM use internal TLet bindings before the PHASE lift. Sequencing at `transform.ml:3707–3711` and `transform_utils.ml:103–115` retains the preceding IF wrapper around its success continuation. In `scalar_substitution_uses`, TIf passes that inherited use context into its branch; resetting internal binding/continuation work to the outside context can therefore restore this old IF location. The new line 382 pins it at the scalar leaf. This explains why the candidate selects the IF, rather than the actual ASSERT or the scalar producer.

The reviewer parsed each changed `(con integer 1)` as the argument to `iData`, resolved its exact `adatum_f_552_*` binder, followed the `mkCons` bindings into the `constrData` field list, and verified that it is **field 5 of 8**. The source declaration names that field PHASE and the ASSERT replaces it with WS-NEW-PHASE. These are not the IF's equal-valued comparison operand or a protocol tag.

| Layout | Literal segments | Correct old owner | Wrong candidate owner |
|---|---|---|---|
| compact | 1532 and 4348 | datum ASSERT at 222:11 | preceding IF at 217:11 |
| pretty | 1532 and 4348 | datum ASSERT at 222:11 | preceding IF at 217:11 |

The compact generated positions are 0:9751 and 0:26018; pretty positions are 199:189 and 533:193. Names remain `1`. Each literal's surrounding iData application and builtin change too: segments 1529/1530 and 4345/4346 in each layout.

Thus six bad literal owners plus twelve associated structural tuples account for **all 18 O1 changes**. The unchanged printer's `span_tree_enhanced.ml:146–201` propagates a located descendant to its application, then to an unlocated builtin. This is consistent with the three-node groups; it is not a separate constant-folding change.

`regression-operation-controls.json` contains six exact positive/wrong-owner pairs. The positive owner is independently derived from source and matches the retained baseline tuple at the same emitted operation. The actual candidate tuple fails it. The two IF read-index controls pass. These are read-only checks of existing bytes; no map file or expected artifact was changed or accepted.

**Required repair and regression coverage**

Preserve authored statement/operand ownership throughout internal computation, while applying producer fallback at the true appended continuation. Cover both internal TLet work and internal TLetCont work, including the case nested under a preceding IF. Retain the R1 wrapper-chain and dummy-wrapper repairs and the R2 appended DISPLAY fallback.

Add paired failing/correct controls for the actual dynamic MOVE write index and the actual Hydra PHASE replacement, together with the surviving IF read index and direct authored operand controls. Bind expectations to operations and parsed source spans, including distinct same-valued occurrences. The 18 changed tuples must be adjudicated, rather than accepted because all positions are valid or executable bytes match. Schedule the smallest native regression checks for the successor through the controller. No public interface change or speculative helper relocation is required by this review.

**Supported source behavior and its limits**

For repeated wrappers, the new `located` recursion preserves the outside context across the whole leading chain. The nearest nonempty filename supplies the local origin; empty-filename dummy wrappers do not replace it. The optimizer's own TLocated branch now also preserves inherited origin across a dummy. Pinning an actual use at the leaf protects it from an intervening dummy wrapper. These changes support the repaired R1 cases.

For a DISPLAY-shaped TLetCont whose continuation is the appended computation, the invocation's operand retains the DISPLAY location, while the appended raw scalar falls back to its producer. A nested explicit leaf use remains authoritative. That closes the concrete R2 example, but does not justify treating internal continuation work the same way.

The helper still runs before optimizing away the suffix's bindings. It is invoked only for a raw scalar RHS of VInt, VInteger, VString, VByteString, VBool, or VUnit with an available real filename. Already located replacements and variable-alias RHS values retain their prior path. The wrapped RHS/alias test confirms that a direct authored RHS use takes its location, while a separate raw use retains the first scalar's producer. No equal-value lookup or declaration-name borrowing was added.

The binding rules agree with `substitute`: a TLet binder shadows only its body, so its RHS is still visited; TLetCont parameters shadow only `cont_body`, not the invocation; and the lambda marker recognizes wrapped function/parameter terms, leaves the binder token intact, and stops under a same-name parameter. Continuation names remain a separate namespace. `substitution_is_safe` and capture handling are unchanged. The new scalar replacements are closed, and metadata wrappers do not change free-variable sets. The existing conservative free-variable/capture behavior is not newly repaired or expanded by this delta. No new capture defect was found in the reviewed paths.

The Python annotation-seam transcription is pinned to the actual optimize.ml hash. It checks 121 leading binding-wrapper chains and four exact binder-structure controls. Of twelve named ownership cases, nine match the intended policy and three expose internal-work mismatches: internal TLetCont work, internal TLet work, and internal continuation work under a prior IF. Direct authored leaf use, dummy-wrapped use, RHS use, DISPLAY operand versus appended computation, IF condition use, and the direct INSPECT needle lift pass. Erasing its added locations leaves every characterized input term unchanged. This script is an analysis guardrail, not an execution of OCaml, optimization levels, or the complete compiler.

**Tests and retained native RED/GREEN**

The seven existing producer-seam tests are unchanged. Five new tests cover wrapper chains, located continuations, wrapped RHS/binders, actual CONTINUE-before-loop, and DISPLAY operand/appended loop. Constructor ownership checks run at O1–O3; actual loop output checks use the backend's default O1 in compact and pretty layouts. The final actual DISPLAY operand assertion inspects PTrace at the CPS optimization seam, where it exists.

The RED test commit has five assertion failures out of twelve tests, exit 1. The initial attempted repair is preserved under `green-seams.*` despite its name: it has one assertion failure and one `Not_found` error. It is not counted as GREEN. The final `green2-seams.*` result is 12/12.

The final test change adds a diagnostic printer and moves the DISPLAY operand observation from final UPLC to actual optimized CPS. The earlier final-UPLC query failed because the existing later optimizer removes the unused trace. The expected DISPLAY owner did not change; the observation seam changed. This does not prove that final UPLC retains trace behavior. All other new constructor expectations and loop controls remain byte-identical to their RED versions. No failing ownership expectation was changed to a wrong candidate owner.

The retained final sequential runs report:

| Suite | Retained GREEN |
|---|---:|
| CPS producer seams | 12/12 |
| Constant provenance | 10/10 |
| UPLC provenance | 10/10 |
| Located CPS | 13/13 |
| AST origins | 6/6 |
| Total | **51/51** |

Their source bytes match the exact candidate and current cached source copies. Actual executable lengths/hashes, full argv, cwd, exits, and stdout/stderr hashes are in `test-rules-verification.json`. Final build/run records use Dune `-j1` and sequential OUnit runners. This establishes retained source/build association; it is not an independent hermetic rebuild.

The separate native probe uses identical 3,477-byte source in RED and GREEN, SHA256 `c8919ea7619f6162af767a10aa4d5757ef8f900ef0753bdd540bbd59501f6eaf`. The old677 output reports four ownership failures: duplicate wrapper, CONTINUE wrapper, inner dummy wrapper, and appended DISPLAY. The other four ownership examples and both binder/capture assertions pass. The successor output reports all eight ownership examples and both binder/capture checks passing. All reported erased-semantics checks are true.

Both diagnostic processes exit **0**: the probe prints ownership PASS/FAIL and asserts erased semantics; it does not assert ownership equality. Therefore the old native RED is an actual printed ownership failure, not a claimed nonzero probe exit. The OUnit RED separately exits 1. Both native compile/run records use `timeout --kill-after=5s 60s`. All 124 recorded actual input pins for each side, **248 total**, were compared with current original file bytes; the old diagnostic copy was also checked byte-for-byte. Native binary pins are:

| Probe | Bytes | SHA256 |
|---|---:|---|
| old677 | 1,700,128 | `9a6aa0c96213eb96eb7aea2c22c69e0830fcc1d9e56613b8f44011ce37b4b578` |
| successor | 1,700,368 | `45dfd061939841b8d2c5e4354615ad4922b256dca9733449f1dd8e19c4debce1` |

Neither the 51 tests nor the ten-example native probe covers R3's actual internal-work occurrences. Their GREEN results do not refute this finding.

**Executable, occurrence, interface, and M2 checks**

The independent retained-byte verifier checked the complete selected matrix: **17 sources × 4 levels × 2 layouts = 136 pairs**, with **4,961,972 exact UPLC bytes per side**. All paired UPLC bytes match without normalization. All 272 retained zero-exit invocation records have the exact source hash, source path, executable path, argv, level, layout, cwd, output lengths/hashes, and map hash checked. Both map decoders agree; original/generated positions validate; all 136 generated-coordinate sequences match. No timing or evaluator claim follows from this.

The original 58 frozen occurrence controls retain their exact tuples and emitted anchors. All 86 retained positive/wrong-owner controls were checked, including the eight INSPECT controls, four M1 loop initializer controls, twelve M2 range operand controls, and four protocol controls. Four multiset-preserving array swaps reject both wrong owners. These are 86 single-owner negatives plus four swap cases, not 90 filesystem mutation runs.

Separately, the parsed operation checks reproduce 36 positive/wrong-owner pairs for loop arguments, actual range comparison operands, INSPECT needle/list-update iData arguments, ScriptInfo tag checks, and array MOVE/comparison values. Those 36 overlap the 86. The R3 verifier adds six regressed operation pairs and two passing IF read controls. **None of the author's 86 controls covers any of the 18 changed O1 tuples.** Valid positions, preserved old controls, and equal executable bytes therefore leave this ownership regression visible.

All **225 tracked source interfaces** are byte-identical between the exact base and candidate. `src/cps/optimize.mli` exists and exposes `optimize_term : Cps_ast.term -> Cps_ast.term`; it hides `scalar_substitution_uses`. No new helper export or public source signature is present. No new native visibility probe or final installed-CMI qualification was run.

M2's `transform_evaluate.ml` is byte-identical to base. Its available ValueCond/RangeCond spans and twelve actual range-operand controls remain intact. The complete retained EVALUATE range output/map tuples have no O1 delta in this comparison. The source approval boundary for M2 is unchanged; this review finds no new M2 defect.

`src/uplc/optimize.ml` is byte-identical to base. Its conservative combined-constant rule still carries an operand origin only when both nearest complete location records agree. Distinct producers, or only one available producer, do not select an arbitrary operand. Existing enclosing expression provenance can survive. R3 does not require changing that policy.

Key actual source/build pins:

| Input | Bytes | SHA256 |
|---|---:|---|
| `src/cps/optimize.ml` | 36,648 | `79571c8453a69d637b307c68c6d4cc55f903e5d1efd09c7ebce9d9fa209fbcd0` |
| `src/cps/optimize.mli` | 3,763 | `cf4d0aff5249fb9bdd75b97c83134996f9dd8867de1541c159feb70d5347d7b4` |
| `test/backend/test_cps_producer_seams.ml` | 18,685 | `5749ce0e0740547e7bf952815a0e8e0f059403e4636e1e06bd40ee4351fadd3b` |
| unchanged `src/cps/transform_evaluate.ml` | 4,111 | `3b0d107c4765f46f4f93eba44f5bc26cf02c9368f8caf6d8058dd3cba239fa4f` |
| unchanged `src/uplc/optimize.ml` | 33,683 | `64b24171065f0a2c5a430864a05e19fb4095378d17caad171f6728efb26f33ef` |
| retained baseline CLI | 15,404,376 | `a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a` |
| retained successor CLI | 15,404,616 | `9c411357c7f58ad0e8a4563d377c2cb4b95ba1742b2ff17d47a4a30a3db3d228` |

The current built CLI matches the retained successor CLI byte-for-byte. The scoped source/interface check covers 264 files and 143 present cached source copies; all match their recorded exact Git/source association. The table does not stand in for a clean reproducible rebuild.

**Reviewer commands, proof limits, and handoff**

All substantive Python checks ran with the recorded wrapper:

```text
python3 -B /private/tmp/cabol-completion-20260908/m1-continuation-delta-independent-evidence/run_review.py LABEL python3 -B SCRIPT
```

The wrapper records exact argv, cwd, UTC start, 60-second process bound, elapsed time, exit, and stdout/stderr hashes. Each SCRIPT below is an absolute path under that evidence directory and has a shorter internal alarm.

| LABEL / SCRIPT | Outcome |
|---|---|
| `verify-retained` / `verify_retained.py` | exit 0, 4.20s; source/interfaces/build pins, native input pins, all 136 pairs/272 maps, 18 exact deltas, 86 controls, four swaps, frozen58 |
| `scope-policy` / `trace_scope_policy.py` | exit 0, 0.04s; nine passing and three mismatching source-step cases, 121 wrapper chains, four binder controls |
| `preserved-operations` / `check_preserved_operations.py` | exit 0, 1.27s; 36 operation-bound positive/wrong-owner pairs |
| `regression-operations` / `check_regression_operations.py` | exit 0, 2.16s; six regressed literal pairs, two passing IF read controls, all 18 changed tuples accounted for |
| `tests-rules` / `verify_tests_and_rules.py` | exit 0, 0.32s; 51 retained GREEN tests, RED failures, source/build hashes, unchanged test expectations, applicable rules |

`inspect_changed_operations.py` also ran successfully and retains the emitted lexical bindings and constructor-chain diagnostic. Early exploratory reads named several nonexistent module/test paths; they were corrected through file discovery and are not counted as successful validation. No substantive checker failed or required weakening an expectation.

The source-step script is not a native regression test. Retained native logs were read and their inputs checked; they were not rerun. The author executable matrix was checked from actual existing output bytes; no CLI generation was repeated. No whole-campaign logs, broad lane gates, all169 regeneration, current40 qualification, map/golden update, performance measurement, final installed interface test, or acceptance audit was run. The reason for omitting native reruns is the explicit controller scheduling restriction in the review work order. No native check is essential to establish the already-observed R3 output regression.

The smallest next useful native work is a controller-scheduled paired successor regression for internal statement work, using the actual array write and Hydra PHASE operations plus the existing R1/R2 controls. Retain both the wrong-owner RED and corrected-owner GREEN, then review the exact successor source and sealed evidence. The final author report/manifest was still missing at the preserved snapshot and remains a checkpoint item; this review makes no claim to have reconciled it.

**Controller handoff:** keep exact6cd unapproved as a complete M1 continuation repair. Preserve the supported R1/R2 examples, dummy handling, binding/capture policy, M2, public interfaces, and conservative UPLC folding. Carry R3a/R3b into the already-authorized bounded successor repair. Source approval and artifact acceptance remain separate decisions. This standalone report is the written disposition; the final conversational message is separate.

Bounded scalar continuation and authored-use repair — author report

Candidate c57bd861ccaa00cc141bd82b54fd371bbcb675a7 is frozen for independent review. It repairs the native wrapper/continuation counterexamples and the actual dynamic-index MOVE and Hydra PHASE regressions. The selected executable checks pass. Source approval remains pending, including independent adjudication of the expanded O3 provenance delta. No publication map, golden, audit, or candidate patch was applied. No 169-program generation, broad qualification, deployment, push, or provider switch occurred.

Worktree: /Users/angerman/Projects/zw3rk/cabol-scalar-authored-use-repair-20260908
Branch: controller/scalar-authored-use-repair-20260908
Comparison base:677b2bef329a8f2aa61aca252620e363000d6804
Final candidate:c57bd861ccaa00cc141bd82b54fd371bbcb675a7
Detailed evidence: this directory. This report is separate from the conversational final response.

The rejected677 and6cd source worktrees remain unchanged. The original20ae95 and a4bb publication dossiers remain rejected and untouched. The full independent677 and6cd reports were read and are copied verbatim here. The6cd review arrived after its successor was already being repaired from independently reproduced native failures; it confirms both actual operation identities. Its evidence and limits are not relabeled as native execution.

Source change and actual boundary

Relative to677, only src/cps/optimize.ml, src/cps/transform.ml, test/backend/test_cps_producer_seams.ml and its Dune registration change. All 225 source interfaces retain their bytes. The supported M2 transform_evaluate.ml and all UPLC source remain unchanged. There is no public helper/signature expansion.

The private scalar walk now keeps the context outside a complete leading TLocated chain separate from the nearest real source inside it. An extra wrapper cannot turn a binding's appended continuation into a use of that binding. Empty-filename wrappers preserve an available real origin. Each scalar occurrence receives its actual use span, or the producer fallback where no use is available. TLet, continuation-parameter and lambda shadowing remain aligned with existing capture-safe substitution. Raw aliases and already located replacements retain the existing substitution route.

A continuation body can contain both work from the current statement and later appended work. The first6cd attempt handled every TLetCont body as appended work, losing valid uses. The final construction change records the reference uses that actually exist inside transform_stmt before replace_terminal_unit appends subsequent statements. Nested expression spans remain authoritative. Lambda parameter tokens remain binders. A raw TVar alias RHS stays raw, because newly locating an alias replacement would carry its earlier location into later uses. That exception preserves the existing variable provenance policy; actual primitive operands remain annotated.

This is source construction, not a value/name/coordinate relocation heuristic. Expected fixture spans come from parsed AST statements. The scalar optimizer receives actual loc records. No source names or fixture coordinates appear in the implementation. Construction is still an area for independent review: this author does not claim all possible CPS producer shapes or all frontend maps have been proved.

Recoverable checkpoints and RED

818ebd1f3 adds five regression groups against 677. Native RED: seven old tests pass, five new tests fail.6cd19287b implements the initial wrapper/continuation fix; native51 tests and 136 executable pairs pass, but the expanded map census exposes18 wrong O1 tuples. That complete attempt is frozen separately in scalar-continuation-origin-repair-evidence and is unapproved.

6a3939822 adds actual-source internal-work regressions in the successor. Native RED:12 existing tests pass; dynamic MOVE index and Hydra PHASE tests fail. c57bd861c carries the construction fix plus a variable-alias control. An intermediate version annotated raw alias RHS values and changed260 O1 tuples. A native Hydra alias assertion failed on the resulting wrong MOVE ownership. That patch, binary, map matrix and raw logs remain under intermediate-alias-*; the final source excludes raw alias RHS pinning. Final O1 delta versus677 is zero.

The exact 3,477-byte independent scope probe was compiled against retained actual libraries at677 and at the final candidate. Its old output reports four ownership failures: duplicate wrapper, CONTINUE, inner dummy wrapper, and appended DISPLAY. The final output reports all eight ownership cases and both binder/capture checks passing. Both probe processes exit0 because the original probe asserts erased semantics and prints ownership; the separate OUnit RED exits1. This distinction is preserved.

Actual source-to-operation controls

Dynamic array write: transform_stmt_body passes the destination WS-IDX operand to ListUpdate.update_at_dynamic_index. Its first PIData continuation contains the later PSub index conversion, which is still part of the MOVE. The final literal2 and its application/builtin retain MOVE33:11, not declaration14:10. The parsed emitted result binder starts upd_zi_, distinguishing it from the equal-valued fnd_zi_ read conversion. Both layouts retain literal segment492, application489 and builtin490. The unit observation originally selected the read conversion; that harness failure is retained, and the test explicitly selects the second write conversion after requiring both. The separate CLI parser resolves the actual write binder.

Hydra PHASE: replacement_for selects WS-NEW-PHASE for the fifth of eight HEAD-DATUM fields. lift_field converts it with iData; lift_all preserves field order. The parsed emitted adatum_f_* binding has four preceding field bindings. Both inlined PHASE literals belong to datum ASSERT222:11, not preceding IF217:11. Literal segments1532 and4348 plus their two application/builtin groups are checked in both layouts. These six scalar and twelve structural occurrences account for all 18 wrong6cd tuples, and all are restored.

The intermediate alias change is also guarded:30 actual CLI tuples (five variable operands and their application/builtin groups per layout) retain the ASSERT use. The native AST/map test checks six variable replacement operands per layout, including the computed deadline as well as five unwrapped aliases. Actual source spans are retained; no expected owner was changed to accept a wrong candidate.

The real CONTINUE, DISPLAY42 and DISPLAY COUNTER variants are copied from perform_until_test into exclusive scratch paths. In O1/O2/O3 and both layouts, the two loop initializers retain distinct MOVE producers;36 occurrence pairs reject the other equal-valued owner. O0 is included in executable and position checks. The DISPLAY operand is checked at its actual CPS seam because the existing later optimizer removes the unused trace; this task makes no new claim about preserving final trace behavior.

Validation and exact limits

Final sequential native tests:14 producer seams +10 constant provenance +10 UPLC provenance +13 located CPS +6 AST origin tests =53/53. Each actual cached test source matches final source bytes. Exact commands/results and executable hashes are in final-test-inputs.json and green4-*.json/stdout/stderr. Builds use timeout --kill-after=30s 900s dune build -j1 with only focused test/CLI targets. Each runner uses timeout 120s and -runner sequential. No @install, broad lane gate or fixture refresh ran.

The original17-source matrix covers O0/O1/O2/O3 ×compact/pretty:136 baseline677/final pairs,272 CLI calls. All UPLC bytes match directly. The three new source variants add 24 exact pairs and 48 CLI calls. Thus 160 exact executable pairs and 320 successful final CLI calls are measured. Each CLI has a 60s subprocess limit and each matrix a 900s outer bound. Intermediate/stale runs are retained separately and are not added to this result.

All 320 final maps pass original/generated position checks. The136 original pairs retain generated-coordinate sequences; the 24 variant pairs do too.86 existing source-aware positive/wrong-owner pairs preserve the original 58, eight INSPECT, four loop, twelve range and four protocol controls. Four multiset-preserving array swaps remain rejected. The48 construction/alias controls and36 variant controls provide further exact occurrence checks. Counts describe check cases and can overlap; they are not a whole-map ownership proof or artifact acceptance audit.

Expanded O3 census — independent disposition still required

For the 17 original sources, O0/O1/O2 have zero changed decoded tuples versus677. O3 changes 7,486 unchanged-name tuples across 12 output files and 13 source-owner classes:

array_assign_dynamic_test:110 across layouts; write-MOVE computation versus later array IF.
inspect_all_test:222; INSPECT computation versus later result IF.
nft_minting:296; two INSPECT computations versus their result IFs.
amm_pool:5168; count/sum/value CALL computations versus later result IFs.
hydra_channel:866; four count/time CALL computations versus later IF/COMPUTE uses.
vesting:824; value-paid-to-pubkey CALL computation versus later result IF.

The full tuples, names, source lines and exact class census are retained in all-level-map-tuple-census.json, O3-attribution-classes.json and O3-node-kind-census.json. Only 38 changed constant occurrences occur per layout: generated array unit/0/1, INSPECT increment1, CALL zeros/empty-byte helpers. The rest are structural, binder or variable nodes. This inventory is not an assertion that all 7,486 owners are correct.

The native shrink_probe confirms one actual mechanism in the unchanged O3 shrinker: locating an identity-continuation result preserves the produced compound's origin through inherit_locations and single-use inlining, while an unlocated result lets the later consumer supply the fallback. A nested explicit literal keeps its more precise span. All three paired cases retain erased CPS semantics. This disproves the need to infer a cause from tuple counts alone. An earlier function-position hypothesis was not established, and no function-position source change was made. The mechanism probe does not by itself adjudicate every real O3 region; the fresh reviewer must assess the 13 actual source-to-computation classes before approval.

Actual interface/source/build evidence

final-verification.json pins all tracked source bytes against c57 Git objects, matching cached compiler inputs, final native archives/CMIs and CLI. This is retained source/build association, not a fresh hermetic rebuild. parser.conflicts is the single previously proved Menhir --explain diagnostic output; its exact tracked/generated hashes are required, and generated parser/lexer bytes are compared with frozen677. There is no general stale-input allowance.

34 actual common/CPS CMIs were copied for bounded clients. Public Optimize.optimize_term and Transform.transform_program compile successfully. Private Optimize.scalar_substitution_uses fails with the exact unbound-value diagnostic and creates no negative.cmo. Optimize CMI is 11,896 bytes SHA 86cc94d9064d2b175a72cc663fac806239f0669eb73a0ca805ec6380b91666ca; Transform CMI is 1,163 bytes SHA 8c149e0c274bd5422eb0dfe771e49e797a9dcd48407353d6e56e1f2ad7f25a5e. This checks these actual interfaces, not every eventual installed CMI.

Preserved failures and corrected harness assumptions

All raw failures remain. They include: the first DISPLAY final-UPLC search for an already removed trace; the first array index query selecting the read instead of write; a missing private view helper reference corrected with a local lambda recognizer; the initial alias count omitting the computed deadline (all six span assertions passed before that count failed); copied read-only executable mode preventing refresh; a wrapper label overwriting a per-invocation JSON record, followed by a distinct-label rerun; an accidentally chained stale-binary run classified separately; a variant variable-name collision and its O1-only call-shape assumption at O2; and the initial unmeasured all-level map-identity assumption, which failed at O3 and was replaced by a complete census. None is hidden or counted as final-source validation. None changed an expected owner to a wrong program output.

Remaining boundaries

The conservative distinct-producer constant-folding rule in src/uplc/optimize.ml remains byte-identical. THalt returns its generated child; TIf introduces the delay, and structural propagation can inherit a unit child's source. The corrected D1 narrative remains in force; the old report is untouched.

No all169 generation or publication acceptance is claimed. No old audit was weakened. The next169 driver remains configuration-only pending the independently reviewed integrated compiler pin. Final source integration, the expanded O3 review, source-attested 169 A/B generation, fresh source-aware publication review and delegated artifact acceptance remain separate gates. No final-CMI, Wave 6, current40, PREP_CEK or whole-campaign completion claim is made.

Final measured association: 585 tracked source files checked against Git; 236 matching actual cached input copies; 225 unchanged source interfaces. Candidate CLI SHA256: e904af93a17d8552f4d8d042088db5233f540cc90117a1bf8ec6042c5ab27226. Baseline677 CLI SHA256: a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a. Protected frozen dossier entries checked:20 +737 +1117 +52.

# Scalar operand construction repair — author report

Source candidate `0664d8572a363e3841fc63f0496d75e0942f1389` is frozen and ready for independent review. This author does not approve its own source or any publication map. The candidate removes the c57 whole-statement use walk, preserves implicit loop initializer producers, and records dynamic index and datum-field uses at their actual construction boundaries. The focused source checks pass. Independent source review, controller integration, installed composition checks, the final169 A/B generation, source-aware publication review and delegated artifact acceptance remain separate gates.

Worktree: `/Users/angerman/Projects/zw3rk/cabol-scalar-operand-construction-repair-20260908`; branch `controller/scalar-operand-construction-repair-20260908`. The tracked tree is clean. RED commit `7a560f521` adds parsed-source terminal-loop and nested-IF regressions. GREEN commit `0664d8572` contains the bounded source fix and equivalent consumer controls. Source stays frozen while the fresh independent reviewer runs. The c57 worktree and its sealed4785-file dossier remain untouched.

This detailed report is separate from any final-message file. Evidence lives in this report's sibling `scalar-operand-construction-repair-evidence` directory. `EXACT-SUCCESSOR.patch` is the exact c57-to0664 delta. `SOURCE-REPAIR.patch` is the composed677-to0664 delta. Neither is a map or audit patch.

## Preserved finding and native RED

The full external review `M1-AUTHORED-USE-CONSTRUCTION-INDEPENDENT-ASTRA-REVIEW.md` is preserved verbatim here, SHA256 `39173821fc7c86617fadcb19a50c51910c6a733a349040d8764a090774c8c7e0`. It requests changes for c57. The38-file initial preservation includes the exact three source inputs, six compiler runs, outputs/maps, construction trace, controller ownership results, independent operation results and request/checker scripts. `PRESERVED-RED-MANIFEST.json` pins those initial copies. No reviewer file was edited.

The reviewer established that c57 rewalks an already-sequenced IF branch and treats generated accumulator initialization as an authored use. A singleton PERFORM goes through transform_stmt, but PERFORM with a suffix takes transform_perform_stmt_with_rest directly. Thus the same generated loop arguments receive different owners merely when ACCEPT is removed or the sequence is nested.

Actual compact O1 occurrence results, all coordinates zero-based:

| Source | Argument / segment | 6cd owner | c57 wrong owner | 0664 owner |
|---|---|---|---|---|
| original | COUNTER /267 | MOVE26:11 | unchanged | MOVE26:11 |
| original | TOTAL /269 | MOVE27:11 | unchanged | MOVE27:11 |
| terminal-loop | COUNTER /267 | MOVE26:11 | PERFORM30:11 | MOVE26:11 |
| terminal-loop | TOTAL /269 | MOVE27:11 | PERFORM30:11 | MOVE27:11 |
| nested-if | COUNTER /320 | MOVE27:11 | second MOVE28:11 | MOVE27:11 |
| nested-if | TOTAL /322 | MOVE28:11 | unchanged | MOVE28:11 |

The actual source files are the exact reviewer paths and bytes. The final comparisons retain their filenames, rather than compiling a renamed surrogate. All three raw UPLC outputs are identical across6cd/c57/0664. Compared with6cd, all decoded tuples are identical in each of these three O1 maps. Compared with c57, the only deltas are0/2/1. `nested-three-version-comparisons.json` records all six comparisons. Terminal arguments occur at offsets1862/1878; nested arguments at2140/2156. Their names remain `0`.

The new OUnit RED reports16 tests,14 passing and exactly two failing. The expected complete spans come from the parsed MOVE nodes. The terminal test gets the PERFORM span instead; the nested test gets the other MOVE span. These are native backend/source-map failures with exit1. The earlier initial run from an incorrect `_build` cwd encountered missing fixtures and is explicitly excluded from semantic RED. Both raw failures remain preserved.

## Construction boundary and bounded implementation

The composed delta from677 changes only production `src/cps/optimize.ml`, `src/cps/transform_utils.ml` and `src/cps/transform_validate.ml`, plus the existing shared backend test and its Dune dependencies. The optimize.ml wrapper/continuation repair is retained unchanged from6cd. Relative to c57, this successor changes transform.ml, transform_utils.ml, transform_validate.ml and the existing test. No frontend package, source interface, UPLC implementation, golden, map or metadata is changed.

The c57 local recursive `uses` walk is deleted in full. `transform_stmt` again only scopes current_stmt_loc and wraps the result. Nested child sequences are never rewalked. `Transform_perform.make_accumulator_init` continues to call transform_identifier for implicit accumulator threading; those raw initial references have no newly invented PERFORM or intervening MOVE use. Existing scalar substitution can therefore use the separate producing MOVE spans. Generated identity-return references also receive no blanket annotation, removing the previously measured widespread O3 inheritance trigger.

`Transform_utils.ListUpdate.update_at_dynamic_index` captures an `index_use` term at entry. If a real current_stmt_loc exists, it wraps only the supplied index operand with that location. The operand is used specifically in the one-based-to-zero-based PSub call. The supplied continuation, list argument, generated recursive state and binders are untouched. This shared function serves the MOVE, ADD and SUBTRACT destination paths; all three equivalent callers were inspected. ADD/SUBTRACT additionally read the existing indexed value before writing it. The new parsed-source controls check both authored update index operands and the separate later IF read.

`Transform_validate.transform_assert`, inside the generic AssertOutputDatumConstr field lifter, captures a `field_use` only for the actual PIData/PBData argument. The location is the enclosing authored datum construction. This survives the internal chain of preceding field computations. AssertOutputDatumFrom obtains its ordered fields through replacement_for and reaches the same generic lifter; this is not a Hydra/PHASE-specific branch. The existing already-Data TLet alias branch is unchanged. Integer and byte-string field consumers are both exercised. The implementation checks neither field names, values, source coordinates nor fixture identities.

Both bindings are lexical locals. No helper API, module, signature or global state is added. The existing scoped current_stmt_loc saves/restores context, including on exceptions. Empty filename locations do not create a new origin. A nested explicit operand location remains inside the new outer wrapper and remains authoritative under existing nearest-location handling. Raw alias RHS, authored explicit replacements, lambda/continuation binders, capture checks and the no-location fallback retain their existing policy. A blanket transform_operand change was deliberately avoided because it also constructs raw alias replacements.

This is an ownership repair, not an optimizer or performance change. Fresh-name generation, values, primitive operators, argument order, branch order and executable serialization are unchanged in the measured controls.

## Focused native results and exact executable matrix

Final sequential OUnit runners all exit0:

| Suite | Result |
|---|---:|
| CPS producer seams |18/18|
| Constant provenance |10/10|
| UPLC provenance |10/10|
| Located CPS |13/13|
| AST origins |6/6|
| Total |57/57|

The seam suite retains every prior scalar, wrapped RHS, dummy wrapper, binder/capture, alias, M2 range, CONTINUE, DISPLAY and source-to-operation assertion. It adds terminal/nested source controls, ADD/SUBTRACT indexed consumers, and a byte-string datum replacement variant. Original Hydra variable replacements continue to keep the ASSERT use, including the computed deadline. The byte-string test separately anchors the actual `#7374616d70` payload and the unchanged printer's `?` map-name convention.

Actual focused build:

```text
timeout --kill-after=30s 900s dune build -j1 test/backend/test_cps_producer_seams.exe test/backend/test_constant_provenance.exe test/backend/test_uplc_provenance.exe test/cps/test_located_cps.exe test/cps/test_ast_origins.exe src/cabol.exe
```

Exit0,17.594 seconds. The final test-only incremental build also exits0. Each recorded runner uses `timeout --kill-after=30s 120s <actual-test.exe> -runner sequential`, cwd `test/backend` or `test/cps` as appropriate. Exact argv, cwd, timings, stdout/stderr and final source/executable associations are in the `final-*` records and `final-test-inputs.json`. No broad build/install/full lane gate ran in this author worktree.

The original matrix retains17 sources × four optimization levels × two layouts =136 pairs. Each source is compiled by the retained677 binary and candidate binary with identical source/output configuration. Every pair is compared as raw UPLC bytes, with no normalization. That272-call run exits0 in15.742 seconds.

Nine real source variants × four levels × two layouts add72 pairs: the original/terminal/nested reviewer sources; CONTINUE, DISPLAY literal and DISPLAY use; ADD and SUBTRACT dynamic updates; and the byte-string datum replacement. That144-call run exits0 in69.290 seconds. Each variant compiler call is independently bounded60 seconds, with a process kill timer; the driver itself is bounded900 seconds.

Together:208 exact UPLC byte pairs and416 successful compiler calls. All416 maps pass original/generated position checks; all208 generated coordinate sequences are identical. These sources/configurations are a focused diagnostic matrix, not the separate169 publication plan. No evaluator/full40/installed qualification is claimed.

Candidate CLI SHA256: `d3d7b86171758ae77e38cdbe7c12e5bc69767ba0892dcb9b7343ac4e8ead57fb`. Retained677 CLI: `a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a`. The copied candidate matches actual `_build/default/src/cabol.exe` bytes. `pre-matrix-inputs.json` and `final-verification.json` associate actual source and build copies with the final source; this is a reused incremental build, not a fresh hermetic rebuild.

## Occurrence controls and complete changed-tuple census

The86 original owner controls, their86 mutated wrong-owner rejections, and four equal-value multiset-preserving swaps all pass. This includes58 original controls, eight INSPECT controls, four M1 loop controls, twelve M2 range controls and four protocol-name class controls. Their expected occurrences remain unchanged.

All18 earlier dynamic-MOVE/Hydra failures and30 prior alias-attribution controls pass at their exact emitted occurrences. `construction-controls.json` includes their operation binding and source associations. This retains the actual array write-index PSub, distinct read-index positive, PHASE field5 of the eight-field datum in both inlined constructions, and the variable aliases.

`variant-controls.json` supplies84 further source-derived expectations:72 loop-initializer occurrences across six loop variants, O1–O3 and both layouts; eight ADD/SUBTRACT read/write index occurrences at O1; four byte-string datum-field occurrences at O1. `additional-mutation-controls.json` runs the unchanged pinned occurrence predicate on all84 plus48 construction/alias controls and rejects each substituted wrong-owner tuple. Thus these are132 positive/mutation pairs, not mere checks that two expected values differ. Existing four equal-value swaps remain a separate stronger multiset negative.

Complete original136 map-pair census against677:

| Level | Changed decoded tuples |
|---|---:|
|O0|0|
|O1|0|
|O2|0|
|O3|24|

The24 changes occur only in vesting,12 per layout. All other original-matrix tuple sequences are identical to677. This supersedes no old evidence: c57's7486-tuple/13-class census and unadjudicated status remain sealed. `all-level-map-tuple-census.json` records every final delta, not an inferred all-level identity claim.

All24 remaining tuples were traced to four actual bData(empty-bytes) operations in each layout: policy and token-name lookup keys, each duplicated twice. Each operation contributes its application, builtin and constant tuple. Compact segment groups are626/627/629,675/676/678,1100/1101/1103,1149/1150/1152; pretty uses the same segment groups. Owners move from the later fee IF60:14 to the authored CALL57:11. Names and generated positions are unchanged.

The actual source CALL passes FEE-PKH, WS-ADA-POLICY and WS-ADA-NAME. `value_paid_to_pubkey` lowers the two key operands independently with lift_operand_to_data, which uses PBData for their PIC X values. value_paid_to_pubkey_lookup binds both supplied keys and feeds value_of_asset_lookup. bind_pair_lookup compares a map pair's first component to the supplied key. The policy match enters the inner token-name lookup; the token-name match unwraps the resulting amount with unIData. The checker distinguishes these actual branch paths; it does not infer key role from generated variable spelling or equal bytes alone.

The24 changed tuples are byte-for-byte the same decoded tuples already present in retained6cd vesting O3; both complete maps were compared. They are retained scalar-provenance behavior, not a new change from the targeted index/datum helper. `O3-vesting-operation-controls.json` preserves this lineage, all24 exact producer positives and wrong-IF-owner mutation rejections, and56 unchanged-consumer assertions over24 distinct tuples. The surrounding equalsData nodes do not move. The two final fee lessThanInteger operations per layout keep IF ownership; the distinct time-validation comparisons keep their existing VALIDATE owner. This author adjudicates the changed key-lift operations. It does not claim that every unchanged historical map tuple is newly reviewed.

The72 variant pairs have18 changed tuples versus677, exactly the previously known CONTINUE/DISPLAY loop-initializer corrections: one per affected O1–O3 map in both layouts. All other variant tuple sequences are unchanged versus677. Terminal/nested regressions existed only in c57, so their repaired maps again match the older baseline. `variant-map-census.json` records all72 sequences.

## Source, interfaces, preserved failures and limits

Final verification checks585 actual tracked source files against Git,236 cached source copies, all225 unchanged source MLIs, and unchanged dune-project/flake.nix/flake.lock. Source/cache equality has only the specifically proved parser.conflicts exception: tracked `f101717a58a889a03f7f7b4e7b13b533016adac676e8fdb0493993e2db306f85`, generated Menhir --explain diagnostic `461eee88df674488a218b943d4c3e7449bd53d437c438524a3733d493a0b1534`. Grammar and actual generated parser/lexer bytes match retained677; no general stale-input exclusion is used. Actual native object/archive/CMI hashes are retained.

All34 copied actual common/CPS CMIs are byte-equal to the prior c57 inputs. A real positive client using Optimize.optimize_term, Transform.transform_program, ListUpdate.update_at_dynamic_index and Transform_validate.transform_assert compiles. Three negative clients fail exit2 with exact unbound-value diagnostics for scalar_substitution_uses, ListUpdate.index_use and Transform_validate.field_use; no negative.cmo is produced. Each command is bounded60 seconds and retained in `interface/RESULT.json`. Actual ocamlobjinfo output is preserved for Optimize, Transform, Transform_utils and Transform_validate. This measures the actual bounded public interface; it does not assert final installed interface qualification.

M2 transform_evaluate and its public interface remain byte-unchanged. The UPLC optimizer remains byte-unchanged, SHA256 `64b24171065f0a2c5a430864a05e19fb4095378d17caad171f6728efb26f33ef`; the conservative distinct-producer constant-fold limitation is preserved. Correct narrative D1 remains: THalt returns its child; TIf introduces delay; structural propagation can inherit unit origin.

Preserved unsuccessful checks are not counted as GREEN: wrong initial test cwd; mistyped existing test build target; the new byte-string test's initial incorrect hex-name expectation (`?` is the existing printer convention); and the first O3 checker assumption that every lessThanInteger was a fee comparison, which failed on actual time-validation comparisons. Raw first sources/results and explicit diagnoses remain in this dossier. No wrong owner expectation, source fixture, golden, map or historical audit was normalized to pass.

The final verification also checks every manifest row in five frozen predecessor dossiers:20+737+1117+52+4785 entries. Old20ae95/a4bb publication patches and their historical audit failures remain untouched and unaccepted. The unbound169 driver preparation is separate and must receive controller-supplied final reviewed integrated source/build/compiler pins after the final composition is ready. It has not bound or executed any compiler.

This source candidate remains subject to the fresh independent delta review. No source merge, publication-map acceptance, audit adaptation acceptance, push, final qualification, Wave6 or PREP_CEK acceptance is made by this report.

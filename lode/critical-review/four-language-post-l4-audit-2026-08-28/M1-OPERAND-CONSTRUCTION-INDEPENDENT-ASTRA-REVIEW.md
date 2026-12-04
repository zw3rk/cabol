**Independent bounded CPS operand-construction review — 2026-09-08**

**Disposition: APPROVE the bounded source successor `0664d8572a363e3841fc63f0496d75e0942f1389`, with the limits below. No new blocking source defect was found.** This clears the reviewed shared CPS source closure for controller-owned composition. It does not clear the rejected `c57bd861ccaa00cc141bd82b54fd371bbcb675a7` implementation, publication maps, protected tests/goldens, audit changes, arbitrary CRC, final installed qualification, PREP_CEK, Wave 6, or a push.

The successor removes the statement-wide recursive use walk. It records only the dynamic destination-index operand and the scalar/bytes datum-field operand at their construction sites. The real source-to-CLI controls confirm that the original loop, terminal PERFORM, and enclosing IF retain the separate MOVE producers. The dynamic MOVE and Hydra repairs remain effective. The equivalent ADD/SUBTRACT and byte-field controls also pass.

**The final original matrix is not completely identical to the 677 baseline.** Its decoded tuple deltas at O0/O1/O2/O3 are **0/0/0/24**. Direct comparison removes **7,462** of the previous **7,486** O3 changes. The remaining 24 tuples are the vesting CALL's policy/name `bData` key lifts. They already exist in retained 6cd output and were independently traced to their actual lookup roles in this review. They are not changes introduced by the new index/datum construction code. All 208 retained executable pairs are equal as raw UPLC bytes.

No reviewer build, OCaml tool, compiler, evaluator, native subprocess control, additional agent, provider dispatch, source/test edit, commit, push, publication, or broad qualification ran. Native records below are **author-native** unless explicitly identified as earlier controller-native evidence. Reviewer operation checks are pure Python reads of those actual bytes. The separate construction trace is a **Python source-step characterization**, not native execution of Transform or Optimize. No additional native diagnostic was needed; none is pending for this bounded disposition. Later qualification gates remain pending and are not counted as successful checks.

The full report is this file. Reviewer evidence is separate:

`/private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence`.

The final assistant message is not this report and contains no substitute detailed report.

**The frozen source and prior rejection were checked directly.**

| Item | Exact identity |
|---|---|
| Worktree | `/Users/angerman/Projects/zw3rk/cabol-scalar-operand-construction-repair-20260908` |
| Rejected immediate base | `c57bd861ccaa00cc141bd82b54fd371bbcb675a7` |
| Source under review | `0664d8572a363e3841fc63f0496d75e0942f1389` |
| Candidate tree | `1127e33304a9285c37257a9e774e6409b65f182c` |
| RED test commit | `7a560f521` |
| Older matrix baseline | `677b2bef329a8f2aa61aca252620e363000d6804` |
| Retained continuation repair | `6cd19287b129c914e7eacad9727b1698ebfcabbe` |
| Exact c57-to-successor diff, SHA256 | `d3d3027a8297857677af2a82ef31a2744ab51b33deb5cff9e94b5ad95a297201` |

The exact diff is 11,498 bytes and changes four paths: `src/cps/transform.ml`, `src/cps/transform_utils.ml`, `src/cps/transform_validate.ml`, and `test/backend/test_cps_producer_seams.ml`. Git reports 104 insertions and 37 deletions. It matches the author's sealed `EXACT-SUCCESSOR.patch` byte-for-byte. The working tree was clean at entry and at the seal check.

The composed 677-to-successor production delta is Optimize's retained scalar wrapper/continuation repair plus the two operand-construction edits. `transform.ml` returns to its 677/6cd source. The retained test and its existing Dune dependencies complete that source closure. There is no frontend package, MLI, UPLC implementation, golden, source-map artifact, or audit edit in the successor patch. M2's `transform_evaluate.ml` and its complete interface remain unchanged.

The complete prior report was read and copied verbatim, not replaced by its disposition:

`M1-AUTHORED-USE-CONSTRUCTION-INDEPENDENT-ASTRA-REVIEW.md`, **33,070 bytes**, SHA256 **`39173821fc7c86617fadcb19a50c51910c6a733a349040d8764a090774c8c7e0`**.

Its R4 finding remains a valid rejection of c57. Its six actual source-native results remain raw counterexample evidence. Its O3 inventory was an unapproved census, not an ownership proof. Its earlier source/interface and qualification limits remain in force. This review checks the successor and does not retroactively approve the rejected walk or any earlier artifact proposal. Only the full prior report, the precise source/operation/interface dependencies used here, and current reviewed evidence were retained. The huge historical dossier was not recopied.

Applicable supplied global rules and root CLAUDE.md were read; root AGENTS.md is a symlink to CLAUDE.md. Applicable ancestor/scoped searches found no CONTEXT.md. The repository already has a Makefile. The direct bounded read-only instruction controlled this review, including the native-slot restriction and the prohibition on further agents.

**The source construction now preserves the authored/generated boundary.**

At `src/cps/transform.ml:1986`, `transform_stmt` only scopes `Utils.with_stmt_loc` and returns `TLocated (stmt.loc, transform_stmt_body ctx stmt)`. The entire c57 `uses` traversal is absent. An IF still obtains its branches by calling `transform_stmts`, but its completed child statement lists are not traversed again by an outer source-use pass. Sequence splicing still occurs through the existing terminal-unit replacement path. It does not retrospectively turn the appended suffix into a use of the preceding statement.

`transform_stmts` still sends a singleton through `transform_stmt`, and a nonterminal PERFORM through `transform_perform_stmt_with_rest`. That path difference no longer creates explicit annotations on implicit accumulator arguments. `Transform_perform.make_accumulator_init` still uses `transform_identifier` for these working-storage accumulators. Its initial references are generated threading, not authored PERFORM initializer operands. The fixed-point body's accumulator parameters bind the loop body; they do not bind the initial invocation outside the loop definition.

The retained `Optimize.scalar_substitution_uses` keeps two contexts: the origin outside an entire leading wrapper chain, and the nearest real origin inside that chain. A TLet RHS receives the latter, while its appended body receives the former. The corresponding TLetCont split preserves an invoking computation's use without assigning that origin to an appended continuation. Explicit operand locations survive this split. A raw scalar reference without an authored use can retain its own binding's producer. The helper only enters that route for raw scalar RHS values under a real source filename; already located replacements and variable aliases retain their existing substitution route.

At `src/cps/transform_utils.ml:373`, `ListUpdate.update_at_dynamic_index` captures `index_use` before constructing its internal continuations. With a real current statement location it creates one outer `TLocated (loc, idx_term)`; otherwise it returns the supplied term unchanged. The sole changed consumer is the first operand of the one-based-to-zero-based `PSub` at line 441. The generated decrement inside the recursive updater, fixed-point parameters, one constant, list argument, lifted new value, generated identity returns, destination binder, and supplied continuation are unchanged. MOVE, ADD, and SUBTRACT all reach this shared destination helper. An operand tree can contain internal expression computations; `transform_operand` does not transform an already-sequenced child statement list.

This location remains available even though the destination-index conversion follows the updater's initial PIData continuation. That is the actual internal-work boundary missed by the earlier continuation-only repair. Pinning this operand does not annotate the later IF read of the same index.

At `src/cps/transform_validate.ml:859`, the generic `AssertOutputDatumConstr` lifter gives only the actual PIData/PBData argument an outer statement location. `AssertOutputDatumFrom` first resolves replacements in source declaration order and then reaches this same generic path. The code does not test for Hydra, PHASE, a particular constant, a source coordinate, or a generated name. Earlier fields may introduce TLet/TLetCont work before the scalar field is consumed; the explicit operand location survives that construction. The callback constructing later fields and the generated cons/identity references are not recursively annotated.

The already-Data branch still performs `TLet (lifted, raw, body_with_var lifted)` without a new wrapper. General MOVE alias RHS construction is also unchanged. This preserves the raw-alias policy that the earlier failed alias-pinning attempt violated. The PHASE scalar path and the SNAPSHOT-DIGEST bytes path exercise PIData and PBData respectively.

Both new bindings are lexical locals, not public helpers or added state. They do not consume the fresh-name supply. Existing `with_stmt_loc` restores the previous statement location after nested calls and on exceptions. The compiler-state lock is unchanged. An existing explicit operand wrapper stays inside the new outer wrapper and remains the nearer location. With no real current location, the helper leaves its input unchanged. The scalar helper's existing dummy-wrapper handling continues to use the nearest available real origin.

No binder token, binder name, parameter order, primitive operator, branch order, or raw value changes. The unchanged lambda recognizer sees through leading wrappers. TLet shadowing applies only to its body; continuation parameter shadowing applies only to its continuation body; lambda shadowing applies only to its body. The unchanged capture check still prevents substituting a free alias under a colliding binder. Source review, retained focused tests, and the byte-equal compiled interfaces support these statements; they do not constitute a proof of every possible CPS term.

`operand-boundary-trace.json` characterizes the three construction shapes and nine current-location/explicit-location controls. It checks that generated initial arguments and identity-return references stay raw, the supplied continuation is not walked, a raw alias RHS remains raw, and wrapped lambda/continuation binders retain their scope. Its source hashes are recorded. This is a bounded Python transcription of the relevant source steps. The actual source-to-CLI evidence below supplies the real-program check that the constructor characterization alone cannot provide.

**Actual loop operations resolve the prior R4 counterexamples.**

The author compiled the exact three earlier reviewer source paths and bytes. These were not renamed surrogate fixtures. I verified their source hashes, argv, compiler hashes, output/map hashes, exits, and raw output equality against the prior 6cd/c57 results. The operation parser resolves the actual application into its fixed-point closure, reads that closure's two parameter binders, and associates each argument with its own source MOVE. Equal literal text is only a candidate selector; it is not the ownership test.

All positions in this table are zero-based source positions. The names of all six literal segments remain `0`.

| Actual source | Parameter / segment | Retained 6cd owner | Rejected c57 owner | Successor owner |
|---|---|---|---|---|
| Original | COUNTER / 267 | MOVE 26:11 | MOVE 26:11 | MOVE 26:11 |
| Original | TOTAL / 269 | MOVE 27:11 | MOVE 27:11 | MOVE 27:11 |
| Terminal PERFORM | COUNTER / 267 | MOVE 26:11 | PERFORM 30:11 | MOVE 26:11 |
| Terminal PERFORM | TOTAL / 269 | MOVE 27:11 | PERFORM 30:11 | MOVE 27:11 |
| Enclosing IF | COUNTER / 320 | MOVE 27:11 | TOTAL's MOVE 28:11 | MOVE 27:11 |
| Enclosing IF | TOTAL / 322 | MOVE 28:11 | MOVE 28:11 | MOVE 28:11 |

The terminal arguments are at compact generated offsets 1862/1878; the nested arguments are at 2140/2156. The complete O1 maps have exactly 0/2/1 changes against c57 and zero changes against 6cd. Those changes account for the whole decoded delta of the three source controls. All three raw UPLC outputs match across 6cd, c57, and the successor. The enclosing IF no longer claims that TOTAL's MOVE uses COUNTER.

Across original, terminal, nested, CONTINUE, DISPLAY literal, and DISPLAY use sources, the same operation check passes **72 initializer owner/wrong-owner pairs**: six sources × O1–O3 × two layouts × two parameters. At O2/O3 the checker follows the flattened fixed-point application rather than imposing the O1 application shape. The CONTINUE/DISPLAY source texts were independently reconstructed and compared with the retained input files.

The optimized-CPS DISPLAY assertion remains in the focused source test. The existing later optimizer removes the unused trace in final UPLC. This report therefore does not claim a surviving final CLI PTrace operation. The final maps establish the appended initializer behavior; the retained native source test covers the authored DISPLAY operand at its CPS seam.

**The original and equivalent authored consumers remain distinct.**

The O1 checker follows each dynamic index subtraction's result binder into the applied function. It classifies the write by that function's actual `mkCons` construction using `iData 99`, and the read by its list-reader computation. It does not classify them by emission order or generated-name prefix. The MOVE write index retains MOVE 33:11, while the later IF read index retains 34:14. The old declaration owner 14:10 is rejected for the write.

Hydra's actual `constrData` field list is resolved through its complete mkCons chain. Declaration order is HEAD-ID, PARTICIPANT-0-PK, PARTICIPANT-1-PK, PARTICIPANT-2-PK, PHASE, SNAPSHOT-VERSION, SNAPSHOT-DIGEST, CONTEST-DEADLINE. PHASE is therefore field 5 of 8. Both constructed datums contain the expected PIData operand at that field. The literal and its application/builtin nodes retain the ASSERT owner 222:11 and reject the preceding IF 217:11.

These six literal operations and twelve associated structural occurrences account for all **18 O1 changes against 6cd**, across both layouts. They reproduce the successful repair from c57 without its recursive statement walk. The independent check also resolves **twelve** variable replacement operands: SNAPSHOT-VERSION, SNAPSHOT-DIGEST, and CONTEST-DEADLINE in each of the two datums, in each layout. Their lexical producers are the actual unIData/unBData/addInteger computations. The computed deadline is included; this is not a five-alias count inferred from spelling. All retain the datum ASSERT use.

The O2/O3 comparison against 6cd adds **34** operation-adjudicated changes. O2 has twelve per layout: the two PHASE PIData operations and their immediate cons applications. O3 has five per layout: the shared partial mkCons application and its PHASE PIData operand. The parser follows that shared partial application into both complete eight-field datums. Its single mapped lift is not mistaken for two independent emitted lifts. The changed tuples are confined to those actual field operations; both actual datum constructions are checked.

The ADD/SUBTRACT variants each contain three dynamic index conversions. The checker resolves the write's updater into the iData of the actual addInteger/subtractInteger result. For the two reads, it follows the result's data flow into the arithmetic operation or the later equalsInteger condition. The arithmetic read also affects that condition transitively through the updated array; that later dependency does not turn it into the separate IF read. Both authored arithmetic index uses retain their ADD/SUBTRACT span, and the later read retains its IF span. This strengthens the test's two-author-owned-occurrences count with operation identity.

The byte variant changes both authored NEW-DIGEST MOVEs to `MOVE "stamp" TO WS-NEW-DIGEST`. The generated `bData (con bytestring #7374616d70)` is checked specifically at SNAPSHOT-DIGEST, field 7 of each complete datum. Both layouts retain the ASSERT owner and reject both earlier MOVE positions. The unchanged printer names ByteString map occurrences `?`; the payload is checked separately as `#7374616d70`.

M2's synthetic ValueCond/RangeCond comparisons retain the authored selection-object span. Explicit Condition clauses retain their own condition and operand spans. The six actual range-bound comparisons in both layouts were independently parsed and checked; the equal values in separate selection objects remain covered by the retained native tests. The source orientation, short-circuit construction, and explicit-condition route are unchanged.

The original **86** occurrence expectations, their wrong-owner alternatives, and their emitted anchors are unchanged from the preceding checked dossier. This retains the prior 58 controls, eight INSPECT controls, four M1 loop controls, twelve M2 range controls, and four protocol controls. A pure reviewer run of the unchanged exact-occurrence predicate passed **242 positive/negative pairs**: 86 retained controls, 84 variant controls, 48 construction/alias controls, and 24 vesting tuples. Four additional equal-valued producer/use swaps preserve the whole owner multiset and still fail both occurrence predicates. These mutations exist only in Python memory. No map file, fixture, golden, or expected source owner was rewritten.

**The complete O0–O3 delta has an explicit disposition.**

I independently decoded all 136 original pairs with a separate VLQ implementation and the existing map decoder, compared their complete tuple sequences, and checked the actual raw hashes. I also compared every successor output with the actual c57 output and the relevant 6cd outputs. This was read-only checking of completed matrices, not a compiler rerun to duplicate their counts.

| Reference for original 136 pairs | O0 changed tuples | O1 | O2 | O3 |
|---|---:|---:|---:|---:|
| 677 baseline → successor | 0 | 0 | 0 | 24 |
| 6cd → successor | 0 | 18 | 24 | 10 |
| c57 → successor | 0 | 0 | 0 | 7,462 |

The c57 census of 7,486 is its delta against 677. The retained 6cd bytes show that 24 of those tuples already existed before c57. Thus “c57 introduced 7,486 new tuples” is not a precise lineage statement. This review preserves the complete earlier census and corrects that distinction using actual maps. It does not silently round the final matrix down to zero or approve the entire rejected inventory.

| Prior O3 source computation class | Prior delta vs 677 | Reverted by successor | Retained |
|---|---:|---:|---:|
| Dynamic array MOVE | 110 | 110 | 0 |
| INSPECT NUMS tally | 222 | 222 | 0 |
| NFT input INSPECT | 124 | 124 | 0 |
| NFT minted-value INSPECT | 172 | 172 | 0 |
| AMM output-count CALL | 824 | 824 | 0 |
| AMM first output-value-sum CALL | 1,616 | 1,616 | 0 |
| AMM second output-value-sum CALL | 1,680 | 1,680 | 0 |
| AMM mint-value CALL | 1,048 | 1,048 | 0 |
| Hydra output-count CALL | 434 | 434 | 0 |
| Hydra tx-valid-to before deadline COMPUTE | 148 | 148 | 0 |
| Hydra tx-valid-to before deadline comparison | 152 | 152 | 0 |
| Hydra tx-valid-from before deadline comparison | 132 | 132 | 0 |
| Vesting value-paid-to-pubkey CALL | 824 | 800 | 24 |
| **Total** | **7,486** | **7,462** | **24** |

All counts include both layouts. `matrix-audit.json` records the complete tuple deltas and class dispositions, not just these totals.

The removed source mechanism is concrete. c57 annotated generated identity-return references while walking a completed statement tree. The unchanged O3 shrinker recognizes a wrapped identity continuation and reapplies its return wrappers with `inherit_locations`. Its single-use let rule can then move that located produced computation into later work. The source-wide walk therefore changed ownership of many application, atom, and structural nodes in these thirteen classes. The successor does not annotate those generated return references. The two new local wrappers are attached to supplied primitive operands, not to generated identity results. All 7,462 reversions were checked directly at their generated tuple positions against the retained baseline maps.

That direct reversion avoids promoting the previously unadjudicated generated-region attribution. It is not a new proof that every unchanged historical map node is optimal. The earlier report's limit on its broad O3 source-class inventory remains preserved; this review separately adjudicates the entire *remaining* final delta.

The remaining vesting source is the CALL at zero-based 57:11, with USING arguments FEE-PKH, WS-ADA-POLICY, and WS-ADA-NAME. The later fee IF begins at line 60; its condition operand begins at 60:14. There is no datum ASSERT in this vesting computation.

`value_paid_to_pubkey` in transform.ml lowers the two PIC X key operands independently with `lift_operand_to_data`. That helper emits PBData. `value_paid_to_pubkey_lookup` binds each supplied key, then passes policy and name to `value_of_asset_lookup`. `bind_pair_lookup` compares the first component of the current map pair with the supplied Data key. A successful policy lookup unwraps the same pair's second component as a map and enters the token-name lookup. A successful token-name lookup unwraps the same pair's second component with unIData to obtain the amount.

The reviewer parser follows those branch computations and checks the lexical identity of the pair binder shared by fstPair and sndPair. It therefore distinguishes policy from token name even though both literals are empty bytes. Generated variable spelling, numeric equality, source-line membership, and coordinate validity are not the key-role proof.

Each layout has two actual policy-key and two token-name-key `bData` operations. Each contributes exactly three changed tuples: application, bData builtin, and empty ByteString constant. Their segment groups are **626/627/629**, **675/676/678**, **1100/1101/1103**, and **1149/1150/1152** in each layout. The owner is CALL 57:11 rather than the later IF 60:14. Names and generated positions are unchanged. These are the whole 24-tuple final original-matrix delta, and their complete vesting map tuples match retained 6cd.

A further **24 distinct unchanged consumer checks** confirm that the enclosing equalsData operations/builtins did not move, the two actual fee comparisons per layout retain IF ownership, and the separate time comparisons retain their prior owners. Correct key-lift ownership is not inferred from assigning the entire surrounding consumer tree to the CALL.

The 72 variant pairs have exactly **18** tuple changes against 677: one initializer correction in each CONTINUE/DISPLAY O1–O3 map in both layouts. Those are retained earlier repairs. The terminal/nested failures were introduced by c57, so their successor maps match the older baseline. The equivalent arithmetic and byte-datum variant maps also match that baseline at all four levels.

**Executable, map, and source artifacts are accounted for without normalization.**

The completed author matrix has 17 original sources × four levels × two layouts = 136 pairs, plus nine real source variants × four levels × two layouts = 72 pairs. I checked all **416** successful author-native compiler records and all **208** raw UPLC byte pairs. Every retained output/map SHA matches its result record. Original/generated position checks pass on all 416 maps, and generated coordinate sequences agree within each pair. Position validity is reported separately from the operation-ownership checks.

The full original matrix's maps differ in the `file` output-path metadata in all pairs; two vesting O3 pairs also differ in `mappings`. The other 134 original map pairs have identical substantive JSON fields. Of the 72 variant pairs, 18 also change `mappings`, and 54 differ only in `file`. In total, 188 pairs differ only in output-file metadata and 20 also have the explicitly adjudicated mapping changes. Map bytes are therefore **not** claimed to be identical. Raw UPLC bytes were compared directly; no location erasure, filename rewriting, serialization normalization, test/golden normalization, or map regeneration was used to make that comparison pass.

| Retained CLI | Bytes | SHA256 |
|---|---:|---|
| 677 baseline | 15,404,376 | `a0b3bf0461fa433553fbd61ada98b2c8d7830954c0d2fe0d7722b6e1076a436a` |
| Successor | 15,404,680 | `d3d7b86171758ae77e38cdbe7c12e5bc69767ba0892dcb9b7343ac4e8ead57fb` |

The candidate copy equals the actual worktree `_build/default/src/cabol.exe` bytes. The executable binary itself differs from the baseline binary; the invariant claim concerns emitted UPLC for the checked sources/configurations. No evaluator, on-chain budget, semantic equivalence theorem, performance result, full40, or arbitrary-CRC claim is inferred from those bytes.

**The author-native RED/GREEN and source/build seal were checked as retained evidence.**

RED commit 7a560f521 adds the parsed-source nested and terminal tests before the fix. The meaningful RED run from the source test cwd reports 16 tests, 14 passing, two failures, exit 1. It expects each initializer's complete parsed MOVE span and gets the wrong c57 PERFORM/other-MOVE span. The earlier run from the wrong `_build` cwd hit missing fixtures and is not semantic RED.

Final retained sequential results:

| Suite | Result |
|---|---:|
| CPS producer seams | 18/18 |
| Constant provenance | 10/10 |
| UPLC provenance | 10/10 |
| Located CPS | 13/13 |
| AST origins | 6/6 |
| **Total** | **57/57** |

The source seam calls the actual parser, Transform, and backend. It checks complete AST-derived spans using regenerated full-span mappings for the exact emitted UPLC text. The CLI controls separately check the actual backend-published maps and their source-inventory filtering. The regenerated local-test mapping is not presented as the final published map. A green constructor suite alone was not used to clear R4.

The retained combined build command is:

```text
timeout --kill-after=30s 900s dune build -j1 test/backend/test_cps_producer_seams.exe test/backend/test_constant_provenance.exe test/backend/test_uplc_provenance.exe test/cps/test_located_cps.exe test/cps/test_ast_origins.exe src/cabol.exe
```

It exits 0 in 17.593914 seconds. The final focused test incremental build is:

```text
timeout --kill-after=30s 900s dune build -j1 test/backend/test_cps_producer_seams.exe
```

It exits 0 in 3.758272 seconds. Each final native runner is the recorded absolute test executable invoked as `timeout --kill-after=30s 120s <test.exe> -runner sequential`, with its source `test/backend` or `test/cps` cwd; all exit 0. Exact paths, argv, logs and hashes are retained in `author-current/final-*` and `final-test-inputs.json`. These are read results, not reviewer-run commands.

| Final test executable | SHA256 |
|---|---|
| test_cps_producer_seams.exe | `0617b3d81328523008bd1dd5321f864f013dc55edff002f9566842b07e856e85` |
| test_constant_provenance.exe | `15de3210600dcb6bea54b819ae0cffbd8fce16f24353e191b027fd30233c21b7` |
| test_uplc_provenance.exe | `ce6459f4327003f4373621c8136cc86047d60d8d6fc75ed04479fe70f807f563` |
| test_located_cps.exe | `695d581824cd8413a5f113ffbf4c28a4e8e05f2021e81feb0cf54842b64dab08` |
| test_ast_origins.exe | `2e1ce4bd0458dc8dac7791560c8f979ee145ef35cd30e664e3827ca162e56035` |

Each test source matches its final cached source and sealed source hash. The first byte-field test incorrectly expected the hexadecimal map name. Its first source and failure are retained. The final test preserves the exact payload and owner expectations and uses the established `?` naming from `span_final_complete.ml:394–398`. No original owner expectation changed.

The author sealed evidence was verified at **2026-09-08 07:55:21 UTC**. Its manifest contains **1,861 files / 50,147,074 bytes**. Every listed size and SHA matched the actual file. Previously copied current evidence matched the seal byte-for-byte. The author's report remains an author report, not self-approval.

| Seal | SHA256 |
|---|---|
| Author MANIFEST.json | `894d5af02784c7bcb85ccb0fa4bb1174d3a9c654a19471bf5aa6667caf51b785` |
| Author REPAIR-REPORT.md | `6f782a5beff65a961fb1761c000e05eb50021ebc1620c4bec00920d2748b054a` |

I checked 585 tracked source rows against current bytes and exact Git blob identities, 588 pre-matrix source/environment rows, all reported matching cached source copies, and 257 actual native build-input hashes. The pre-matrix CLI hash and final actual CLI bytes agree. The pre-matrix record precedes the corrected new byte-test name; the final test-input record supplies the final test source/executable association. This distinction is not hidden by replacing the earlier record.

The specific parser.conflicts diagnostic-file exception is retained as such: tracked hash `f101717a58a889a03f7f7b4e7b13b533016adac676e8fdb0493993e2db306f85`, generated Menhir explain-report hash `461eee88df674488a218b943d4c3e7449bd53d437c438524a3733d493a0b1534`. It is not a blanket stale-cache exception. Actual generated parser/lexer hashes remain in the verified build-input inventory. This is checked incremental source/build association, not a fresh hermetic rebuild or independently reproduced binary.

Selected production hashes:

| Source | SHA256 |
|---|---|
| transform.ml | `2726a86530efeee4ac5fca4ff860dd6d02f727756977bc4453373108ca0b0110` |
| transform_utils.ml | `6c3e6ec5e35dd1d548107c4de42f049fbc2edb7bb3109008d68ca2e8e06987ba` |
| transform_validate.ml | `cde67675f2ad33dcc3125ea400e2e49da78d7616cd6ac6508dda40387601c792` |
| optimize.ml | `79571c8453a69d637b307c68c6d4cc55f903e5d1efd09c7ebce9d9fa209fbcd0` |
| UPLC optimize.ml, unchanged | `64b24171065f0a2c5a430864a05e19fb4095378d17caad171f6728efb26f33ef` |

The conservative UPLC constant-fold rule for distinct producer origins is unchanged. No arbitrary producer is selected to manufacture a location for such a fold. THalt still returns its child; TIf introduces delay; structural propagation can inherit unit origin. No new general location-stripping rule was introduced.

**The actual exported interfaces remain intact.**

The complete Transform, Transform_utils, Transform_validate, and Optimize MLIs were read, including Optimize's full existing SSet signature and optimization/substitution/shrinking entry points, and the existing ListUpdate signatures. These modules all have explicit MLIs; the successor does not create an inferred-interface gap. `scalar_substitution_uses` is absent from Optimize.mli and remains hidden. There is no reason to move that helper to repair visibility.

Transform still exposes only its two program-transform functions. Transform_utils retains the existing public ListUpdate entry points but not the lexical `index_use` binding. Transform_validate retains its existing compatibility entry points but not the lexical `field_use` binding. Neither new binding changes a public module signature. Complete byte comparisons found all **69** relevant common/parser/CPS/backend/UPLC interfaces unchanged between the baseline, c57 and current source. All **225** tracked source MLIs are unchanged. Those source inventory counts are not the later final167 CMI/106 MLI installed-composition gate.

All **34** actual common/CPS CMIs in the author's interface input directory match current `_build` bytes and the retained c57 CMI bytes. The retained positive client uses Optimize.optimize_term, Transform.transform_program, ListUpdate.update_at_dynamic_index, and Transform_validate.transform_assert; it compiles with exit 0. Three negative clients each fail with exit 2 and the actual unbound-value diagnostic for:

- `Cabol_cps.Optimize.scalar_substitution_uses`
- `Cabol_cps.Transform_utils.ListUpdate.index_use`
- `Cabol_cps.Transform_validate.field_use`

No negative .cmo exists. The hyphenated negative filenames also emit the normal bad-module-name warning; the recorded failure is the explicit unbound-value error, not that warning. Each author-native client command is `timeout --kill-after=5s 60s ocamlc -I inputs -c <client>.ml` in the sealed interface directory. Actual retained objinfo text for the four modules is preserved. No reviewer OCaml tool was used to recreate it.

| Actual CMI | Bytes | SHA256 |
|---|---:|---|
| Optimize | 11,896 | `86cc94d9064d2b175a72cc663fac806239f0669eb73a0ca805ec6380b91666ca` |
| Transform | 1,163 | `8c149e0c274bd5422eb0dfe771e49e797a9dcd48407353d6e56e1f2ad7f25a5e` |
| Transform_utils | 6,355 | `1dc4336ac47c798779e6aa99e6a22cf5fa53464c66e052ecbe9106ef5f71a45a` |
| Transform_validate | 5,829 | `9ceda2a73187d9f432aac981d0c2d7162a1e1702fa5186a7ba9ce4e07bef0cd8` |

These are retained compiled-visibility checks for the actual bounded interfaces. Final installed interfaces and the root16ead composition have not been qualified by this review.

**The reviewer checks and their limits are reproducible.**

The following pure read/Python commands completed successfully, exit 0. They contain no compiler, evaluator, OCaml-tool, or native-control subprocess invocation. The seal script uses Git only to read the source pin/tree/status.

```text
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/audit_matrix.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/check_operations.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/check_variants.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/check_remaining_operations.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/check_owner_negatives.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/trace_operand_boundary.py
python3 -B /private/tmp/cabol-completion-20260908/m1-operand-construction-independent-evidence/check_seal.py
```

`matrix-audit.json`, `operation-controls.json`, `variant-audit.json`, `remaining-operations.json`, `owner-negative-controls.json`, `operand-boundary-trace.json`, and `seal-verification.json` contain the results. The evidence retains the reviewed source files, raw current programs/maps/results, exact prior report, selected prior comparison maps, complete relevant interfaces and current CMI/client evidence. Per-file byte hashes are in the reviewer manifest.

Unsuccessful reviewer assumptions are retained separately and are not source findings: the first matrix checker assumed complete 677 tuple identity and failed on the 24 vesting tuples; the first bytes checker assumed a single replacement MOVE, while the actual variant has two; a subsequent parser pass counted aliases of the same constrData as additional emitted operations and was restricted to actual application nodes; a read-dependency assertion initially assumed the arithmetic read could not also affect the later comparison through the updated array. The final operation checks use the actual construction and data flow. No expected owner was changed in response to a wrong compiler result. My interim “vesting datum-field” description was incorrect and was corrected after inspecting the CALL source and lookup operations.

The author's earlier failed harnesses, the rejected c57/6cd counterexample evidence, and the first incorrect byte-name assertion remain preserved at their original paths and in the referenced sealed records. Their failures are not counted as GREEN. No broad matrix was rerun, no source owner was interrupted, and no unrelated process was signaled.

This approval is limited to the reviewed bounded source successor and its retained supported M2/R1/R2 composition. The next useful native work is controller-owned qualification of the actual integrated source/build, including the later final167 CMI/106 MLI interface gate and the separately controlled publication pipeline. This review neither supplies those future pins nor marks those gates passed. All publication-map acceptance, protected artifact/test/golden approval, arbitrary CRC, PREP_CEK, Wave 6, and push authority remain unchanged.

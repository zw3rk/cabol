# Independent Astra source-aware publication-map review — REQUEST CHANGES

Reviewed source: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e` in `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`.

Reviewed exact **unapplied** patch: `final-publication-candidates-prep/PROPOSED-PUBLICATION-MAPS.patch`, SHA256 `20ae95d73ba0f6b52aab3272ca27a777494d7da6276eb24d27eb8a5c167a9292`, 6,568,884 bytes. This review does not accept any candidate, golden, audit change, or promotion.

## Disposition

**REQUEST CHANGES.** The exact artifact inventory, deterministic A/B comparisons, unchanged UPLC, and physical positions are verified. However, candidate maps misattribute emitted constants to unrelated declarations or later conditions. Several of these occurrences had the correct producer statement in the baseline. The candidate cannot be accepted by broadening the historical provenance audit alone.

The four `always_accept` deltas are consistent with the reviewed origin policy. They are not the reason for this rejection. Removing false `COMPUTE` labels and false `WS-COUNT` labels is also supported in the cases examined. Those improvements do not cover the confirmed constant-ownership failures below.

Scope was benign compiler/source-map behavior and local candidate evidence. No broad repository/security review, build, compiler execution, provider dispatch, tracked edit, patch application, or push was performed. Root `CLAUDE.md` provider/resource overrides were read. No applicable `CONTEXT.md` was found by the repository file search. The reviewed worktree was clean at the start and end of review.

## Independent exact verification

Command: `python3 -B /private/tmp/cabol-completion-20260908/review-publication-maps.py` — **exit 0**.

The verifier read actual baseline/candidate bytes, rather than accepting the supplied summary. It checked:

- All 20 files listed by `MANIFEST.json`, including their actual byte sizes and SHA256 values.
- All 510 `delta.json` rows: baseline and candidate bytes, sizes, old/new hashes, and the `changed` flag. Exactly 247 distinct tracked paths differ. Every difference is a `.uplc.map` or `.uplc.map.golden` file.
- All 169 source hashes and source-file bytes in both generation trees against the reviewed source tree; all plan baseline-file hashes, including golden peers.
- All 169 execution records in each generation, their finished/exit-zero status, exact command arguments, and artifact sizes/hashes.
- All 338 A/B UPLC/map comparisons by bytes. All 169 generated UPLC programs equal the tracked baseline; immutable UPLC peers also pass the 510-row comparison.
- The exact entire proposed patch equals the unified old/new-byte diff for the 247 declared changed paths, including missing-final-newline markers. Its hash is the exact reviewed SHA above. This verifies proposed content without applying the patch.
- A separate VLQ decoder agrees with the existing audit decoder on every map. All old/new generated-coordinate sequences, segment counts, and source arrays match. Every candidate has exact `file == -o` identity.
- All 169 distinct candidate maps pass the existing original-position and generated-position validators. No normalization was used.

Confirmed tracked map delta: 83 example maps + 82 golden-fixture candidate maps + 82 golden peers = 247 files. Changed JSON fields: `mappings` only in 143 files, `mappings,names` in 104. Total proposed bytes: 3,407,793 → 3,396,044. No ceiling or executable artifact changes are justified by that size delta.

The independent decoder retained **74,415 changed occurrence records** across unique generated map paths (golden peers excluded). Records include segment index, exact generated coordinates, emitted-text suffix, old/new source path/line/column/name, and physical source-line text. Compact and pretty maps remain separate outputs. This is an occurrence-level delta, not just a multiset.

## Confirmed incorrect ownership

All coordinates in this report are **zero-based**, matching decoded Source Map v3. Human editor lines are one greater. `.pretty.uplc.map` coordinates refer to the emitted `.pretty.uplc` file. Every selected candidate also has a proposed immutable golden peer.

### R1 — equal-valued constants are attributed to an unrelated variable declaration

`test/golden/sourcemaps/array_assign_test/array_assign_test.pretty.uplc.map`, segment 338, generated **56:131** (compact **0:2235**):

```text
[(builtin iData) (con integer 42)]
old: (array_assign_test.cabol, 31, 11, "lu_acc_24")
new: (array_assign_test.cabol, 14, 10, "EXPECTED")
```

The source producer is line 32, `MOVE 42 TO NUMS(1).`; line 15 is the separate declaration `01 EXPECTED PIC 9(5) VALUE 42.`. The generated `iData 42` is bound as `lu_newd_23_1626` and then passed to `mkCons` for the NUMS update. `src/cps/transform_utils.ml:321-349` constructs precisely this path: the caller's `new_value` is converted by `PIData` and consed into the updated list. It does not read EXPECTED. Sharing the numeric value 42 is not ownership evidence. The new declaration/name is wrong for this occurrence.

Positive occurrence control in the same unchanged UPLC: segment 291, generated **52:164** (compact **0:2018**), is the right operand 42 of `equalsInteger x_28_int_32_1630 42`. That constant represents EXPECTED in `IF NUMS(1) IS NOT EQUAL TO EXPECTED` (source line 33). The EXPECTED declaration is a defensible producer origin for that distinct constant (the exact source use is an even finer anchor). The two equal-valued constants must not be assigned to one owner merely because their values match. A mutation that swaps those owners must fail even if the provenance multiset is preserved.

The same error occurs in `array_assign_dynamic_test`: segment 682, pretty **101:129** (compact **0:3802**) maps the literal 99 in `[(builtin iData) (con integer 99)]` from source **33:11**, `MOVE 99 TO NUMS(WS-IDX).`, to **15:10**, name `WS-EXPECTED`. The dynamic update builder explicitly passes the MOVE's `new_value` through `PIData` at `transform_utils.ml:373-380`. Positive companion: segment 295, pretty **53:166**, is the distinct comparison constant belonging to WS-EXPECTED.

These are regressions in original-source ownership; the old synthetic names were not ideal public names, but the old producer statements were correct for the update literals.

### R2 — authored array literal producers are lost to later conditions

`inspect_all_test.pretty.uplc.map`:

| Segment | Generated position | Emitted operation | Old origin/name | Candidate origin/name |
|---|---|---|---|---|
| 882 | 138:179 | `iData (con integer 5)` | 35:11, `lu_acc_77` | 38:14, `5` |
| 1078 | 157:141 | `iData (con integer 11)` | 33:11, `lu_head_37` | 38:14, `11` |

Source line 36 is `MOVE 5 TO NUMS(4).`; line 34 is `MOVE 11 TO NUMS(2).`. Both candidate origins point into line 39, `IF WS-COUNT IS NOT EQUAL TO 3`. The generated `iData` values feed the list updates; they are not literals produced by the later IF. The literal names `5`/`11` are reasonable, but their new locations are wrong. The same static update builder establishes the producer lineage.

Additional confirmed instances of this class are retained in `selected-source-aware-cases.json`: `search_all_test` values 20, 10, and 5, and `search_test` values 17, 11, and 7, map from their respective MOVE statements into the later SEARCH `WHEN` condition. For example, `search_all_test` pretty **178:179** changes literal 20 from source **35:11** (`MOVE 20 TO NUMS(4).`) to **37:20** (`WHEN NUMS(NUMS_IDX) = 15`). A list value 20 cannot acquire provenance from that literal-15 comparison.

### R3 — generated preamble tag constants acquire a working-storage variable name

`size_error_test.pretty.uplc.map`:

| Segment | Generated position | Actual generated owner |
|---|---|---|
| 310 | 50:138 | `equalsInteger v3_md_tag_1524 (con integer 0)` |
| 632 | 79:76 | `equalsInteger v3_txinfo_tag_1494 (con integer 0)` |
| 748 | 89:49 | `equalsInteger v3_ctx_tag_1483 (con integer 0)` |

All three change from source **44:31**, name `WS-TOTAL`, to **15:10**, name `WS-OVERFLOW-FLAG`. Both baseline and candidate ownership are wrong here. The candidate source is `01 WS-OVERFLOW-FLAG PIC 9 VALUE 0.`. These zeros are generated constructor-tag checks, not WS-OVERFLOW-FLAG values.

`src/cps/transform.ml:4674-4683` constructs them from the explicit `tag` parameter. The MaybeDatum, TxInfo, and ScriptContext calls supply their respective protocol tag constants at lines 4702-4705 and 4816-4831. Under the existing preamble fallback policy, their anchor should belong to the entry paragraph (`MAIN.`, source **29:7**) or another explicitly defined preamble origin, with no unrelated WS variable name. An already wrong baseline is not permission to publish a newly wrong attribution.

### R4 — constant-only comparison falls back to the entry paragraph

`test_replace_directive.pretty.uplc.map`, segments 265/267, generated **46:236**/**46:256** (compact **0:1878**/**0:1898**) are the two operands in `equalsInteger (con integer 12345) (con integer 12345)`. Both change from source **34:11**, name `WS-TEST-VALUE`, to **32:7**, name `12345`, which is `MAIN-LOGIC.`. The authored MOVE is on line 35 and the comparison is on line 36. Neither comparison operand originates in the paragraph label. Distinguish the retained WS value/use from the directly authored comparison literal under an explicit constant-origin policy; do not normalize them to MAIN-LOGIC.

This case also shows why retaining the historical COPY/REPLACE physical-coordinate repair alone cannot establish correct occurrence ownership after the compiler-origin changes.

## Source mechanism and bounded fix boundary

The verified source path explains these findings:

1. `src/cabol.ml:227-238` now supplies declaration facts only; procedure occurrence queues and synthetic-use classifications are empty. `src/backend/compile.ml:207-244` supplements missing binding names from the optimized CPS tree.
2. `Add_locations_enhanced.collect_data_entry_locs` at `src/cps/add_locations_enhanced.ml:350-359` still adds global `const_<value>` declaration entries.
3. `src/uplc/codegen_textual.ml:247-257` propagates enclosing CPS origins only to `TVar` leaves. `TValue` calls `generate_value` without the inherited origin. Consequently constants do not retain that producer path into printed UPLC.
4. `src/uplc/span_final_complete.ml:386-428` still assigns an integer's location/name by a global value key and another name at the same declaration location. It even retains the historical literal `line_start = 16` preference. This branch ignores the current provenance stack. Thus unrelated occurrences of 42/99/0 can receive EXPECTED/WS-EXPECTED/WS-OVERFLOW-FLAG identities.
5. When no value-key location exists, a constant is unlocated. `span_tree_enhanced.ml:146-203` fills gaps from descendant/ancestor locations. A later continuation's condition can supply a location for an earlier update's constant. This is how valid physical positions can still have the wrong owner.
6. A repair must also handle `src/uplc/optimize.ml:15-22,72-98`: variable substitution currently strips replacement wrappers unless the replacement is a variable. Merely wrapping constants at code generation without reviewing those rewrites is insufficient.

**Minimum design boundary:** retain occurrence-specific constant producer locations through existing CPS/UPLC provenance and constant substitutions; have constant printing use those facts; stop deriving source variable identity from numeric/string equality or a shared declaration position. Keep explicit variable declaration/use precedence intact. Retain the generated preamble's existing entry-paragraph origin. Fix source attribution internally, without changing emitted program text, output naming, public API records, or source-map format. Existing `TLocated` constructors can represent constant provenance, so this review identifies no necessary public-interface change. Exact implementation scope must be confirmed with the smallest retained-CPS/UPLC probes; this is not a tested repair.

Do not blindly wrap compound UPLC nodes: current optimizer pattern matches depend on expression shapes. Any necessary constant-pattern handling must remain location-transparent. The required invariant is exact old/new UPLC bytes and behavior at the affected optimization levels, while the map gains the right producer. If a proposed repair changes public interfaces or emitted UPLC, stop and review that separate delta rather than treating it as part of this map-only proposal.

Bounded paired regression controls before/with repair:

- Static/dynamic array writes: same numeric value in independent MOVE and EXPECTED declaration; positive ownership for each occurrence, negative swap/alias checks.
- List writes 5/11 followed by IF and SEARCH conditions: positive MOVE producers; negative later-condition origins.
- Preamble zero plus WS VALUE 0: positive generated preamble anchor/name; negative WS variable identity. Preserve the accepted shape-check UPLC.
- Constant-only comparison and substituted variable constant: positive retained producer/use policy; negative paragraph-label collapse.
- Preserve exact variable identity, nested/sibling origins, reorder/DCE and explicit-location precedence controls already present in `test/backend/test_uplc_provenance.ml`; add constant counterparts at O0/O1/O2/O3 with exact serialization comparisons. No existing test should be relaxed to fit the errors above.

No build/test slot was consumed for repair work; none was attempted.

## Supported classes and their proof limits

### always_accept: declaration versus generated use

The exact pretty-map delta is:

| Segment | Generated position | Name | Old source | New source | Assessment |
|---|---|---|---|---|---|
| 35 | 6:20 | `CONTRACT_TRANSACTION` | 22:7 | 12:10 | Lambda binder now uses its authored declaration |
| 423 | 60:74 | null | 17:10 | 22:7 | Generated application inherits its preamble operand origin |
| 424 | 60:75 | `unConstrData` | 17:10 | 22:7 | Generated preamble decoding operation |
| 426 | 60:98 | `SCRIPT_INFO` | 17:10 | 22:7 | Generated variable use now uses preamble origin |

Physical source line 13 declares CONTRACT-TRANSACTION, line 18 declares SCRIPT-INFO, and line 23 is MAIN-LOGIC. The generated binder at line 7 is distinct from the generated use at line 61. `transform.ml:5563-5574,5603-5606` explicitly chooses the entry paragraph for generated ScriptContext destructuring. The printer resolves lambda binders through declarations and variable occurrences through carried origin. These four movements follow that policy. A blanket rule that every occurrence must use declaration coordinates would be incorrect.

### NFT WS-COUNT → 0

All seven changed named-zero occurrences in `examples/aiken/nft_minting.uplc.map` were inspected. Their compact generated columns are 3485, 5448, 7246, 8424, 8999, 9128, and 9399. The old maps label all seven WS-COUNT at **56:11**, the `MOVE ZERO TO WS-COUNT` statement. The candidate names are `0`; origins are the corresponding INSPECT statement, preamble entry, or ENVIRONMENT fallback for SELECT lowering. These are actual emitted helper zeros, including tag checks, not seven uses of that MOVE's WS-COUNT. The name removal is supported for these exact occurrences. This does not authorize global name erasure for all constants.

### COMPUTE removal

The independent delta contains 2,171 occurrence name changes `COMPUTE` → null across unique map output paths. The old printer's `compute_info` heuristic at `span_final_complete.ml:338-358` chooses the first `_compute_expr_` map entry for any multi-argument builtin application. For example, `examples/complex/amm_pool.uplc.map` generated **0:2346** is `equalsInteger cc_unwrapped_1000_136966 0`, formerly named COMPUTE at source **136:11** (`COMPUTE WS-FEE-COMP ...`), now an unnamed application at **139:19** (`WHEN ACT-SWAP-A-B`). That removal eliminates a demonstrably false COMPUTE label. New declaration-only inputs no longer provide those procedure marker entries.

Removing that global heuristic is not a proof that all 2,171 replacement locations are correct. Retain occurrence-specific operation/producer checks for real COMPUTE operations and independent IF/WHEN comparisons. The confirmed constant errors already prevent acceptance of the full patch.

## Historical audit and any future adaptation

Exact unchanged command, rerun independently from generation A's tree:

```text
python3 -B scripts/check_golden_sourcemap_candidates.py --root test/golden/sourcemaps --require-changes
exit 1
source-map candidate audit: FAIL: test/golden/sourcemaps/always_accept/always_accept.pretty.uplc.map: original source/name provenance differs from the exact physical-source repair (missing=4, unexpected=4)
```

This is expected: that audit was written for layout plus two exact physical COPY/REPLACE repairs, not a new origin policy. Its failure remains valid and unmodified. It is also insufficient to detect ownership swaps because its provenance comparison is a multiset.

A future audit adaptation must be a separate bounded, reviewed proposal **after** correcting the compiler and regenerating a new exact map delta. A defensible design is a versioned occurrence transition manifest pinned to source head, baseline hashes, candidate hashes, emitted UPLC hashes, layout and segment index/generated position. Each approved transition must carry old and new `(source,line,column,name)` tuples plus a semantic class/producer control. Reject any unlisted field/path/occurrence change. Keep strict JSON, physical-source, generated-position, source-array, segment-count, file-identity, and exact UPLC checks. Keep the existing physical COPY/REPLACE repairs explicit.

For this exact proposal, the four always_accept transitions can be listed as positive controls; declaration/use swaps, wrong known-source filenames, moved name indices, removal of all names, source-wide coordinate remapping, and numeric-value-based constant ownership must be negative controls. Exact tuple binding to an emitted occurrence is necessary: unchanged tuple counts alone permit the R1 owners to be swapped. Do not introduce general name normalization, entry-paragraph normalization, a blanket COMPUTE exemption, or permission to rewrite every provenance tuple from fresh compiler output.

A new hash and separate source-aware disposition are required after repair. Neither this review nor the supplied preparation report authorizes promotion.

## Preserved evidence and limits

Directory: `/private/tmp/cabol-completion-20260908/publication-map-independent-evidence/`.

- `verification.json`: exact inventory and byte-verification totals; all 26 observed name-change classes/counts.
- `occurrence-deltas.json`: all 74,415 changed emitted occurrences with physical source context.
- `selected-source-aware-cases.json`: exact disputed and positive-control occurrence records.
- `source-lineage-excerpts.txt`: reviewed compiler snippets with source-file hashes and line numbers.
- `unchanged-audit-rerun.json`: exact audit argv, cwd, status and diagnostic.
- Independent verifier: `/private/tmp/cabol-completion-20260908/review-publication-maps.py`.

All map bytes/inventory/decoded deltas were checked; semantic review focused on the origin construction path and the concrete classes above. This is not a claim to have manually proven every one of 74,415 changed occurrences. No new A/B compilation, heavyweight tests, Flat/CBOR/cost generation, performance experiment, or artifact acceptance occurred. Existing source green evidence is not revoked wholesale; the identified defect is the map attribution emitted by that source. The exact source and UPLC ownership failures above are enough to reject this publication delta.

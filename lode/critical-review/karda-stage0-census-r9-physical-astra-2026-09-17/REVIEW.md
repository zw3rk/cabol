# Karda Stage 0 R9 — independent physical-checkpoint review

**REJECT.** The supplied physical snapshot is correct at the pinned source commit, including its new callee and argument fields. Its acceptance checks do not protect those facts: they accept fabricated application evidence and a duplicated physical manifest. The mandatory R8 red characterizations are also missing. Retain the verified snapshot as partial progress; do not advance this package as an accepted Milestones 1–2 checkpoint.

This decision does not require Milestones 3–6 to be implemented. Finite value evaluation, products, assertions, executable virtual hosts, final shared projection, and final clean-room qualification remain later work. Their obligations must remain visible.

## Scope and authority

- Candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB`, a scratch package, not a Git worktree.
- Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Authority: `lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`; `lode/critical-review/karda-stage0-census-r9-design-astra-2026-09-15/REVIEW.md`; preserved R8 rejection at `lode/critical-review/karda-stage0-census-r8-astra-2026-09-15/REVIEW.md`.
- Controller branch during review: `integration/four-language-completion-20260908`; pre-report HEAD: `164f6cd2d76baf06f2cfa88931d226bd30ce352b`.
- Evidence directory: `/tmp/karda-r9-physical-astra-review-20260917`. Its `before.json` records all 250 candidate files, including source bytes, artifacts, tool sources, and build products. `results.json` records exact subprocess arguments, working directories, exits, durations, and probe results. Full subprocess stdout/stderr are retained separately.

No candidate, frontend, preserved R8, or migration-ledger file was edited. Tests that write files ran only in the reviewer's separate copy. The controller transferred the shared heavy-build lease from PasCard before the single bounded audit. The audit completed, and the lease was explicitly released. No frontend build, full lane gate, or later-stage value-flow gate ran.

## Verified physical facts

An independent `git ls-tree -rz --full-tree` selection followed by `git cat-file blob` reconstruction found exactly the supplied 206 rows. Every path, mode, blob OID, byte count, SHA-256, and `row_id` matches pinned Git. Every extracted candidate source file matches those bytes. The path-array hash is:

`e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`

There are 122 implementation and 36 interface files. I compiled a separate compiler-libs walker using `Ast_mapper`, rather than importing the generator or its Python serialization. It parsed freshly reconstructed pinned files and independently emitted host identity, application start/end, callee start/end, and each ordered argument label/start/end. **All 38,208 complete records match `physical-applications.json`.** Its physical-span hash is:

`d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`

The review walker also tracks attribute traversal. None of these 38,208 pinned applications lies inside an attribute payload. Comments and string contents did not become applications in the tiny control. Thus the current count is a verified physical AST count; it is not a count of program sources, resolved consumers, or executable virtual clients.

Both candidate walkers rebuilt successfully with OCaml 5.3.0. Running the rebuilt generator on independently reconstructed pinned source produced byte-identical `out/inventory.jsonl`; a second run was byte-identical to the first. This proves deterministic inventory generation for the tested input and environment. It does not establish complete package reproducibility or semantic coverage.

## Acceptance findings

### 1. The checker accepts fabricated physical evidence

`validate_physical.py:4–8` checks pins, two list lengths, and whether each supplied OID has its supplied length/hash. It never binds a row's path or mode to the pinned tree, never requires distinct rows, and never examines any application record. Its success message therefore overstates the check.

Independently constructed, count-preserving mutants produced these results. Internal path/span digests were recomputed where relevant.

| Probe | Actual result |
| --- | --- |
| Replace the first application's host with `not/in/the/pinned/tree.ml` and its application/callee spans with `[0,1]` | `validate_physical.py`: exit 0, `PASS physical evidence` |
| Replace the first application's arguments with `[["?invented",0,1]]` | `validate_physical.py`: exit 0, `PASS physical evidence` |
| Replace all 206 physical rows with copies of the authentic first row | `validate_physical.py`: exit 0, `PASS physical evidence` |
| Run `test_physical.py` against the forged published application artifact | exit 0, `PASS physical 206 38208` |

`test_physical.py:3–8` compares the cached generator inventory with the second walker, but only reads the published application artifact's `count`. It never compares the artifact's application list with either traversal. The supplied `independent.ml` omits argument metadata entirely. The permanent four-mutation suite exercises length changes or a nonexistent OID; it does not detect these coherent forgeries.

The alternative `validate.py` is not a working stronger boundary. On the unchanged valid candidate copy it exits 1 with `JSONDecodeError` at line 18 because it parses the independent walker's tab-separated output as JSON. Even after that format mismatch, its comparison at lines 20–23 omits arguments.

There is also no read-only public `verify` target. `Makefile:22–31` makes every physical check, mutation gate, and reproduction gate depend on `freeze-physical`, which rewrites the manifest and artifacts. A freshly regenerated artifact can pass while the originally supplied artifact was invalid. That is a generation test, not qualification of the frozen candidate.

Required correction: one working read-only verifier must independently authenticate the complete selected Git manifest, extracted source bytes, toolchain/cache authority, and the supplied complete application records. Compare ordered argument metadata as well as host/application/callee identities. Preserve input bytes through verification. Retain these coherent mutants alongside valid controls, and require source-specific refusal rather than an incidental traceback. Keep generation separate from verification.

### 2. Milestone 1's source-linked red characterizations were replaced with magic totals

`characterize_r8.py:5–9` recognizes the constants 19, 55, and 384 and an empty `opens` list. It does not read pinned source, independently establish expected bytes or control flow, or run the retained attacks. `--review` is merely copied into the receipt; the path is never read.

The actual R8 specimen returns exit 1 with four broad labels. More tellingly, a fake census containing only `{"counts":{},"opens":[]}` and a nonexistent review path also returns exit 1, reporting `Dune/module scope resolver absent`. `Makefile:18–19` accepts precisely that exit as the expected characterization outcome. It therefore cannot tell a complete required red suite from missing evidence.

The required named characterizations are absent: locked FC01/claim/refund purposes; the preceding-comment control; MODE/local calls; GEN3/5/7/10/11 finite flows; located-client exact bytes; real installed-client applications and outcomes versus documentation; Dune aliases/copies/generated modules; actual file/argv edges; and coherent deletion. The source-based historical mutation adapters are absent as well. `test_shared.py` runs current controller tests without freezing the reviewed checker or retaining the required compatibility red fixtures; it is not evidence for those characterizations. I did not run that unrelated current suite.

Required correction: implement the Milestone 1 matrix as independent assertions tied to pinned occurrences and source expectations, with exact per-case red receipts and positive controls. A missing record, test, review input, or fixture must be a failed obligation. Keep expected historical failures distinct from R9 acceptance. Do not use old totals as semantic evidence.

### 3. The scope output is an honest partial index, not Milestone 2's resolver

`scope_graph.py:5–9` assigns all 38,208 applications the same unresolved reason: `scope resolution requires Dune/interface declaration graph`. `test_scope.py:2` checks counts and that every resolution remains `unresolved`. No Dune parser, ownership graph, lexical binding identities, alias/shadowing certificates, or resolution checker exists in this package. Binder/module counts are not declaration proofs.

The extracted Dune files contain concrete obligations: `cabol_karda` / `cabol.karda` versus `karda_main`, private modules, the public-publish sublibrary, copied `family_frozen_data` and `family_strict_json`, generated CLI-path modules, and installed-client dependency context. They are neither resolved nor represented as separately owned Dune/source obligations. A list of application IDs does not describe these non-application obligations. The same limitation applies to physical documentation and `.karda` source files, whose bytes are retained in the manifest but whose future source obligations are not enumerated by this index.

The `physical-index-with-resolution-gaps` status is appropriately cautious; no false resolved route or ordinary-operation partition is claimed. Retain that status. The R9 authority nevertheless explicitly calls Milestone 2 an independent physical inventory **and real scope/binding resolver** (lines 232–236). This package has not completed it. Do not convert its generic gap count into complete coverage or accepted external dependencies. Later finite evaluation need not be implemented now, but the source-backed obligations and Milestone 1 regressions must remain explicit.

### 4. Executable/documentation separation and reproduction need precise limits

Both candidate walkers recurse into attribute payload expressions with the default iterator and do not tag their origin. In the tiny control, the real call `f 1` and the inert payload of `[@@@doc_sample f 4]` both appear as indistinguishable application records. The review walker marks the latter as an attribute application. This does not alter the verified pinned count, which has no such nodes. It shows that the general exclusion boundary required by the work order is not implemented or tested. Documentation/API references must be recorded separately from executable applications; a future payload must not silently become an executable call.

`reproduce.py:3–7` compares only archive hash, application count, and `(host,start,end)` digest between two runs of the generator. It does not compare newly frozen scope/application artifacts, callee/argument metadata, the scope graph, or checker results with the supplied candidate. It reuses an existing generator binary. Its retained `deterministic: true` receipt must be read as that narrow triple comparison, not full artifact reproducibility. My fresh-source and rebuilt-generator checks support the current snapshot, but do not repair the permanent acceptance gate.

Required correction: add executable versus attribute/documentation controls and independently check the new fields. Compare complete frozen physical artifacts in a separate fresh-source reproduction, with the compiler version and source authority bound. Leave final ledger-absent/invalid, broader semantic, and clean-room qualification to their assigned later milestone; do not claim those from this receipt.

## Commands and outcomes

The sole corpus-wide review command was:

```sh
timeout 120 python3 -u /tmp/karda-r9-physical-astra-review-20260917/audit.py
```

It exited 0 within the bound after recording the findings; this collector exit is not candidate acceptance. Its build/parser/check subprocesses each had a 30-second timeout. The exact commands and all 158 parser input paths are retained in `results.json`; the helper source is retained beside it. Principal commands and results were:

- `git -C /Users/angerman/Projects/zw3rk/cabol ls-tree -rz --full-tree e6827f7ef3aca40b685f08f7de10c36af280540e`, followed by per-row `git cat-file blob`: exact 206-row/source-byte equality.
- `ocamlc -version`: exit 0, `5.3.0`.
- `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o <review-dir>/<walker> <walker>.ml` for rebuilt candidate walkers and the separate review walker: all exit 0.
- `<review-dir>/review-walker <review-dir>/fresh-source <158 paths>`: exit 0, 2.828 seconds; exact equality of all 38,208 complete application records.
- Rebuilt analyzer over fresh source, twice: exits 0, 2.325 and 2.500 seconds; supplied inventory and repeated output byte-identical.
- `python3 test_physical.py` in the valid candidate copy: exit 0, 3.468 seconds.
- `python3 validate.py --repo /Users/angerman/Projects/zw3rk/cabol`: exit 1, 5.621 seconds, baseline traceback described above.
- `python3 validate_physical.py`: baseline exit 0; all three coherent forgery probes also exit 0.
- `python3 test_physical.py` with the forged published application: exit 0, 3.603 seconds.
- Tiny attribute controls: all walkers exit 0; candidate walkers include the inert payload without provenance.
- `python3 characterize_r8.py --r8 <fake-r8> --review /this/review/path/does/not/exist`: exit 1, one generic red label; actual preserved R8: exit 1, four generic red labels.

No original-package Make target was invoked because its physical check dependencies regenerate candidate files. No whole archive-reproduction command or mutation suite was run; the bounded independent reconstruction and isolated coherent probes were sufficient for this decision.

## Exact artifact hashes

All values below are SHA-256 of the unchanged reviewed package. The separate `before.json` contains every candidate file hash and filesystem snapshot.

| File | SHA-256 |
| --- | --- |
| `physical-scope.json` | `1182cd27113f22a88b0f1e9f27646fbb357dbc3ee15bf8bf87df30c6dc56ad8d` |
| `physical-applications.json` | `94a9016a0a0568f39b7213fefbfb0999a2332f4b91ef13852754e191719aab37` |
| `out/inventory.jsonl` | `676fc3e34508fc15bd5d0edaad1eb5969a9b2faeceee9e137cae6251c843b9dc` |
| `out/independent.jsonl` | `a3868cb4c4bd18cf5f5e445deb2bd4b7e4b4534662b3816e18d2cdcce6756199` |
| `out/scope-graph.json` | `8f6fd1987edb5eaaccb5d730af12f5aa08650467e7f24e25a3b8c8b0d081504b` |
| `out/characterize-r8.json` | `f06e7b6cf33b47f916ec04812ab67505a95c9fd5ef81f710d3915c633ae45780` |
| `out/reproducibility.json` | `60bd36afb7a6aeed9f8bed2934dba18ae2c8e15b07a58f63cf52573267a3ad4a` |
| `out/hashes.json` | `0688a501e3ede1fe35090f9813a9382bced99234a75953c823a33f448b8ee46f` |
| `Makefile` | `32a13bd926c1e265638c964d11562cd31ab7540bd2f193ff1773eb982193607f` |
| `analyzer.ml` | `688076ddf5a3271ad55c173204a9ba95015402fc811f541a7fa4a0380d0647f5` |
| `independent.ml` | `ab5b629eeb76f3ad3c8d1f1fc347ed6f6a7019cd09ce8b4e337ea5993c63d39e` |
| `freeze_scope.py` | `41c9182dd625d61af05093d05580644d3118f2c7abab76f721c43a7bd8998262` |
| `physical.py` | `87e2c655d81a5a9ed45ef24349b2f385486b19b7085363b9800002e27ee01abd` |
| `validate_physical.py` | `277f70902ef0e071c19e138b32b34fd4298c2da2b3130d92ce8762e293e769b3` |
| `validate.py` | `c3829ca9be0ab368db8d03d5599b6775846939f46e910a5fd43c9a58dae21ef5` |
| `check_scope.py` | `cb3e1a71493d0126894f98a608ad7b819569dc2c4ca2c639812ddc34726e9d56` |
| `scope_graph.py` | `dfeeb5b312d96ff0aa8b5c579d6ab6417f676ba965ddeef3d92e722a7479e501` |
| `characterize_r8.py` | `a7289091dc6ce780ed0b0f2be4298260f37b441ce773322cfef8f024b803784f` |
| `test_physical.py` | `6d324cd962c105e7200e48e045305a90dbc4b474667c1b5ce3af170e721882a1` |
| `test_scope.py` | `d3378b3708ef7d5c135ecf8eafdce0bb8d82ed7627b5404132a8c9cf8f3a3aea` |
| `test_mutations.py` | `ea4a932f10ea23aaddccd6886adeabea1b8a9535145f88792333b8cd3ab479ec` |
| `test_shared.py` | `34e034c6cbbc55dd3d4503bd1b1ce38351c9d0557a79d5273167833d6f6a526c` |
| `reproduce.py` | `c96a285af5e56e38af3ae4a3d79efe707660909e986a6a7700e83a4fd3653e42` |
| `artifact_hashes.py` | `e18dd8179675a7da096754673991e4cf6a78d6f311bd5abe013314809846334e` |
| `build/analyzer` | `e6137e9a8d1530eba4dceac48054e6a2bfc6239d66c086b7e7826ee409041d53` |
| `build/independent` | `a89d2006ac5b342c18fc23903bacfbee2e1b8fd9cd863101e20e6272cedadfc1` |

Review evidence hashes:

- `audit.py`: `15e558e6136e042d424af820e2de2e68927e86c2ea9ad55d984def2f25eb7bcd`
- `review_walker.ml`: `8e65cb6d79c89e370992b05edb02116d81ac3e80c05adc2668a6095570999fba`
- `before.json`: `ca328058b1bd09035fee2eee076f4669a758e3328a14cdc3a749b8acbfa8d41c`
- `results.json`: `dfc2974478014e92f697d9a789449c1bd0a5d94156e6818a3aa55e1c04297980`

## Residual milestones and preservation

Milestone 1 remains open for real source-based red fixtures, historical attack adapters, and the explicit shared compatibility boundary. Milestone 2 remains partial for a protected physical verifier and the required Dune/scope/binding resolver. Re-review these bounded corrections before advancing.

Milestone 3 still owns finite source evaluation and call contexts. Milestone 4 still owns products, assertions, real virtual hosts, and dependency closure. Milestone 5 still owns complete mutation resistance and honest shared projection. Milestone 6 still owns final clean-room, ledger-independent, deterministic qualification. None is accepted or silently removed by this physical review. The bytes of every selected finite file are retained, but completeness of all finite embedded/builder/generated source instances is not yet established.

The audit confirmed all 250 candidate files unchanged in bytes, hash, inode, and mtime. The pre-existing dirty protected ledger remained 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`, SHA-256:

`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`

Only this review report is authorized for the controller commit. No integration, push, or deployment is approved.

# Karda Stage 0 R11 — independent Milestones 1–2 review

**REJECT.** The physical inventory and refreshed artifact hashes remain valid. Application deletion and several simple forgeries are now rejected. However, the scope certificate still assigns false lexical bindings and incorrect Dune ownership, its checker accepts coherent false evidence, and its nine R8 controls do not exercise the required regressions. Preserve the physical progress; do not qualify Milestones 1–2 or advance dependent semantic work on this certificate.

## Candidate, authority, and review limits

- Immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB`, commit `8e38322b1f2f01b8b96fe37b0b6c8b555c4d3fb0`.
- Range: R10 `eadc199`, red contract `3bfb354`, implementation `261e687`, corrected reproduction receipt `e8122c3`, analyzer manifest pin `8e38322`.
- Source authority: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Read authorities: supplied/global and repository `AGENTS.md`; locked five-language migration goal; `locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`, including the shared host-evidence dependency; R9 design/physical reviews; and the R10 rejection. No applicable `CONTEXT.md` was found in the checked working paths. The Astra provider override applies.
- Retained evidence: `/tmp/karda-r11-astra-review-20260917/`, including audit scripts, source fixtures, report copies, commands, diagnostics, and before/after snapshots.

This review used read-only source/Git inspection and bounded tiny controls. The tiny scope package copies the candidate's unchanged Python tools and `independent.ml`; its real compiler-libs traversal parses **11 hosts and 14 applications**. No production denominator or expected result was substituted inside the checker. Source fixtures and generated certificates live only in the review directory. Characterization tests likewise run in a separate package copy. No full production parser run, reproduction, Dune/frontend build, corpus suite, full mutation suite, or integration ran. This is not clean-room reproduction.

## Physical and artifact facts confirmed

An independent `git ls-tree -rz --full-tree` selection and `git cat-file --batch` comparison authenticate all **206 distinct physical rows**: path, mode, blob OID, byte count, SHA-256, and row ID. Every extracted source file equals its pinned blob. There are **122 implementations and 36 interfaces**. The exact sorted path-array digest remains:

`e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`

All **38,208 complete physical application records**, including callee spans and ordered argument labels/spans, equal the preserved independent R9 review walker's records. Its source and result hashes were authenticated against the committed R9 review; the walker output SHA-256 is `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`. This is fresh exact comparison against retained independently parsed evidence, not a claim to have rerun the entire parser. The physical-span digest remains:

`d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`

The supplied scope graph has 158 hosts, three Dune records, 38,208 unique application IDs, and exactly the same complete physical application fields. Its reported classifications are:

| Resolution kind | Count |
| --- | ---: |
| lexical-declaration | 11,580 |
| module-member | 2,468 |
| prelude | 480 |
| missing-module | 9,588 |
| missing-name | 6,332 |
| non-identifier | 7,748 |
| dynamic-callee | 12 |

Thus its stated split of **14,528 bound and 23,680 unresolved/dynamic** is arithmetically exact, and every nonbound application has an obligation string. This establishes physical coverage, not binding correctness or completeness of non-application obligations. All **2,468 module-member entries marked bound also have outstanding export obligations**.

All 12 entries in `out/hashes.json` match current file bytes, including the new analyzer source pin. The tool sources are tracked at the reviewed commit and have no diff. Observed OCaml is **5.3.0**. `validate.independent_apps` now rebuilds the walker in a temporary output and ignores `KARDA_R10_WALKER` by default; the public paths do not enable its override. Those are useful R10 repairs.

## Blocker 1 — source-order regex is still not lexical scope

`scope_graph.py:84–114` collects declarations with whole-file regex; lines 140–145 choose the latest preceding name without a visibility interval, binding group, enclosing module, or environment. The checker imports and repeats this exact implementation. Tiny controls through the real parser and production resolver demonstrate:

| Source case | Observed result |
| --- | --- |
| Ordinary top-level `let f x = x; ... f 1` | Correctly bound; positive control |
| Only `(* let ghost x = x *)` followed by `ghost 1` | Correctly unresolved; comment/unknown control |
| A local `let f ... in f 1`, then a later outer `f 2` | Both calls bind to the inner declaration; outer scope is not restored |
| `let apply f = f 1`, then top-level `f 2` | Both bind to the parameter; the parameter escapes its function |
| `module M = struct let hidden x = x end`, then unqualified `hidden 1` | Falsely bound to the module's private lexical declaration |
| `let f x = x` followed by nonrecursive `let f x = f x` | RHS binds to the new `f`, rather than the preceding declaration |
| `module M = struct let f x = x end; ... M.never_defined 1` | Marked bound, although no such member exists; export proof left as text |
| Raw string `{\| let ghost x = x \|}` followed by `ghost 1` | String content becomes a declaration and the unknown call is marked bound |
| Character literal `'"'` before a valid declaration/call | Masks the following source and makes the real binding unresolved |
| A preceding UTF-8 lambda in a comment | Declaration `f` recorded at character offset 12, although its byte offset is 13 |

The raw-string row above escapes the pipe only for this table; the retained `.ml` fixture contains ordinary OCaml `{| ... |}` bytes. The authentic tiny certificate containing these wrong bindings passes `check_scope.py` with exit 0. This is a shared producer/checker error, not merely a malformed-report rejection gap. `inspect_source`, used by the permanent lexical test, is itself another regex application finder and does not substitute for these AST-backed controls.

Dune parsing now handles balanced lists and ordinary line comments, but ownership remains unsound. `dune_owner` at lines 326–333 treats flattened module atoms as membership and returns the first stanza name. The tiny explicit `(library (name actual) (modules probe))` control succeeds, but:

- `(modules :standard \ probe)` still assigns excluded `probe` to `actual`.
- Default library modules return a synthetic `dune-context` string, without an explicit ownership obligation.
- `(tests (names first second) (modules first second))` assigns `second.ml` to `first`.
- Copy stanzas lose their source operands; generated rules lose their target/output connection. `wrapped`, `private_modules`, interfaces, exports, includes, and relevant compilation context are not reconstructed.

This affects the real supplied graph: `test_karda.ml`, `test_family_policy.ml`, and `test_gen3_aliases_control.ml` are all assigned owner **`test_datum_bound`**. Both real `copy_files#` records have empty dependencies. The rule records retain selected dependency text and an S-expression hash, but no generated target or source-to-output edge. Those hashes do not establish the missing obligations. There is no independent enumeration of these non-application Dune/module obligations.

Required correction: use the accepted shared host-evidence foundation and a separately reviewed Karda adapter, as the current work order requires. Establish AST byte spans, persistent lexical environments, exact declaration identities, Dune contexts, and interface/export proofs. Keep unsupported or pending obligations explicit; do not count an unproved module export as resolved. Preserve these paired controls before the correction.

## Blocker 2 — checker repairs are real, but coherent forgeries still pass

The checker now reparses application obligations and compares full application records, obligation text, and Dune stanza records. Bounded report-copy controls show both the improvement and the remaining holes:

| Tiny certificate mutation | Exit and diagnostic |
| --- | --- |
| Authentic certificate | 0, 11 hosts / 14 applications |
| Delete all applications and reset all three totals | 1, `application count` |
| Forge application span and binding evidence | 1, `complete independent application records` |
| Forge Dune stanza names, leaving source unchanged | 1, `Dune stanza contents` |
| Remove an unresolved obligation's content | 1, `obligation src/karda/dynamic.ml:8` |
| Coherently classify every application unresolved | 1, `resolution src/karda/dynamic.ml:8` |
| Duplicate a host record | **0** |
| Replace module-member `binding_decl_id` with `invented-declaration` | **0** |
| Change Dune source owner and regenerate its graph, leaving `physical-scope.json` unchanged | **0** |

The final attack changes only the review copy. Its unchanged physical row expects Dune SHA-256 `a970cc8c1a462ec87f0afc7b1eff04da55e8d1f12a361815732ffc11a06aa1f1`; tampered source and graph both use `162aeb44fe7c2cd87d45b16307f7929eec538c3289f982cbf6010dbc2b3bede3`. The checker accepts that mismatch because it compares Dune records with current source, but never authenticates Dune source against its frozen physical row (`check_scope.py:57–66`). The independent physical verifier would be expected to reject such source drift; this probe establishes the missing binding in the scope-checking entry point, not a bypass of that separate verifier.

Duplicate hosts disappear in the dictionary conversion at line 54. Declaration identity is compared only for `lexical-declaration` at lines 122–124, leaving module-member IDs unchecked. More fundamentally, lines 84 and 100 call the producer's declaration/resolution functions. This violates the R9 design's explicit separation of producer and checker and makes false source semantics pass both sides.

Required correction: independently enumerate/replay source obligations and bindings; authenticate every Dune input; reject duplicates; check every identity field; and cover non-application Dune/module obligations. Exact physical cardinality and a nonempty obligation string cannot establish this semantic closure.

## Blocker 3 — nine executable scripts are not nine semantic R8 regressions

The authentic copied package returns `PASS source-bound R8 controls=9`. Missing R8 and missing review inputs now fail separately with exit 1. Source hashes are checked. These repairs are confirmed, but `characterize_r8.py:57–82` still checks only file nonemptiness, the text `require[`, declaration-name subsets, a regex matching `assert|compile|run|test`, or the presence of a Dune stanza. It does not execute the named per-occurrence byte, purpose, scope, control-flow, product, installed-client, file/argv, or deletion assertions.

For example, the preceding-comment control only checks `require[` in `claim.karda`; it never constructs the paired OCaml comment hosts. GEN3/5/7/10/11 accept an application-like word. The located-client case checks declaration names rather than exact source arguments. The coherent-deletion case checks that the two physical JSON files are nonempty. No old R8 census is inspected. Supplying the actual preserved R8/review directories produces only `FAIL: missing R8 input`, because this replacement expects its own new manifests rather than adapting the preserved specimen.

Coherent mutations of the copied inputs give:

| Mutation | Result |
| --- | --- |
| Remove eight control IDs from both manifests | **exit 0, `controls=1`** |
| Remove the refund assertion while its path remains required by the review manifest | **exit 0, `controls=9`** |
| Replace all assertion kinds with `nonempty`, preserving authentic files/hashes | **exit 0, `controls=9`** |
| Replace claim source with only `% require[ exists only in a comment\n`, updating its assertion hashes | **exit 0, `controls=9`** |

The manifests are mutable inputs to this checker; equality between their supplied ID sets does not establish the required set. Lines 107–110 check supplied assertions against allowed paths but never require every expected path to have its required assertion. The review manifest does not independently authenticate source hashes or expected semantic content. It also does not prevent weaker assertion kinds. The probes intentionally preserve coherent local hashes; rejection cannot rely on incidental hash drift.

Required correction: retain the actual source-bound historical R8 adapters and their red diagnostics, freeze exact required assertion identities/semantics independently, and require complete path/occurrence coverage. Each named control needs a semantic positive and negative. Missing assertions and blanket weaker classifications must fail. The shared compatibility boundary remains a separate prerequisite; it was not qualified by these tests.

## Reproduction and manifest limits

The current receipt explicitly says **`complete: false`** and says the fresh-source implementation was not rerun under the R11 bound. That honest limitation is retained. The old two-run values do not become a new source-rebuild receipt merely because a matching analyzer hash was added. No full reproduction claim is made here.

Code inspection confirms `reproduce.py` now compiles the analyzer from copied source in each fresh archive. It still derives selected paths from the supplied scope, records rather than enforces the compiler version, does not independently regenerate/compare the complete physical manifest or scope certificate, and does not invoke the independent verifier. On a future successful run it would still emit `complete: true`; that flag must be scoped to what was actually proved. Final sealed reproduction remains Milestone 6 work.

The refreshed hash manifest is authentic for its 12 listed files, but neither validation entry point verifies it. It omits active `independent.ml`, `validate.py`, and both new characterization input manifests. Their bytes are pinned by this review's candidate commit and evidence below; the listed manifest alone does not authenticate the entire proof toolchain. These are limits on qualification, not a claim that the currently listed hashes are stale.

## Commands, evidence, and preservation

Executed top-level audit commands:

```sh
timeout 30 python3 /tmp/karda-r11-astra-review-20260917/passive_audit.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r11-astra-review-20260917/probes.py
timeout 30 python3 /tmp/karda-r11-astra-review-20260917/final_audit.py
```

All exited 0. Collector success means findings were retained, not candidate acceptance. Tiny generator subprocesses were capped at 15 seconds; checker and characterization calls at 10 seconds. Exact argv, stdout, stderr, and individual exits are in `probe-results.json`, including two supplementary 10-second calls for actual preserved R8 inputs and a missing review input. The real walker builds inherit the candidate's internal 30-second bound within those shorter outer limits. No command timed out. Production `make check`, `test-r11`, full mutation/reproduction, corpus, and integration gates were not run because they exceed this tiny-review scope and the observed blockers already decide the checkpoint.

| Reviewed artifact | SHA-256 |
| --- | --- |
| `physical-scope.json` | `1182cd27113f22a88b0f1e9f27646fbb357dbc3ee15bf8bf87df30c6dc56ad8d` |
| `physical-applications.json` | `94a9016a0a0568f39b7213fefbfb0999a2332f4b91ef13852754e191719aab37` |
| `out/scope-graph.json` | `b9e43ee7a57ab9dfc0d391b6e69b4da6fcfbc6640cccb37cecfead4a4082d3ca` |
| `out/characterize-r8.json` | `f9901feee12eb37146df05db0be2bdb161735490486a601b82be357fe7b621e7` |
| `out/reproducibility.json` | `b6dbea395f9aa741f754db62bb88955d4e4578450b80439adae7c2a034643639` |
| `out/hashes.json` | `cbbdd4405b5ade731a5f7fbb10078408576ec50dd81494adbd315dad4213a64c` |
| `analyzer.ml` | `615e6d02319ad498f973b45049b188b71c1087e20ed480792d5a31e7a01c5a87` |
| `independent.ml` | `08c7972b3690255baacf4c00c42595f347fb2a07ba623b674bd76178ce7cc6cb` |
| `validate.py` | `4df8943cedd0a02fdec12f8161857e7c5d248675b991020450672099f20ef6b6` |
| `scope_graph.py` | `8aceeb6c3217f7f413fe63b1dcdc6593adb3baef2f5248576d1d429a77fded30` |
| `check_scope.py` | `3b6afd7f742fc57574ac85108da0e98989da588a62e62ca28cbd469116458e4d` |
| `characterize_r8.py` | `28310b9c82d86fe514ff37e826ec3512bbc33138aa10bbe455ad43c8b6969ed5` |
| `tests/r8/manifest.json` | `49f35b7815629655f6073756fa960da7eb9de9dce1ed96ee1e335d7bc7b0bffb` |
| `tests/review/manifest.json` | `248091ec7d6f7f2d9242187ebd867b90cc15bd1e381a2ac03d323888de69b300` |

Evidence hashes:

- `passive_audit.py`: `2366a642c974acd8a7a1db8911fa40e8f37c819eed9a298650b2bbf0aff3d5f9`
- `passive-results.json`: `07e70cd25f01e6471cce620d873fb792cdb40d61978b8813d5d0a265b0932a87`
- `probes.py`: `bf92a2d1ae5614611e40da7c40428dc961e82446b0a05db3e732fbaec6c03204`
- `probe-results.json`: `1c2436ffce7787136415c9ae4591921f763bce0c34513df92989f858621bdf83`
- `before.json`: `e2f2c4b6c56fd4f0c8308b96266b6bad32ea73de93a362559346b4328d0ede14`
- `final_audit.py`: `6a653ff4b8cb8cd6870d341804a4b2c1d5a51868cf2adeefd016e7c1c4211f4f`

All **256 candidate files** retain their bytes, hashes, inode, and mtime; none was added. Candidate Git status remains clean. The protected dirty ledger retains size 11,628,007, inode `233350408`, mtime_ns `1789392383807807861`, and SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. It was neither modified nor staged.

Milestones 1–2 remain partial. The smallest next correction is the source-bound red suite above, followed by the reviewed shared lexical/Dune foundation and Karda adapter, with an independent obligation checker and actual historical R8 adapters. Milestones 3–6 retain finite evaluation, products/assertions, virtual hosts, dependency closure, broader mutation resistance/shared projection, and sealed reproduction. No later obligation is removed. Only this review report is committed. No push or integration occurred.

# Karda Stage 0 R10 — independent Milestones 1–2 review

**REJECT.** The frozen physical snapshot remains correct, and the physical verifier has useful repairs. The new scope graph does not prove resolution: it assigns every application `resolved`, including unknown names, comment-only declarations, and dynamic callees. Its checker accepts complete application deletion and fabricated binding/Dune evidence. The claimed R8 characterizations still do not exercise R8. Retain the physical work as partial progress; do not accept this checkpoint or advance dependent semantic work on its certificates.

## Reviewed package and authority

- Immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB` at `eadc1997a2c41f9298d7c45e39752bed5dfe971d`.
- Review range: preserved R9 `431ab22`, red contract `76d646b`, then R10 `eadc199`.
- Source authority: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Authorities read: applicable supplied/global and repository `AGENTS.md`; `lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`; `locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`; R9 design, R8 rejection, and `karda-stage0-census-r9-physical-astra-2026-09-17/REVIEW.md` under `lode/critical-review/`. No applicable `CONTEXT.md` was found in the checked working paths. This review applies the Astra provider override.
- Retained review evidence: `/tmp/karda-r10-astra-review-20260917/`. `before.json`, `passive-results.json`, `probe-results.json`, and `immutability.json` bind observations to the unchanged candidate. Probe sources, report copies, and subprocess stdout/stderr are retained beside them.

The controller granted two bounded leases for tiny/report-copy probes, first 30 seconds and then one final 60 seconds. Both were released. No full 38,208-application regeneration/reproduction, frontend/Dune build, corpus suite, full mutation suite, or integration ran. Tests that write reports ran only in the review directory. Neither candidate nor migration ledger was modified.

## Physical facts and repairs confirmed

An independent selection from `git ls-tree -rz --full-tree` and `git cat-file --batch` authenticated all **206 distinct rows**, including each path, mode, blob OID, byte count, SHA-256, and row ID. Every extracted source file equals its pinned Git blob. The selection contains **122 implementations and 36 interfaces**. The exact sorted path-array digest remains:

`e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`

All **38,208 complete application records**, including callee spans and ordered argument labels/spans, exactly equal the independent R9 review walker's retained output. I authenticated that earlier review's walker source and result hashes against its committed report. The current physical artifact bytes are unchanged from R9. The physical-span digest remains:

`d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`

This is a new exact comparison against preserved independently parsed evidence, plus fresh Git/source authentication. It is **not** a claim that this review reran the full parser or fresh archive reproduction. The retained independent walker's output hashes to `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`.

`validate.py` now reconstructs the Git manifest, reads source bytes, checks duplicate rows/applications, and compares complete application records with its second compiler-libs traversal. `validate_physical.py` delegates to it. The public `verify` target no longer regenerates its supplied physical files. Both walkers now skip attribute payloads. The observed compiler is OCaml **5.3.0**.

To test validation branches without a corpus run, the review used an isolated two-file Git source tree containing two executable applications and one inert attribute application. It imported an unchanged copy of the validator, substituting only the tiny source pin, expected denominator, and expected digests in memory. Its walker was compiled from the candidate's unchanged `independent.ml`; the supplied-walker environment path pointed to that review build. Thus these results are bounded characterization of the real validation logic, not a production-denominator acceptance run:

| Tiny control | Result |
| --- | --- |
| Authentic source and complete application records | exit 0, `rows=2 applications=2` |
| Forged host | exit 1, `application host` |
| Forged application span | exit 1, `application span` |
| Forged argument label with otherwise valid spans | exit 1, `complete independent application records` |
| Application deletion with updated count/span digest | exit 1, `application count` |
| Repeated application with updated span digest | exit 1, `duplicate application` |
| Repeated physical row | exit 1, `duplicate physical paths` |
| Reordered physical rows | exit 1, `path digest` |
| Forged row hash with coherent path digest | exit 1, `selected Git manifest` |
| Injected source-read `PermissionError` | exit 1, `missing reconstructed source`, no traceback |
| Executable applications versus attribute payload | exactly two executable applications; attribute application excluded |

These repairs address the earlier physical acceptance defects on the tested controls. They do not establish the scope, historical-regression, or reproduction claims below.

## Blocker 1 — blanket resolution and an unsound certificate checker

The supplied graph contains exactly 158 hosts, 38,208 applications, and three Dune file records. Its claimed split is 38,208 resolved and zero unresolved. The actual resolution classes are:

| Class | Applications |
| --- | ---: |
| `imported-or-external` | 18,926 |
| `lexical-declaration` | 10,503 |
| `dynamic-callee` | 7,760 |
| `module-qualified` | 1,019 |

These numbers authenticate what the artifact says, not the truth of its bindings. `scope_graph.py:72–99` extracts declarations with regex over whole source text, has no lexical scope or source-order environment, and treats any identifier-shaped unknown as `imported-or-external`. Lines 157–169 then label every result `resolved`, including dynamic obligations. No interface export or exact declaration identity justifies this promotion.

Tiny source-backed probes through the candidate parser and resolver demonstrate the failure:

- Ordinary `let f x = x` followed by `f 1` receives a local binding, the positive control.
- `module M = struct let f x = x end; open M; f 1` receives a synthetic host-local `f`, not the declaration exported through `M` and the open.
- The valid qualified call `M.f 1` in the same module structure becomes `imported-or-external`.
- Two calls to different shadowed `f` declarations both receive exactly `src/karda/shadow.ml:local:f`.
- `never_defined 1` is accepted as `imported-or-external` without a declaration or library witness.
- Adding only `(* let never_defined x = x *)` changes that unknown call into a claimed lexical declaration.
- A forward reference to a later non-recursive binding is claimed local.
- Function parameter `f` is treated as external; `let rec loop x = loop x` records `rec` as the declaration and treats `loop` as external.

Dune ownership is similarly asserted by pathname. `dune_owner` at lines 28–35 ignores its text argument. A tiny actual `(library (name actual_owner) (modules probe))` is parsed with owner `actual_owner`, but the host is assigned `cabol_karda`. All test clients receive a synthesized `test.karda.<stem>` owner. The regex Dune reader does not implement S-expression/comment/string semantics, `names` for plural tests, private modules, wrapped exports, interface contexts, or the rule/copy/generated-module binding obligations required by the authority. Seeing three file hashes is not proof of ownership.

The checker imports the producer's `dune_owner`. It never reconstructs application obligations or lexical bindings. It checks that supplied application IDs are unique and that evidence/kind strings are nonempty. It checks whole Dune-file hashes, but does not replay supplied stanza content. Exact report-copy probes, preserving authentic source files, produced:

| Supplied graph | `check_scope.py` result |
| --- | --- |
| Unchanged candidate | exit 0, `hosts=158 applications=38208 dune=3` |
| Delete **every** application; coherently set application/resolved totals to zero | exit 0, `hosts=158 applications=0 dune=3` |
| Set every callee to `never_defined`, every span to `[0,0]`, and every binding/kind to `invented` | exit 0, `hosts=158 applications=38208 dune=3` |
| Replace every Dune stanza list with an invented stanza/owner; retain file hashes | exit 0, `hosts=158 applications=38208 dune=3` |

The first authentic run completed before the initial collector timeout; its stdout/stderr are separately retained. The three attacks completed in the final bounded run. The permanent scope tests only check totals/nonempty fields and two superficial corruptions. They do not protect the semantic claims.

Required correction: replace pathname/regex/fallback resolution with independently checked declaration identities, source-order lexical environments, Dune ownership, and interface/export context. Unknown references must remain explicit blockers. Dynamic calls need precise obligations, not blanket resolution. The checker must enumerate expected applications and non-application Dune/module obligations from source before inspecting the certificate. Preserve the above controls as rejection regressions with their authentic positives. The existing shared host-evidence work order is the appropriate bounded foundation; its acceptance and a separately reviewed Karda adapter remain prerequisites, not facts already established by this package.

## Blocker 2 — R8 characterization is source text search, not a regression suite

`characterize_r8.py:19–78` substitutes nine lists of regex needles for the required source-linked semantic assertions. The script hashes selected source files, which is useful provenance, but does not derive expected purposes, exact input bytes, binding identities, products, branches, or dependency edges. For GEN3/5/7/10/11, finding `assert|test|let` is sufficient. Its alleged preceding-comment boundary just finds `%` and `Policy:` in a Karda file. The required paired OCaml comment hosts are never tested. The MODE control examines a different client file from the specified `test_karda.ml` calls. The locked fixture/claim/port purpose and refund metadata are not established.

The final control still recognizes literal `206`, `38208`, and the path hash. Thus magic constants remain, but the larger problem is that text presence has replaced executable semantic checks. `--r8` and `--review` are expressly treated as provenance strings; neither is read.

In a separate package copy using the unchanged candidate sources and physical files, this exact command returned exit 0 and `PASS source-derived R8 controls=9`:

```sh
python3 /tmp/karda-r10-astra-review-20260917/characterization-copy/characterize_r8.py \
  --r8 /does/not/exist/r8 --review /does/not/exist/review
```

The test ran within the final 60-second collector and its own 10-second subprocess bound. No real R8 defect was exercised. The supplied receipt's `passed: true` cannot qualify Milestone 1.

Required correction: implement the already specified per-occurrence byte/AST/control-flow assertions, paired positive/negative transformations, retained R8 test adapter, and shared compatibility red fixtures. A missing R8 artifact or required assertion must fail. Retain actual red diagnostics from preserved R8; do not turn source-needle matches into green semantic evidence.

## Blocker 3 — reproduction and artifact authority are overstated

This finding is from code and artifact inspection; the full reproducer was deliberately not run.

`reproduce.py:35–76` now extracts a pinned Git archive into two temporary paths and compares all canonical application fields against the candidate. This improves the earlier triple-only comparison. It still invokes the existing `build/analyzer` binary, does not rebuild it from reviewed sources, does not check compiler version, and does not regenerate/compare `physical-scope.json` or the scope certificate. It obtains its input path set from the supplied scope. It does not invoke the independent verifier. Its receipt's `complete: true` therefore exceeds what it checks.

`out/hashes.json` still contains the R9 hashes for both changed reports:

| File | Receipt claim | Actual SHA-256 |
| --- | --- | --- |
| `out/scope-graph.json` | `8f6fd1987edb5eaaccb5d730af12f5aa08650467e7f24e25a3b8c8b0d081504b` | `f0cd95350ecd7feb97323287984e6f85eb39d29c64544a3cfedbd7209516e358` |
| `out/characterize-r8.json` | `f06e7b6cf33b47f916ec04812ab67505a95c9fd5ef81f710d3915c633ae45780` | `e0e6da8419ae64e6e806cb3990b6eb92db5078287d70308926d8869064e0fe2f` |

Neither `validate.py` nor `check_scope.py` validates that manifest. The physical verifier also accepts an arbitrary executable from `KARDA_R10_WALKER` without binding its source/hash/compiler identity. The review used this hook only with its own compiled unchanged walker; no cache-substitution attack was run. The existence of the unchecked hook and absent compiler/version checks remains a source-inspection limitation on tool authority.

Required correction: rebuild reviewed walkers in fresh outputs; pin/check toolchain and tool sources; independently regenerate and compare the complete selected physical manifest and complete application records; validate the supplied frozen artifacts read-only; refresh and verify every manifest hash. Scope certificates must be compared once their underlying resolver is correct. State exactly which artifacts a receipt proves. Final ledger-independent sealing and later semantic qualification remain their assigned milestones.

## Commands, bounds, and preserved evidence

The executed top-level audit commands were:

```sh
timeout 30 python3 /tmp/karda-r10-astra-review-20260917/passive_audit.py
timeout 30 env PYTHONDONTWRITEBYTECODE=1 python3 /tmp/karda-r10-astra-review-20260917/probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r10-astra-review-20260917/probes_incremental.py
```

The passive audit exited 0. The first probe collector exited **124** after the authentic scope-check receipt; it had not saved its in-memory aggregate, so those unretained results are not claimed. The smaller incremental rerun exited 0 and retained all reported controls. Git/read-only subprocesses were bounded; the tiny walker build used the validator's 30-second bound within the first 30-second process limit. Checker/characterization subprocesses were capped at 10 seconds. The incremental rerun reused only that locally compiled tiny walker and recorded each result before continuing. Its full argv/stdout/stderr are in `probe-results.json`. The collector's exit 0 means findings were recorded; it is not candidate acceptance.

No package `make check`, `test-r10`, `test-scope`, mutation suite, or full reproduction target ran: some regenerate reports, and broader execution lacked authorization under the final bounded lease. The smallest useful next work is the scope-checker deletion/forgery red suite and real R8 characterization adapter, followed by the source/scope foundation checkpoint. Rerunning a broad green gate cannot repair these observed acceptance failures.

| Reviewed artifact | SHA-256 |
| --- | --- |
| `physical-scope.json` | `1182cd27113f22a88b0f1e9f27646fbb357dbc3ee15bf8bf87df30c6dc56ad8d` |
| `physical-applications.json` | `94a9016a0a0568f39b7213fefbfb0999a2332f4b91ef13852754e191719aab37` |
| `out/reproducibility.json` | `eac53f34b8bf1824c80b37d074d181e76a8e6f4f5995d3c7196e00eb5a83863a` |
| `out/hashes.json` | `0688a501e3ede1fe35090f9813a9382bced99234a75953c823a33f448b8ee46f` |
| `validate.py` | `1e72c1c42cebf90c453206f8a801f54e95980869f0543e4d3880289724972056` |
| `independent.ml` | `08c7972b3690255baacf4c00c42595f347fb2a07ba623b674bd76178ce7cc6cb` |
| `scope_graph.py` | `38eabcbfa18c6f68704a5670e9ed85b7ae752aef5e54a8ea778175c95cffa737` |
| `check_scope.py` | `e92d013d0378c76980f16ea9e3bceac4f882b372dde850e60e119ad84d0b3e1e` |
| `characterize_r8.py` | `194e70f4cf7ea46b4918d691aafbb0e3b8b19977a5e04d98302772989e79d6fe` |
| `reproduce.py` | `8958039bcbae2d1d345eb2c3b8c18d25b980792e35b670bc4ecce0a4926ac00b` |

Review evidence hashes:

- `passive_audit.py`: `4692a369a1cdcf10532b613a719a4c7c0153801b9ca6d2ab011af4a22437ad10`
- `passive-results.json`: `4cee29f218fd83d3c4e8a027226c6321a532527e52edfdd00be3b335eb8cc08b`
- `probes.py` (timed-out collector): `f260681914d35cd946cff0aa911a42eec64ad12102d2c720eb9507a2fc55d948`
- `probes_incremental.py`: `8e7352334d19fb48e29ab8c97ddd35e9a890342e6821867ff2424e5ad6e6674b`
- `probe-results.json`: `4c2f35dee11ce1392cfdf8ff7186d76f085fff74a289eed189ee526561b0c49b`
- `before.json`: `9b30089ec1e2c88bb949c020ca5319a655a1f62c8f1db0cd979a9deeeb4ee9db`
- `immutability.json`: `95a0cb02402652b72548f09c8de149c16184a91fa2573c291c44ae39c1a473bc`

## Preservation and remaining scope

All **253 candidate files** retain their bytes, hashes, inode, and mtime; no candidate file was added, and its Git status remains clean. The pre-existing dirty ledger remains 11,628,007 bytes, inode `233350408`, mtime_ns `1789392383807807861`, SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. It was neither altered nor staged.

Milestones 1 and 2 remain partial for the reasons above. Milestones 3–6 still own finite source/call evaluation, products/assertions, executable virtual hosts and dependency closure, complete mutation resistance/shared projection, and final sealed reproduction. Those obligations are not removed and were not required to be completed for this bounded physical checkpoint review. Only this report is committed. No integration, push, or deployment occurred.

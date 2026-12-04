# Karda Stage 0 R12 — independent Milestones 1–2 review

**REJECT.** The preserved physical inventory, SHA-256 declaration IDs, duplicate-host rejection, and Dune source authentication pass the bounded checks below. The new AST traversal still produces false lexical and module bindings, and the checker accepts them. It also trusts a replaceable cached semantic executable. The nine R8 controls authenticate snapshots but do not exercise their required semantics. Preserve the physical progress; Milestones 1–2 remain partial and dependent semantic work must not advance on this certificate.

## Candidate, authority, and limits

- Immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB` at **`f6c7b51f955eb0481e59274eadf2080df594607a`**.
- Reviewed range: R11 `8e38322`; R12 red contract `26d0e66`, implementation `ba0e78c`, manifest refresh `82abfbd`, SHA-256 correction `f6c7b51`.
- Source authority: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Read authorities: supplied/global and repository `AGENTS.md`; locked five-language goal; Stage 0 work orders and their shared host-evidence dependency; R9 design; shared OCaml host-evidence foundation design; and the R11 rejection. No applicable `CONTEXT.md` was found in the checked paths.
- Retained evidence: **`/tmp/karda-r12-astra-review-20260917/`**. It contains the audit scripts, source fixtures, certificates, exact commands, complete diagnostics, compiler oracles, and preservation snapshots.

Only read-only inspection and bounded small controls ran. The principal copied package parses **21 hosts / 31 applications** with the candidate's unchanged tool sources. Its checker harness supplies the two SHA-256 authority constants for those independently constructed tiny physical files; it does not replace the parser, resolver, expected records, or counts. This fixture adaptation is explicit and is not claimed as a bypass of the production physical-file pins. Separate copies hold the nine characterization hosts and the object/first-class-module controls. No candidate file was executed through an entry point that could write into the candidate.

No full production parse, reproduction, Dune/frontend build, full mutation suite, corpus, shared-ledger gate, or integration ran. None is implied by this review.

## Verified physical progress and repaired checks

An independent Git tree selection and batch blob comparison authenticate all **206 distinct physical rows**: path, mode, OID, bytes, SHA-256, and row ID. Every extracted file equals its pinned Git blob. The selection contains **122 implementations and 36 interfaces**. The sorted path-array digest remains `e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`.

All **38,208 complete physical application records**, including callee spans and ordered argument labels/spans, equal the retained independent R9 walker's records. That walker's source and result hashes were authenticated against the prior review evidence. Its output SHA-256 is `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`; the physical span-array digest remains `d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`. This is a fresh exact comparison against authenticated retained parser output, not a fresh full parser run.

The graph contains **158 hosts, 38,208 unique application IDs, and three Dune files**. Its full physical projection equals that inventory. Its reported classifications are:

| Resolution kind | Count |
| --- | ---: |
| lexical-declaration | 11,692 |
| prelude | 485 |
| missing-module | 12,056 |
| missing-name | 6,215 |
| non-identifier | 7,748 |
| dynamic-callee | 12 |

The split is exactly **12,177 bound / 26,031 unresolved or dynamic**. Every nonbound application has an obligation string; no bound application retains one. There are no production `module-member` resolutions. These facts authenticate coverage and arithmetic, not the resolution semantics.

All **26,052 declaration IDs** independently recompute from the implemented domain-separated identity strings as full SHA-256 values, and all are unique. All **19 entries** in `out/hashes.json` match their current bytes. Unlike R11, this manifest includes `semantic.ml`, `independent.ml`, `validate.py`, and both characterization input manifests. The observed OCaml version is **5.3.0**.

The copied tiny checker rejects each of the following with exit 1:

| Mutation | Diagnostic |
| --- | --- |
| Delete every application and reset totals | `application count` |
| Duplicate a host | `duplicate hosts` |
| Remove an unresolved application's obligation | `obligation ...` |
| Forge each module declaration/member/module ID or export-proof field | The corresponding field name |
| Delete a declaration | `declaration identity ...` |
| Forge Dune stanza contents | `Dune stanza contents` |
| Change Dune source and regenerate its graph while retaining the original physical row | `Dune source authentication src/karda/dune` |

The last case confirms that R11's coherent Dune source-drift hole is closed. It does not establish independent Dune semantics.

## Blocker 1 — AST-backed bindings remain wrong

The AST parser fixes raw strings, quoted characters, UTF-8 byte positions, ordinary comment exclusion, local scope restoration, nonrecursive RHS lookup, and unqualified module-member leakage. Tiny controls confirm each repair. A simple explicit `M.f` binds to the real member; `M.missing` stays unresolved. An inline signature hides its excluded member.

The following distinct failures remain in the **accepted 21-host tiny certificate**:

| Source case | R12 result | Required result |
| --- | --- | --- |
| `let apply f = f 1` | Body call unresolved | Bind to parameter `f` |
| Outer `f`, then `let apply f = f 1` | Body call binds to outer `f` | Bind to parameter; restore outer `f` afterward |
| `let* f = ... in f 1` with an outer `f` | Body call binds to outer `f` | Bind to the let-operator pattern |
| `A.B.f`, with `f` declared directly in nested module `B` | Unresolved | Bind to `B.f` |
| `A.B.f`, with `f` declared only in `A.B.C` | **Bound to `C.f`** | Missing member |
| Module `M` defines `f` twice, then `M.f 1` | Selects the first declaration | Select the final exported declaration |
| Outer `f`, then `open M` where `M` exports another `f` | Selects outer `f` | Select `M.f` |
| `module N = struct open M end`, then `N.f 1` | **Exports and binds `N.f`** | `open` does not reexport `f` |

Independent `ocamlc -dtypedtree -i` controls confirm the parameter, let-operator, open, and export rules. For example, the parameter control's Typedtree selects `f/275` inside `apply` and `f/270` afterward; the R12 certificate selects the outer declaration for both. The compiler rejects the fabricated nested/open-only references with `Unbound value "A.B.f"` and `Unbound value "N.f"`.

The causes are direct in the reviewed sources:

- `semantic.ml:307` walks a normal function body with the outer `env`, ignoring the computed parameter environment `current`.
- `semantic.ml:357–359` walks a let-operator body without introducing its patterns.
- `scope_graph.py:189–190` and `check_scope.py:65–66` descend through an export's **children**, skipping the exported module's own ID. Both implementations repeat this mistake.
- `semantic.ml:430` appends exports in source order, while both resolvers select the first matching name. Earlier shadowed members remain selected.
- `visible_exports` searches the outer environment for declarations defined inside a module. `Pstr_open` also returns the opened members as newly exported members (`semantic.ml:404–410`).

Exhaustiveness is also incomplete. A valid object method containing `f 1`, and a valid first-class module unpack containing `f 1`, each generate a one-application graph but fail the checker with `semantic application probe.ml:40` and `semantic application probe.ml:74`, respectively. `Pexp_object` and `Pmod_unpack` are ignored by the semantic traversal. These are genuine source constructs, not malformed-certificate attacks. An initial invalid inline package-type trial was replaced by the compiler-accepted named-module-type case; it is not evidence for this finding.

The new permanent parameter test checks only that the parameter does not escape. It omits the positive assertion that the parameter is visible in its own body. Paired tests must name the exact selected declaration, not merely require an unresolved state outside a scope.

## Blocker 2 — checking shares faulty semantics and trusts mutable executable output

`check_scope.py:9–16` imports `semantic_records`, `parse_dune`, and `dune_owner` from the producer. It reconstructs declarations, environments, and exports with the same `semantic.ml` traversal before comparing them to the report. Duplicating the short Python resolution function does not provide an independent source/binder/export check. The false bindings above pass both sides. This violates the R9 and shared-foundation rules that allow shared parsing/serialization but prohibit shared environment, binder, ownership, and export implementations.

There is also a separate trust failure. `_semantic_binary` (`scope_graph.py:94–107`) accepts `build/semantic` solely because `build/semantic.stamp` matches the source file's mtime. It authenticates neither executable bytes nor their derivation from tool source.

In the review copy, a tiny replacement executable returned otherwise authentic AST records plus one invented `ghost` declaration and its matching SHA-256 ID. The trusted physical sources, physical-file pins, parser application records, and semantic tool source remained unchanged. Its stamp remained valid. Both generation and checking then returned exit 0:

```text
scope graph hosts=21 applications=31 unresolved=14 dune=1
PASS scope evidence hosts=21 applications=31 unresolved=14 dune=1
```

The original graph had 15 unresolved applications. The forged declaration is accepted because the checker treats that executable's output as independently parsed truth. Hashing `semantic.ml` in the passive manifest does not authenticate the cached executable used at runtime. The original copied executable was restored after the probe; the real candidate was never modified.

Use independent source reconstruction and fresh isolated compilation from authenticated checker source, as the physical walker already does. A user-controlled cached executable or mtime-only cache cannot be the proof oracle. The verifier must also enforce its schema: adding `complete: true` and `blocking_obligations: []` to the tiny graph is currently accepted unchanged.

## Blocker 3 — Dune/context and non-application obligations are still incomplete

The Dune parser now preserves more raw fields and hashes its physical inputs, but `dune_owner` still treats flattened module atoms as membership before applying exclusions. `(library (name actual) (modules :standard \ probe))` incorrectly assigns `probe.ml` to `library:actual`; the exclusion branch is unreachable for that member.

Default modules still yield only `dune-context:...`, without independently reconstructed unit ownership. Plural tests now retain all names rather than falsely selecting the first name, but the resulting `tests:first,second` string is still a stanza label, not the required unit/entry-point context proof. No Dune build was needed or run to establish these source-level deficiencies.

Both actual `copy_files#` records still have **empty dependencies and fields**. Generated rules omit the singular `target` field and the source-to-output connection. Authentication of the whole S-expression does not recover these missing edges. The graph contains no authenticated support closure, interface/implementation pairing, wrapper/private export views, compiler flags, or installed-client command contexts. Imported module aliases commonly have empty export lists rather than proved source/interface chains.

Obligations remain attached only to applications. The tiny host containing `module Alias = Missing`, `open Unavailable`, and `let value = External.thing` passes as part of the certificate with **no application and no recorded obligation**. The checker therefore has no exact obligation set for these module/open/non-application references or the omitted Dune dependencies. Exact physical application coverage does not prove this closure.

The existing work order requires the accepted shared host-evidence foundation and a separate Karda adapter. That prerequisite remains unmet. Unsupported contexts must become precise blocking obligations; they cannot silently become labels or empty exports.

## Blocker 4 — the nine R8 controls remain snapshot checks

The authentic copy returns `PASS source-bound R8 controls=9`. R12 correctly rejects missing R8/review inputs, coherent deletion of eight control IDs, omitted refund assertions, blanket `nonempty` kinds, and a comment-only claim source with its supplied hash updated. These are real improvements.

However, `characterize_r8.py:86–126` now hashes declarations/application spans/environments and compares hardcoded source hashes. It does not run the named semantic assertions or read the preserved R8 census. The exact gaps are:

| Control | Actual check | Required evidence absent |
| --- | --- | --- |
| Locked FC01 purpose and claim | Claim/refund hashes and one line-start `require[` | Locked fixture/port coverage and derived purpose/ABI |
| Preceding-comment boundary | The same claim file check | Paired OCaml hosts and unchanged bytes/purpose/outcome |
| MODE and local calls | Located-client AST fingerprint | The actual `test_karda.ml` MODE/local-call occurrences |
| GEN3/5/7/10/11 flows | Five AST fingerprints | Exact builders, callers, products, purpose, and assertions |
| Located-client exact bytes | AST fingerprint and declaration names | Exact empty/TABLE/split/assembled source arguments |
| Installed client versus documentation | Host AST fingerprint; nonempty HTML | 7,085 payload bytes, 93 applications, nine relevant calls, 103/99-byte inputs, split/compile outcomes |
| Dune alias/copy/generated ownership | Existence of a matching stanza | Exact ownership, copied sources, generated targets, contexts |
| File and argv edges | Two host AST fingerprints | Actual payload/write/read/compiler argv edges |
| Coherent deletion/source binding | Pinned physical JSON and counts | Deletion of semantic definitions/consumers/assertions/dependencies |

Deleting every supplied `forms` and `declarations` expectation, removing the Dune module requirement, and setting every supplied assertion SHA-256 to zero still returns **exit 0, controls=9**. The frozen source hashes independently preserve source integrity, so this is not a source-hash bypass. It demonstrates that these claimed assertion fields are not enforced and their semantic strength is not frozen.

Passing the actual preserved `/tmp/cabol-karda-stage0-r8.YO3Jzf` and `/tmp/karda-r8-astra-review.evDf6S` inputs returns only `FAIL: missing R8 input`. No historical defect is characterized. Milestone 1 still requires real adapters and retained red diagnostics against that specimen, with positive and negative semantic controls. A fingerprint of the producer's faulty AST view cannot replace them.

## Reproduction, commands, and preservation

`out/reproducibility.json` still honestly says **`complete: false`** and records that the fresh-source R11 implementation was not rerun. No R12 clean reproduction is proved. The old two-run receipts remain historical. Final sealed reproduction and semantic census completion remain later work.

Executed audit drivers:

```sh
timeout 30 python3 /tmp/karda-r12-astra-review-20260917/passive_audit.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r12-astra-review-20260917/probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r12-astra-review-20260917/characterize_probes.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r12-astra-review-20260917/supplement.py
timeout 30 python3 /tmp/karda-r12-astra-review-20260917/final_audit.py
```

All drivers exited 0; collector success means findings were retained, not candidate acceptance. Each tiny generator/characterization call was capped at 15 seconds; checker/compiler-oracle calls at 10 seconds. Exact argv, exits, stdout, stderr, and elapsed times are retained in the result JSON files. No command timed out. An incidental duplicate top-level-module compiler trial was invalid and is not used to establish alias correctness.

Full `make check`, `test-r12`, physical reparse, shared compatibility, reproduction, and corpus/integration checks were skipped because the lease allows only small/read-only controls and these independent failures decide this checkpoint. The next useful check is a bounded paired parameter/body and nested-module red suite against separate producer/checker implementations, followed by the accepted shared-foundation dependency and actual historical R8 adapters.

| Reviewed artifact | SHA-256 |
| --- | --- |
| `physical-scope.json` | `1182cd27113f22a88b0f1e9f27646fbb357dbc3ee15bf8bf87df30c6dc56ad8d` |
| `physical-applications.json` | `94a9016a0a0568f39b7213fefbfb0999a2332f4b91ef13852754e191719aab37` |
| `out/scope-graph.json` | `6e79efa54a655b37432df7c1dd0d6343e175cf805e4f3a7240ff1df7510990f0` |
| `semantic.ml` | `63d85f55558229b2ecdd09a47c0273d229904eb1e362295168e526fbb22beb29` |
| `scope_graph.py` | `3969c4a7482a1e0b8d00929219386c12e71ae1e35d88dcc200df0bf0858bdf2e` |
| `check_scope.py` | `b48fd4522a3f1500aaf330b8a20ab50171ea8954fae9933b57a40e1ff6778d40` |
| `characterize_r8.py` | `c5c1b35621940ed338041c0b09c611ad49ecf5739b0a774cc722623f064c73bb` |
| `out/hashes.json` | `b2229894fd1605c156d0cb5215076384dad4da8c489267209ad6cef076a2e164` |
| `out/reproducibility.json` | `b6dbea395f9aa741f754db62bb88955d4e4578450b80439adae7c2a034643639` |

Evidence hashes:

- `passive_audit.py`: `275304e37cb5e8c186b1b91240b26ebe6241e1b2a39fd8cf4e8d4102e8254b08`
- `passive-results.json`: `4c4c887207e2b9e506b964d28c9cd19d209a0e3bdefc27e41c219fbd5c87bcd0`
- `probes.py`: `d41e07264343d79f697f46c6e7a622c7ced3775326c24a53c4a526de27f87328`
- `probe-results.json`: `f556ffb1d04f321a7be9d6627f63b64c6235e3c437428bd386dd6a43045b759e`
- `characterize_probes.py`: `adf3bed224f8360d6ba9d97d349e9b9313ecf816c7518f2041f1afa9fa0e3616`
- `characterize-results.json`: `34927e19abfaa00cec6a6feb309214fc9ee13180e6ac9b02897e96da7b842513`
- `supplement.py`: `13b392eb42291799c7f241292a3c6d44827b98f3d99c345d5ec2a1322428524b`
- `supplement-results.json`: `d741b22d1d2204633a174549c0b2b77bf43ac4054c86af420801d30d2e7f0c4a`
- `before.json`: `aced0f5ba084f1ac960e75d2cd48111996ef16f576d2b36da211eef96c86217e`
- `final_audit.py`: `2776ec89097dc57eb39cfd1d9f504004e01f9233e17d640a09bc0fb5abc441c4`

All **258 candidate files** retain their bytes, inode, size, and mtime; none was added. Candidate Git status remains clean at the reviewed commit. The protected dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11,628,007, inode `233350408`, and mtime_ns `1789392383807807861`. It was neither modified nor staged.

Only this report is committed. No push or integration occurred. Milestones 3–6 still require finite value/call flow, products/assertions, virtual installed hosts, dependency closure, coherent mutation resistance, shared projection, and sealed reproduction; this rejection removes none of those obligations.

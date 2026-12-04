# Karda Stage 0 R15 — independent Milestones 1–2 review

**REJECT.** The physical census and all 22 seal entries authenticate. Temporary checker compilation and most strict-schema controls improve. However, production and verification now share `independent_scope.ml`, the same hidden-member defect still passes, valid certificates still fail, and object-field resolution regresses. Dune context evidence and the nine actual R8 semantics remain incomplete. Reproduction explicitly remains incomplete. Milestones 1–2 are not accepted.

Reviewed immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB`, **`6b90262e560b9c06687e8e55ac2f4c681b665010`**, R14 base `13e36dc0b7802ba178c6eb5712896ee5f1cb71bc`. Reviewed range: red contract `83bb6cd`, implementation `604c9b1`, seals/schema/R8/Dune follow-ups `cb5d71e`, `0c6e1f3`, `a0526df`, `6b90262`. Source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

The review follows applicable agent instructions, the locked migration goal and Stage 0 work orders, the shared host-evidence design, and the preserved [R14 review](../karda-stage0-census-r14-astra-2026-09-17/REVIEW.md). All executable generation, checker and semantic-adapter probes ran in reviewer-owned copies under `/tmp/karda-r15-astra-review-20260917`. Only passive reads and Make dry runs touched the candidate. No full production reparse, reproduction, full mutation suite, Dune build, corpus gate or integration ran. No heavyweight build lease was used.

## Authenticated evidence and repairs

Independent selection from the pinned Git tree and batch blob comparison authenticate all **206 physical rows**: path, mode, OID, byte count, SHA-256 and row ID. All extracted bytes equal their pinned blobs. The selection contains **122 implementations and 36 interfaces**. The path digest is `e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`.

All **38,208 full physical application records**, including ordered argument labels/spans and callee spans, equal the authenticated retained independent R9 parser output. Its source and execution receipt hashes were checked. Its output SHA-256 remains `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`; the physical span digest remains `d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`. This is a fresh complete comparison against retained independent output, not a new production parse.

| Production graph fact | Authenticated count |
| --- | ---: |
| Hosts | 158 |
| Unique applications | 38,208 |
| Bound applications | 12,388 |
| Unresolved/dynamic applications | 25,820 |
| Non-application obligations | 1,417 |
| Total blocking-obligation count | 27,237 |
| Distinct declaration IDs | 26,096 |
| Module records | 400 |
| Dune files | 3 |

The application's physical projection equals the inventory. Resolution kinds remain 11,905 lexical, 483 prelude, 12,056 missing-module, 6,004 missing-name, 7,748 non-identifier and 12 dynamic-callee; there are no production module-member resolutions. Every nonbound application has an obligation and no bound application retains one. Non-application rows comprise 177 opens, 1,160 references, 14 aliases, six includes, 55 Dune support inputs and five generated targets. Three excess duplicate rows repeat the same rule dependency with no distinct stanza identity; 1,417 is a row count, not a count of unique obligations.

| Authenticated Dune file | SHA-256 |
| --- | --- |
| `src/karda/dune` | `ad0437b62f640d1254008cda2f3931bb28d7febf06e694737f8efd6f9baaa1eb` |
| `src/karda/public_publish/dune` | `3a0ab9fb5c82a0d015125086fb5e20c87af971e1a1fb181fd3c2533e199d24ab` |
| `test/karda/dune` | `a7391272d02a8b8d74183c61b858ec9791be21204d5f08774356c34f3e46e3fe` |

All 22 `out/hashes.json` entries match. Independent Python reconstruction of the three Dune records equals the graph, and all supplied production owner labels agree with the checker. This establishes consistency, not correct compilation contexts.

The copied checker accepts the simple lexical, module-member, missing-member and parameter-shadow controls. It rejects duplicate JSON keys, missing/wrong resolver, float/bool count fields, wrong declaration/application types, invalid resolution enums and added completion fields. It rejects deletion of a declaration or module exports, a coherently redirected parameter binding, an invented module member with matching IDs/proofs, and deletion of all matching host/global obligations with adjusted counts.

The checker succeeds with a poisoned producer binary/stamp and leaves every copied tool/input file unchanged, including bytes, inode and mtime. R14's producer-cache rewrite is repaired. The missing `and*` now produces an exact operator obligation; its declared positive counterpart has none. Ordinary methods no longer shadow outer values. Preserve these repairs.

## Blocker 1 — generation and verification share semantics; wrong bindings still pass

[scope_graph.py:538](/tmp/cabol-karda-stage0-r9.L9dwJB/scope_graph.py:538) now generates the production graph by calling `independent_scope_records`. [check_scope.py:445](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:445) calls that exact function again. Declarations, environments, module views and obligations therefore come from the same traversal. The checker also imports the producer's `dune_support_obligations`. Moving the oracle from `semantic.ml` to a file named `independent_scope.ml` does not meet the authority's independent reconstruction requirement.

The exact R14 hidden-member control still receives a passing certificate with **zero obligations**:

```ocaml
module type S = sig val f : int -> int end
module A = struct module type S = sig val hidden : int -> int end end
module M : S = struct let f x = x let hidden x = x end
let v = M.hidden 1
```

OCaml 5.3.0 rejects `M.hidden`. Replacing the last line with `M.f 1` compiles, but the checker accepts its false missing-module classification. At [independent_scope.ml:307](/tmp/cabol-karda-stage0-r9.L9dwJB/independent_scope.ml:307), module bodies run through both `module_expr_info` and `walk_module_expr`; the second walk registers nested module types in the outer environment. The new path filter therefore does not repair the leak. Sibling-module controls also accept a module type that OCaml rejects as unbound. Qualified `A.S` fails to expose its valid `f` member.

The object repair removes instance variables from the environment along with methods:

```ocaml
let f x = x
let obj = object val f = (fun x -> x + 1) method run = f 1 end
```

The certificate binds `run`'s call to the outer value and passes. The independent Typedtree shows `Texp_instvar "f/280"`, not outer `f/270`. Its method-only counterpart correctly selects outer `f/270`, so the paired controls distinguish the namespaces. This regresses R14's working instance-variable control.

Another accepted wrong binding is:

```ocaml
let f x = x
let apply (type f) x = f x
```

The certificate binds the call to the **type parameter**. Typedtree selects outer value `f/270`. [independent_scope.ml:193](/tmp/cabol-karda-stage0-r9.L9dwJB/independent_scope.ml:193) explicitly inserts new type parameters into the value environment.

Other compiler-valid controls still expose missing evidence: object `self` has no binder; top-level class bodies lose their lexical environment; unpack patterns lose their module binder; an or-pattern emits two logical declarations although Typedtree gives both occurrences the same `f/272`; `let v = M.f` gets a false missing-export obligation; and `let open struct end in 1` gets a false missing-open obligation. A passing certificate must not turn these reconstruction errors into trusted facts or generic obligations.

## Blocker 2 — valid certificates fail; global obligation types remain unchecked

All following positive sources compile under OCaml 5.3.0:

| Control | R15 checker result |
| --- | --- |
| Functor parameter `X` shadows outer `X` | `FAIL: declaration identity probe.ml` |
| Outer/local/outer `let module M` calls | `FAIL: module identity probe.ml` |
| Alias `N = M` captured before local rebinding | `FAIL: module identity probe.ml` |
| Constrained nested signature exposing `M.N.f` | `FAIL: module identity probe.ml`; generation also wrongly marks the call missing |
| Two exported `f` definitions followed by `M.f 1` | `FAIL: binding_evidence probe.ml:58` |

The functor declaration still uses a module-domain ID with kind `module-parameter`, while the checker recomputes a declaration-domain ID. The local/nested checks still use the same-name fallback at [check_scope.py:498](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:498). The Python checker still selects the first export while the producer selects the last.

Strict decoding remains incomplete. Against accepted tiny baselines, both these mutations return exit 0:

- Change only global `and*` obligation offsets from integers to equal floats.
- Change only global Dune obligation `start`/`end` from `0` to `false`.

[check_scope.py:530](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:530) checks global obligation keys, but not field types. Python equality then treats the altered values as equal. Host-local obligation type checks do not protect the global table.

The R15 source tests call `inspect_source`, which still uses `semantic.ml`; production now uses `independent_scope.ml`. They do not run the checker on their positive scope certificates. `make -n check` includes `test-r15-red` but omits `test-r14-red`; `make -n test-r14` still reports “Nothing to be done”. The advertised source gate therefore exercises a different semantic path and misses the five failures above.

## Blocker 3 — Dune support rows do not establish compilation contexts

R15 retains 55 dependency and five generated-target obligations, and the three production `clients/*.ml` files now have `dune-context:...` labels instead of incorrect test ownership. These are improvements. The required installed-client command contexts, support closure, interface/wrapper/private views, flags, and authenticated copy/generated input-output edges are still absent.

Bounded source controls establish these remaining defects:

- `(test (name driver) (modules driver) (deps probe.ml))` gives `probe.ml` a context-only label in production, but the checker still assigns `test:driver` through dependency membership and rejects the certificate. The producer-only repair at [scope_graph.py:481](/tmp/cabol-karda-stage0-r9.L9dwJB/scope_graph.py:481) was not applied to [check_scope.py:232](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:232).
- `(copy_files ../missing.ml)` disappears from support evidence; the certificate passes with zero obligations. `copy_files#` now creates one support obligation, but still has no authenticated input/output edge.
- A generator before the library compiling its target assigns the source to `rule:src/dune`, not a separate compilation unit. A generated rule without a recipe merely creates target rows. All these rows have zero spans and no rule identity.
- `(include missing.inc)` passes with no support obligation. A library with `(flags -nopervasives)` still binds `ignore` through the hard-coded prelude with zero blockers. A disabled library is still assigned as owner with zero blockers.

The shared design explicitly forbids passing Karda M2 while required generated/installed contexts remain unproved. An accepted versioned shared host-evidence certificate and separate Karda consumer adapter remain absent.

## Blocker 4 — R8 adapters require an application, not the nine required semantics

The authentic copied runner reports `PASS source-bound R8 controls=9`. Deleting all forms/stanza expectations, inventing declaration expectations, deleting a control, and changing assertion hashes now fail. An empty OCaml AST with the required words in comments also fails when passed its real `Pexp_apply` expectation. Preserve these improvements.

However, deleting all supplied declaration expectations and replacing both Dune stanza expectations with `{}` still returns exit 0. More importantly, direct adapter controls using the **actual assertion objects** accept all of these semantically empty substitutes:

- MODE/local-call and located-client: required terms inside comments, unit-valued declarations with the expected names, and one unrelated `ignore ()` call.
- All five GEN adapters, installed-client, and both file/argv inputs: required terms inside comments and only `let v = ignore ()`.
- Dune: `(tests (names fake))`, a nonexistent copy input, and a generated target without an action.

All ten OCaml controls compile; the compiler confirms exactly one application, `ignore ()`, in each. These direct tests isolate adapter semantics from the outer frozen-byte gate. The full runner is **not** claimed to accept changed source bytes. At [characterize_r8.py:112](/tmp/cabol-karda-stage0-r9.L9dwJB/characterize_r8.py:112), one arbitrary application satisfies `Pexp_apply`; remaining forms still search original text, including comments.

| Required R8 control | Evidence still absent |
| --- | --- |
| Locked FC01 purpose/claim | Locked-source coverage, purpose, ABI, source-derived claim/refund outcomes |
| Preceding-comment boundary | Paired OCaml hosts with preserved extracted bytes and outcomes |
| MODE/local calls | Actual `test_karda.ml` sites, assembled source and finite local calls; adapter still selects the located client |
| GEN3/5/7/10/11 | Exact builders, caller contexts, purposes, products and assertions |
| Located client | Exact empty/TABLE/split/assembled input bytes and outcomes |
| Installed client/documentation | Virtual executable host, its calls and exact source inputs/results |
| Dune/COPY/generated | Authenticated contexts and dependency edges |
| File/argv | Payload-to-write/read/compiler-argument relationships |
| Coherent deletion | Complete definitions, consumers, assertions and dependency coverage |

The actual preserved R8/review directories still fail with `missing R8 input`. No historical R8 semantic failure is reproduced.

## Reproduction, retained evidence and next correction

`out/reproducibility.json` explicitly has **`complete: false`** and says the bounded R15 lease did not rerun reproduction. Its current checker-source hash is correct, but its `scope_graph_sha256` still describes an earlier tool revision. The refreshed outer seal authenticates this incomplete receipt; it does not establish R15 reproducibility.

Executed commands, all exit 0 as audit collectors:

```sh
timeout 30 python3 /tmp/karda-r15-astra-review-20260917/passive_audit.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r15-astra-review-20260917/source_controls.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r15-astra-review-20260917/dune_controls.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r15-astra-review-20260917/schema_controls.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r15-astra-review-20260917/r8_controls.py
timeout 15 env PYTHONDONTWRITEBYTECODE=1 python3 /tmp/karda-r15-astra-review-20260917/final_controls.py
timeout 30 python3 /tmp/karda-r15-astra-review-20260917/final_audit.py
```

The collectors preserve each individual argv, exit code, stdout, stderr and timing. There were 25 tiny source/compiler/checker controls and ten tiny Dune controls. Generation and R8 subprocesses were bounded at 15 seconds; checker/compiler controls at ten seconds. None timed out. Only the two trusted physical-file hashes were supplied by the tiny fixture wrappers; tool logic and semantic expectations were not patched. Full `make check`, full revision suites, shared compatibility, production reparse/regeneration, reproduction, full mutations, corpus and integration were skipped under the bounded review scope. The small controls already reject the checkpoint.

The smallest next useful gate is a compiler-controlled **production-generator-to-checker** suite covering the failing cases above, backed by genuinely separate reconstruction. Use the required shared foundation and accepted lane adapter rather than moving the same traversal between filenames. Then prove actual Dune contexts and all nine source-semantic adapters, finish strict decoding, regenerate the artifacts, and run sealed reproduction under controller scheduling. Milestones 3–6 remain outstanding; this review grants no closure or integration approval.

| Retained evidence in `/tmp/karda-r15-astra-review-20260917` | SHA-256 |
| --- | --- |
| `passive-results.json` | `3c3db0c2f16cd377855319289ceb322eb7c4d91686ec555ab24d21403f720abf` |
| `source-results.json` | `22f9bccabb4e4e1618929ed670f649c2be4b5c515e09b4d198c347efcf6897b9` |
| `dune-results.json` | `10df0aad211738bbfd419ad52fd304cb2d19d16b851c8b67debe3801b1975657` |
| `schema-results.json` | `54be24643381eb854ff4851bf36c38e53215c5e568249ba9a62290c7302ba3d4` |
| `r8-results.json` | `074d90c01caf6dac8527c9584af1823e3215e0687c464df295fb8538d758a36a` |
| `final-controls-results.json` | `ed4dc0d84b330943a3a59db59cbaec99e13f444e4c1ea12255b9b5542812fcc7` |
| Candidate `out/scope-graph.json` | `32256a71828a3a70f436b5acd4a09d474645e5672dc556f4655c7a2ceec04df1` |
| Candidate `independent_scope.ml` | `c6de09028d4cff33154d96b8f596167d2243edd17d0017916dc7377ed75ecdf0` |
| Candidate `check_scope.py` | `326cf608c6c451d17a358807d774d038852398ce8a8ffed841145f6a83640c6b` |
| Candidate `out/hashes.json` | `0903d27c80de77ba1ebe142698a7cf1295a41b160ad7c6524853e81a7e75b7a8` |

`final-results.json` contains the complete evidence manifest. All **262 candidate files** retain their bytes, size, inode and mtime; none was added. Candidate Git status remains clean at the reviewed commit. The dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11,628,007, inode `233350408` and mtime_ns `1789392383807807861`. It was neither changed nor staged. Only this report is committed. No push or integration occurred.

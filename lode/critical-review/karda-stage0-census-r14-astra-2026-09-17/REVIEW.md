# Karda Stage 0 R14 — independent Milestones 1–2 review

**REJECT.** R14 closes the tested R13 certificate-forgery paths, but it does so by calling the producer's semantic engine from the checker. Shared source errors still receive a passing certificate. Valid functor, local-module, alias and nested-signature controls still fail verification. The nine R8 adapters remain text checks, and Dune context evidence remains incomplete. The retained production graph is unchanged from R13; five seal entries are stale. Reproduction remains explicitly incomplete.

Reviewed immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB`, commit **`13e36dc0b7802ba178c6eb5712896ee5f1cb71bc`**, R13 base `401702d04e44558c43f068326f1b0c25f477e590`, red contract `00d499c`, fixes `b1a09d6`, `a6fc237`, `13e36dc`. Source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

The review follows the locked migration goal, Stage 0 work orders, shared host-evidence design, applicable agent instructions, and the preserved R13 review. All generation, checker execution and source mutations ran in reviewer-owned copies under `/tmp/karda-r14-astra-review-20260917`. The candidate was read only. No full production reparse, reproduction, full mutation suite, Dune build, corpus gate or integration ran. No heavyweight build lease was taken.

## Authenticated inventory and confirmed repairs

Independent Git selection and batch blob comparison authenticate **206 physical rows**, including path, mode, OID, byte count, SHA-256 and row ID. Every extracted source equals its pinned Git blob. There are **122 implementations and 36 interfaces**. The path digest remains `e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`.

All **38,208 complete physical application records**, including callee spans and ordered argument labels/spans, equal the authenticated retained independent R9 parser output. Its source, result receipt and output hashes were checked. The output SHA-256 remains `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`; the physical span digest remains `d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`. This is a fresh complete comparison with preserved independent output, not a new production parser run.

The production graph has **158 hosts, 38,208 unique applications, 25,820 unresolved/dynamic applications and three Dune files**. Its physical projection exactly matches the inventory. It contains 26,096 distinct declarations, 400 module records and 1,655 non-application obligations, of which 1,654 are distinct. Declaration IDs recompute under the implemented full-SHA-256 scheme. These facts establish physical coverage and arithmetic, not semantic correctness.

| Resolution kind | Count |
| --- | ---: |
| lexical-declaration | 11,905 |
| prelude | 483 |
| missing-module | 12,056 |
| missing-name | 6,004 |
| non-identifier | 7,748 |
| dynamic-callee | 12 |

Every nonbound application has an obligation; no bound application retains one. The non-application rows are 177 open, 1,105 non-application reference and 373 module-alias obligations. There are still no production `module-member` resolutions or Dune/copy/generated context obligations.

A **26-host/30-application** tiny certificate passes the new checker. Against this accepted baseline, each following coherent mutation now fails: wrong same-named parameter binding; invented declaration inside a comment; invented module member with matching proof strings; deletion of all exports; deletion of all host/global obligations with adjusted counts; false declaration environment; deletion of a declaration; blanket prelude resolution; forged declaration/module/member IDs and export proof; missing applications; empty unresolved obligation; and added completion fields. Unknown application resolution and resolution-kind enums also fail. These are real repairs to R13.

The new producer correctly handles the tested ordinary instance-variable shadow, named signature, `open struct`, functor parameter selection and nested hidden-member filtering. The first three also pass the checker. Missing include, local alias, primary `let*` and unqualified value references now get obligations. Basic Dune exclusion reaches a later executable owner; default library ownership, directory boundaries and plural generated targets are repaired in the tested cases.

## Blocker 1 — verification shares producer semantics and mutates its working tree

[check_scope.py:332](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:332) dynamically imports `scope_graph.semantic_records`. Thus declarations, environments, exports and obligations used as the checker oracle come from the **same `semantic.ml` traversal as the producer**. Separate Python resolution code does not make these facts independent. The shared-foundation authority expressly forbids sharing producer traversal, binder collection, environments or export construction.

The following unchanged-source certificates pass the checker and prove a shared semantic defect:

```ocaml
module type S = sig val f : int -> int end
module A = struct module type S = sig val hidden : int -> int end end
module M : S = struct let f x = x let hidden x = x end
let bad = M.hidden 1
```

The graph binds `M.hidden`, reports zero unresolved applications and passes. OCaml 5.3.0 rejects it with `Unbound value "M.hidden"`. Replacing the final line with valid `let good = M.f 1` compiles, but the checker accepts a missing-module result. [semantic.ml:67](/tmp/cabol-karda-stage0-r9.L9dwJB/semantic.ml:67) stores module types in a global spelling table; registration inside `A` replaces the outer `S`, and lookup at line 256 uses that leaked entry.

For another compiler-valid example:

```ocaml
let f x = x
let obj = object method f x = x + 1 method run = f 1 end
```

The graph resolves the last call to the **method** declaration, and verification passes. `ocamlc -dtypedtree -i` resolves it to outer value `f/270`. The object walker inserts method declarations into the value environment. This requires separate namespaces, not another name filter. A separate forward-field control was checked against the typed tree and agreed with the compiler; it is not counted as a defect.

The checker also accepts this source with **zero obligations**, although OCaml rejects the missing `and*`:

```ocaml
let ( let* ) x f = f x
let v = let* x = 1 and* y = 2 in x
```

The new let-operator logic checks only the primary operator. Conversely, valid `let good = M.f` still gets a missing-export obligation because value paths are sent to module-only lookup. `let v = let open struct end in 1` gets a false missing-open obligation.

Verification is no longer read only within its tool tree. Running the copied checker rewrites `build/semantic` and `build/semantic.stamp`, changing both hashes and mtimes and replacing the executable inode. [scope_graph.py:113](/tmp/cabol-karda-stage0-r9.L9dwJB/scope_graph.py:113) rebuilds into temporary space but then replaces the candidate cache. This is why the review executed it only in copies. The poison-cache control still confirms that a supplied executable is replaced rather than trusted; however, immutable verification must reconstruct entirely outside its input/tool tree.

## Blocker 2 — valid certificates still fail, and schema checks are partial

Independent compiler controls establish these remaining checker failures:

| Source control | R14 result |
| --- | --- |
| Functor parameter `X` shadows outer `X` | Producer chooses the parameter member; checker fails `declaration identity` |
| Outer/local/outer `let module M` calls | Producer preserves the intended bindings; checker fails `module identity` |
| Alias `N = M` captured before local rebinding of `M` | Producer preserves the captured member; checker fails `module identity` |
| Nested constrained signature exposing `M.N.f` | Producer binds it; checker fails `module identity` |
| Two exported `f` definitions, then `M.f 1` | Producer selects the last definition; checker selects the first and fails `binding_evidence` |

All five positive sources compile. The nested hidden-member negative is now unresolved in producer output and rejected by OCaml, but its certificate still encounters the separate module-identity failure.

The functor declaration has kind `module-parameter` but a module-domain ID. The checker recomputes every non-`module` declaration in the declaration domain. The local/signature checks retain R13's same-name fallback problem at [check_scope.py:386](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:386). Export lookup at line 222 takes the first member, whereas the producer deliberately searches in reverse.

`strict_record` rejects extra fields but does not define a complete typed schema. Against the passing tiny baseline, each of these still returns exit 0:

- `resolver: "fabricated"` or deletion of `resolver`;
- floating-point count fields;
- `dune_file_count: true` when the actual count is one;
- duplicate JSON `application_count` keys, first `999`, then the authentic count.

The JSON loader silently keeps the last duplicate. Keep the new unknown-field/application-enum checks, but validate required fields, exact types, all enums and duplicate keys before constructing records.

The permanent R14 source tests mostly inspect producer output; they do not run the checker on these valid certificates. `make -n test-r14` reports **“Nothing to be done”**, and `make -n check` omits `test-r14-red`. This allows the advertised revision gate to miss the failures above.

## Blocker 3 — Dune ownership is still a label, not a compilation context

The repaired later-owner/exclusion control passes. It does not close generated/COPY or installed-client contexts. A two-host fixture containing:

```lisp
(test (name driver) (modules driver) (deps probe.ml))
(copy_files ../missing.ml)
(copy_files# ../missing2.ml)
(rule (targets generated.ml generated.mli) (action (echo x)))
```

assigns `probe.ml` to `test:driver`, and the checker passes with **zero blocking obligations**. A file dependency does not put `probe` in the explicit compiled module set. Plain `copy_files` drops its source dependency entirely; `copy_files#` retains text but creates no authenticated input/output edge or missing-input obligation. The generated action similarly creates no source/output context proof.

With a generated rule before a library that compiles its target, both owner functions stop at `rule:src/dune`; they do not represent the separate generator and compilation unit. Plural tests still get a combined stanza label. No authenticated support closure, source/interface pairing, wrapper/private export view, imported signature evidence, compiler flags or installed-client command context is supplied.

The retained production graph still assigns all three `test/karda/clients/*.ml` files to `test:test_fl_w2_installed_client` through dependency membership. The directory-boundary repair has not regenerated this evidence. The required accepted shared host-evidence certificate and separate Karda consumer adapter remain absent. `test_shared.py` invokes the existing ledger test; it is not a consumer of the required certificate. Milestone 2 cannot pass with these required contexts unproved.

## Blocker 4 — the nine R8 adapters still do not execute the required semantics

The authentic copied runner prints `PASS source-bound R8 controls=9`. It now rejects zero assertion hashes, wholly commented OCaml inputs in direct adapter tests, missing inputs/controls/assertions, weakened assertion kinds and source-byte drift. Preserve those improvements.

However, deleting **all supplied `forms`, `declarations` and `stanza` expectations** still returns exit 0. Replacing them all with invented forms, declarations and stanza/module names also returns exit 0. These tests preserve every source byte and source/assertion hash. The fields remain ignored.

[characterize_r8.py:91](/tmp/cabol-karda-stage0-r9.L9dwJB/characterize_r8.py:91) now requires some noncomment text, then still searches the **original text** for forms and assertions. `records` remains an empty dictionary at line 260. Direct adapter tests show the semantic gap:

- All five GEN adapters accept their required words inside a comment followed only by `;;`. OCaml parses each as an **empty AST**, with no applications and an empty interface.
- Installed-client and both file/argv adapters accept the same empty-AST construction.
- MODE/local-call and located-client adapters accept unit-valued declarations plus required words inside comments. The compiler confirms zero application nodes.
- The Dune adapter accepts a nonexistent copy input and a generated target with no action.

These direct tests isolate adapter behavior from the outer frozen-file hash gate. The full runner is **not** claimed to accept altered source bytes. The failure is that preserved bytes and word presence never establish the required historical source behavior.

| Adapter | Required evidence still absent |
| --- | --- |
| Locked FC01 purpose/claim | Locked-source coverage, purpose, ABI and source/route-derived claim/refund assertions |
| Preceding-comment boundary | Paired OCaml hosts with unchanged extracted bytes, purpose and outcome |
| MODE/local calls | Actual `test_karda.ml` sites, assembled inputs and finite local calls; it still reads the located-client file |
| GEN3/5/7/10/11 | Exact builders, caller contexts, purposes, products and assertions |
| Located client | Exact empty/TABLE/split/assembled bytes and their outcomes |
| Installed client/documentation | 7,085-byte executable payload, 93 applications, nine relevant calls, 103/99-byte inputs and split/compile results |
| Dune ownership/COPY/generated | Unit ownership, authenticated dependency edges and compilation contexts |
| File/argv | Relationships among payloads, writes, reads and compiler arguments |
| Coherent deletion | Definitions, consumers, assertions and dependencies beyond physical counts/hashes |

Passing the preserved actual R8/review directories still gives `FAIL: missing R8 input`. No historical R8 semantic failure is reproduced by these adapters.

## Reproduction, evidence and next correction

`out/scope-graph.json` and `out/hashes.json` are byte-identical to R13. Five of the 20 manifest entries no longer match: `Makefile`, `semantic.ml`, `scope_graph.py`, `check_scope.py`, and `characterize_r8.py`. `out/reproducibility.json` still says **`complete: false`** and retains the earlier R11 non-rerun statement. No sealed R14 reproduction result exists.

Executed audit drivers:

```sh
timeout 30 python3 /tmp/karda-r14-astra-review-20260917/passive_audit.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/supplement.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/coherent_probes.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/characterize_probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/advanced.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/adapter_advanced.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r14-astra-review-20260917/final_controls.py
timeout 30 python3 /tmp/karda-r14-astra-review-20260917/final_audit.py
```

All collectors exited 0; individual expected failures and their exact argv/stdout/stderr/times are retained. Generation subprocesses were capped at 15 seconds; checker/compiler controls at 10 seconds; characterization at 15 seconds. None timed out. The first baseline included the newly failing last-export case; that run is preserved separately and is not used to claim mutation rejection. Mutations were rerun against the passing 26-host baseline. The compiler-rejected module-type redeclaration trial is retained but is not used as a valid-source finding.

Full `make check`, `test-r14-red`, shared compatibility, production regeneration/reparse, reproduction, full mutations, corpus and integration were skipped under the review's lease limits. Small controls already reject the checkpoint. The smallest next useful gate is a **paired producer/checker source suite** that accepts the valid controls and rejects the accepted wrong-source claims above, built on the required independent shared foundation. Then implement the nine actual source-semantic adapters, wire their gates, regenerate evidence and perform sealed reproduction under controller scheduling. Milestones 3–6 remain uncompleted obligations.

| Evidence file | SHA-256 |
| --- | --- |
| `passive-results.json` | `b1b55141716a1eb47958433b72955a69cb8c8d957b5d51cc5113f1066995b72d` |
| `probe-results.json` | `1089e61fa41131835ff6b24024ea6ec88b82a8ea9a6cc8470f7c7afcee9fdd1f` |
| `coherent-results.json` | `a593fe22915d7c71dd390a3e0831e3a5e73e1ebbc29cdf82a7463966f252ece1` |
| `supplement-results.json` | `8554e964f76f0c12cc3bf0a29407b5f9f592fe4192dcdc2c9a6fa7e5ff6e679d` |
| `advanced-results.json` | `f78fe25a94e0d28944edfad0483af1b37803aad2929b14d929c2c8ca41c8811a` |
| `characterize-results.json` | `31a651b2269c421b5ff652cdb6e7e83d53c4e79dff0065bf102d86df4d884d6a` |
| `adapter-advanced-results.json` | `90c06567eacdce3e2b50cd205e068ba57636723caf1d7997ebc38fb44f84919b` |
| `final-controls-results.json` | `355f8421cc958562584e7ff5a7d7e6593484a5c15aafbe9a75c01af6fb71cfde` |
| Candidate `out/scope-graph.json` | `476a685ef9cc0f45d75fb0aa3366d8ac34f4bf3d3ced942a45cb4fa7e64126cd` |
| Candidate `check_scope.py` | `4c4262f74dd921a29d5f8c189ec440dbe4b690c5356dcf46ef69c3b9bd258480` |
| Candidate `semantic.ml` | `892393907db9808d0058f7f11081528eade5656b93c6df2e93560315d27b21d5` |
| Candidate `characterize_r8.py` | `c44512d2658480ef0a3280e0953bd59d29e97e8802cddd9b171fb58c79175a2b` |

`final-results.json` records the fuller evidence manifest. All **260 candidate files** retain their bytes, size, inode and mtime; none was added. Candidate Git status remains clean at the reviewed commit. The dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11,628,007, inode `233350408` and mtime_ns `1789392383807807861`. It was neither changed nor staged. Only this report is committed. No push or integration occurred.

# Karda Stage 0 R13 — independent Milestones 1–2 review

**REJECT.** The physical inventory, full SHA-256 declaration values, and several R12 lexical repairs are preserved. Rebuilding the semantic executable closes the tested cache replacement hole. However, the new checker copies semantic claims from the supplied certificate into its expected results. It accepts fabricated bindings, fabricated declarations in comments, deleted exports, and deleted obligations. Real lexical/module and Dune errors also remain. The nine R8 adapters check source hashes and text presence, not their required semantic behavior. Milestones 1–2 remain partial; this certificate must not authorize dependent semantic work.

## Candidate, authority, and review boundary

- Immutable candidate: `/tmp/cabol-karda-stage0-r9.L9dwJB` at **`401702d04e44558c43f068326f1b0c25f477e590`**.
- Range: R12 `f6c7b51`; R13 red contract `cde79c8`; R13 implementation `401702d`.
- Source authority: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Authorities read: supplied/global and repository agent instructions; locked five-language goal; Stage 0 work orders and shared host-evidence dependency; R9 design; shared OCaml host-evidence foundation design; and the R12 rejection. No applicable `CONTEXT.md` was found in the checked paths.
- Retained evidence: **`/tmp/karda-r13-astra-review-20260917/`**. This contains source fixtures, copied tools, complete command results, compiler oracles, false certificates, and preservation snapshots.

Only bounded small controls and read-only inspection ran. The main fixture has **27 hosts / 32 applications**; seven separate packages contain one host each. Each checker harness supplies only the two physical-file SHA-256 constants for its independently constructed fixture files. Candidate tool sources remain unchanged copies. This explicit fixture adaptation is not a bypass of the production physical-file pins. The initial 28-host trial exposed the nested-signature failure; that case was then isolated so it could not mask false-evidence tests against an accepted certificate.

No production semantic reparse, clean reproduction, Dune/frontend build, full mutation suite, full `make check`, corpus gate, shared-ledger gate, or integration ran. CardaLog retained the campaign build lease. No such result is implied below.

## Verified physical facts and repairs

Independent Git tree selection and batch blob comparison authenticate all **206 distinct physical rows**, including path, mode, OID, byte count, SHA-256, and row ID. Every extracted file equals its pinned Git blob. There are **122 implementations and 36 interfaces**. The path-array digest remains `e43b21e71416a71b389bb1e07b37f4b3c8054418bdd3d2f94beeb4c1f2382e1a`.

All **38,208 complete physical application records**, including callee spans and ordered argument labels/spans, equal the retained independent R9 walker output. Its source and result hashes were authenticated against prior review evidence. The retained output SHA-256 is `26dea468320c08a22345bcde84530ebe9ea2d3ad80efd361019ec8fb89dd55b2`; the physical span-array digest remains `d85de0803704c69be55817c76a2267fe612ed3d3c78615ef9999c86a7d67c559`. This is a fresh exact comparison with authenticated retained parser output, not a new full parser run.

The graph has **158 hosts, 38,208 unique application IDs, three Dune files, 26,096 unique declaration IDs, 400 modules, and 1,655 non-application obligation rows**. Its complete physical projection matches the inventory. Every declaration ID independently recomputes as full SHA-256 under the implemented `karda-r13:decl` / `karda-r13:module` identity scheme. This authenticates the implemented values and uniqueness, not declaration completeness or conformance to the shared foundation's structural/source-content identity design.

| Resolution kind | Count |
| --- | ---: |
| lexical-declaration | 11,905 |
| prelude | 483 |
| missing-module | 12,056 |
| missing-name | 6,004 |
| non-identifier | 7,748 |
| dynamic-callee | 12 |

The split is **12,388 bound / 25,820 unresolved or dynamic**. Every nonbound application has an obligation; no bound application retains one. There are no production `module-member` resolutions. The non-application rows comprise **177 open, 1,105 qualified-reference, and 373 module-alias obligations**. There are 1,654 distinct rows; one is duplicated. All **20 manifest entries** match current bytes. These are coverage and arithmetic facts, not semantic acceptance.

Small source controls confirm R13's repairs for ordinary function parameters, parameter shadowing/restoration, let-operator body patterns, ordinary opens hiding earlier values, open-only modules not reexporting members, nested `A.B.f`, missing `A.B.f` when only `A.B.C.f` exists, and latest exported values. Nonrecursive RHS lookup, local value restoration, raw strings, quoted characters, UTF-8 offsets, and simple signature hiding remain correct in the tested cases. Simple object methods and first-class module unpacks now retain their application; the unpack has an explicit context obligation. Independent `ocamlc -dtypedtree -i` controls corroborate the selected binding rules and missing-member negatives.

The copied producer also overwrote a forged `build/semantic` executable despite a supplied stamp. The poison executable's marker was not created, and generation returned the authentic 27-host/32-application graph. The checker ignored both `KARDA_R10_WALKER` and `KARDA_SEMANTIC_BINARY` overrides and compiled its independent walker in temporary space. These tested runtime cache paths are repaired. They do not establish semantic checking.

## Blocker 1 — semantic verification now trusts the report

The central regression is in [check_scope.py](/tmp/cabol-karda-stage0-r9.L9dwJB/check_scope.py:383). For each independently parsed application, lines 383–385 copy `resolution`, `resolution_kind`, declaration/module/member IDs, `export_proof`, and `obligation` from the **supplied application** into the expected application. The later comparison necessarily agrees. `checker_resolution` is never called.

Similarly, `independent_decls` is computed at lines 294–299 but never compared with the supplied declarations. A declaration is accepted if its name occurs somewhere inside the supplied byte span and its hash matches the supplied name/kind/offset. Module records come from the report. Expected non-application obligations are copied from the report's host records at lines 352–355. The independent OCaml walker emits no environments and always emits an empty module table. Removing imports of producer semantics has therefore removed checking rather than replaced it with independent reconstruction.

Each following mutation is applied to the **accepted 27-host/32-application certificate**, with unchanged source and physical pins. Counts and dependent strings are made consistent where needed. Each returns **exit 0**:

| False evidence | Accepted result |
| --- | --- |
| Select the outer `f` inside `let apply f = f 1` | Wrong same-named declaration passes |
| Invent a `ghost` declaration at the `ghost` text inside an OCaml comment, then bind its call | Unresolved falls from 13 to 12 |
| Replace a module member ID with an invented 64-character value and update its proof string | Nonexistent member passes |
| Delete every module export | Existing module-member claims still pass |
| Delete every host obligation and the global obligation list | Lost non-application evidence passes |
| Label every application `bound/prelude`, with `prelude:invented` evidence | **32 bound / zero unresolved** passes |
| Replace a declaration's module environment with `fabricated` | Wrong environment passes |
| Delete a declaration from the authentic graph | Missing declaration passes |
| Forge a module-member application's `binding_decl_id` alone | Wrong declaration ID passes |
| Add `complete: true` and `blocking_obligations: []` | Unchecked completion fields pass |

The universal prelude mutation prints:

```text
PASS scope evidence hosts=27 applications=32 unresolved=0 dune=1
```

Physical defenses still reject missing applications, duplicate hosts, empty unresolved obligations, altered Dune stanza contents, and coherent Dune source/report changes under the old physical source hash. Incoherent module-ID/member-proof alterations also fail. These checks do not reject the coherent false certificates above.

The next checker must enumerate declarations, environments, module views, and obligations from authenticated source **before consulting supplied semantic tables**, then compare exact identities and facts. Keep physical parsing and runtime isolation; remove the semantic pass-through. Add strict schema/enum validation. A successful command cannot certify a graph whose semantic claims were used as their own oracle.

## Blocker 2 — real semantic environments remain incomplete or wrong

The following bounded controls distinguish source semantics from malformed-report attacks. All positive source controls compile with OCaml 5.3.0.

| Source case | R13 behavior | Required behavior |
| --- | --- | --- |
| Outer module `X`, then functor parameter `X`, with `X.f 1` in its body | Selects **outer `X.f`**; checker passes | Select functor parameter's signature member |
| Outer value `f`, then object instance variable `f`, with `f 1` in a method | Selects **outer `f`**; checker passes | Select the instance variable |
| Named module type `S` constrains `M`; call valid `M.f 1` | `M` has empty exports; checker accepts missing-module result | Resolve the named signature and expose `f` |
| `let open struct let f x = x end in f 1` | Drops `f`, emits missing open/name; checker passes | Traverse the module expression and bind `f` |
| Outer `M`, local `let module M`, calls before/inside/after | Producer selects the correct outer/local/outer members; checker **rejects** | Accept the valid shadow/restoration proof |
| Alias `N = M`, followed by local rebinding of `M` | Producer preserves `N`'s original member; checker **rejects** | Accept captured alias identity |
| Valid nested constrained signature exposing `M.N.f` | Producer binds it; checker **rejects** | Accept the real signature/module identities |
| Same nested signature hides `M.N.hidden` | Producer nevertheless binds the hidden member | Refuse missing exported member |

The last negative is independently rejected by `ocamlc` as `Unbound value "M.N.hidden"`. Its producer output is retained from the initial trial; it is not claimed to pass the checker, which rejects the signature module identity first.

The valid local-shadow, alias-capture, and nested-signature checker failures all report `FAIL: module identity probe.ml`. At `check_scope.py:321–335`, same-named structure declarations prevent the intended local-module fallback, and signature module records lack matching declaration rows. For the semantic errors, `semantic.ml` discards functor parameters, walks object methods using the outer value environment, ignores module-type declarations, and filters constraints only by top-level exported names. These are verified source causes, not timing or cache hypotheses.

## Blocker 3 — obligations and Dune contexts still do not close the source graph

R13 now records the simple three-reference case `module Alias = Missing; open Unavailable; let value = External.thing`. The accepted tiny certificate still records **no obligation** for each of:

```ocaml
include Missing
let x = let module M = Missing in 1
let x = let* y = 1 in y
```

It also omits an unqualified missing non-application value. Conversely, a valid `let good = M.f` receives the same missing-module-export obligation as `Missing.f`: `Pexp_ident` sends the **whole value path** to module-only lookup. Let-operator references, local aliases, includes, and value references need namespace-aware checking with an exact independently enumerated obligation set.

The simple Dune exclusion now excludes `probe`, and both `copy_files#` records retain their actual dependency strings. Singular generated `target` fields are preserved. These repair R12's direct omissions. The following small parser/ownership controls still fail:

- With a library `(modules :standard \ probe)` followed by an executable owning `(modules probe)`, both producer and checker return the library's exclusion obligation immediately. They never reach the real executable owner.
- A library with default modules yields a `dune-context:...` label rather than unit ownership.
- A parent stanza with `:standard` incorrectly owns `child/probe.ml` without a directory-context rule.
- Plural rule `targets` are recorded but ignored by owner lookup; only singular `target` is used.
- Plural tests retain their names but still yield a combined stanza label rather than unit and entry-module contexts.

These are bounded source-level controls; no Dune build was run. More directly, the **production graph assigns all three `test/karda/clients/*.ml` files to `test:test_fl_w2_installed_client` merely through dependency membership**, without proving the actual compiler commands. A test's file dependency does not make that file one of its compiled modules.

The graph still has no authenticated support closure, source/interface pairing, wrapper/private export view, imported signature evidence, compiler flags, or installed-client command contexts. Copy paths and generated action strings are neither replayed to source/output edges nor represented by precise context blockers. Its 1,655 obligation rows contain no Dune/copy/generated/context kinds. Flattened hashes and ownership strings do not establish those dependencies.

The accepted shared host-evidence certificate and separate Karda adapter required by the Stage 0 work order are still absent. That prerequisite must be satisfied before Milestone 2 acceptance.

## Blocker 4 — the nine R8 adapters do not execute the required semantics

The authentic characterization copy returns `PASS source-bound R8 controls=9`. Missing inputs, deleted control IDs, omitted refund assertions, blanket `nonempty` kinds, and source-byte drift are correctly rejected. A full-run comment-only claim replacement still fails its frozen source hash, even when the supplied assertion hash is updated. Preserve these integrity checks.

However, `characterize_r8.py:85–95` checks substring counts and line-start declaration regexes. No OCaml AST, source/value evaluation, product/control-flow proof, or R8 census is consulted. `records` is an empty dictionary. The named adapters have these missing requirements:

| Adapter | What remains unproved |
| --- | --- |
| Locked FC01 purpose/claim | Locked fixture/port coverage, purpose and ABI derived from sources/routes |
| Preceding-comment boundary | Paired OCaml hosts and unchanged bytes/purpose/outcome |
| MODE/local calls | Actual `test_karda.ml` call sites and their assembled sources; the adapter reads the located-client file instead |
| GEN3/5/7/10/11 | Exact builders, finite caller contexts, products, purposes and assertions |
| Located client | Exact empty/TABLE/split/assembled input bytes and results |
| Installed client/documentation | 7,085-byte executable payload, 93 applications, nine relevant calls, 103/99-byte inputs and split/compile outcomes; HTML length is unrelated evidence |
| Dune ownership/copy/generated | Actual ownership, source/output dependency edges and compilation contexts |
| File/argv edges | Payload/write/read/compiler argv relationships |
| Coherent deletion | Semantic definitions/consumers/assertions/dependencies; only physical JSON hashes/counts are checked |

Deleting **every supplied `forms` and `declarations` expectation**, deleting the Dune module requirement, and setting **every supplied assertion SHA-256 to zero** still returns **exit 0, controls=9**. The hardcoded source hashes remain active; this demonstrates ignored assertion fields and absent semantic strength, not a source-hash bypass.

Separate direct adapter unit probes confirm the distinction. Five OCaml adapters accept files consisting entirely of comments containing their required words/declaration lines. `ocamlc -i` confirms each file has an empty interface. These direct probes intentionally bypass only the outer frozen-file hash gate to test the adapter itself; the full runner is not claimed to accept changed source bytes. The preceding-percent-comment helper does reject its narrow all-comment Karda case, but it still does not perform the required paired OCaml-host test.

Passing the actual preserved `/tmp/cabol-karda-stage0-r8.YO3Jzf` and `/tmp/karda-r8-astra-review.evDf6S` still produces only `FAIL: missing R8 input`. No historical semantic failure is characterized. The R13 permanent adapter test merely checks that function names and the words `forms`/`declarations` occur in tool source. Its Dune exclusion assertion checks only that an owner string is nonempty. These red-contract tests cannot establish their advertised properties.

## Reproduction, commands, and preservation

`out/reproducibility.json` still reports **`complete: false`**. Its source-binding status explicitly says the fresh-source reproduction was not rerun under the R11 lease. The older two-run receipts are historical; there is no R13 sealed reproduction claim.

Executed audit drivers:

```sh
timeout 30 python3 /tmp/karda-r13-astra-review-20260917/passive_audit.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r13-astra-review-20260917/probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r13-astra-review-20260917/coherent_probes.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r13-astra-review-20260917/characterize_probes.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r13-astra-review-20260917/supplement.py
timeout 30 python3 /tmp/karda-r13-astra-review-20260917/final_audit.py
```

All drivers exited 0; these are evidence collectors, not acceptance gates. Individual generation calls were capped at 15 seconds; checker/compiler controls at 10 seconds; characterization at 15 seconds. No command timed out. Exact argv, exits, stdout, stderr, and elapsed times are retained. The initial masked mutation trial is preserved separately and is not used as mutation rejection evidence.

Full `make check`, `test-r13`, production reparse, full mutation/reproduction, shared compatibility, corpus and integration gates were skipped under the lease limits. The independent failures decide this checkpoint. The smallest next useful check is a paired source-reconstruction checker suite that rejects the coherent false certificates above and accepts the valid signature/local-shadow controls, followed by the required shared-foundation adapter and real historical R8 semantic adapters. Milestones 3–6 remain uncompleted obligations.

| Reviewed artifact | SHA-256 |
| --- | --- |
| `physical-scope.json` | `1182cd27113f22a88b0f1e9f27646fbb357dbc3ee15bf8bf87df30c6dc56ad8d` |
| `physical-applications.json` | `94a9016a0a0568f39b7213fefbfb0999a2332f4b91ef13852754e191719aab37` |
| `out/scope-graph.json` | `476a685ef9cc0f45d75fb0aa3366d8ac34f4bf3d3ced942a45cb4fa7e64126cd` |
| `semantic.ml` | `262db4ecc564f849ade9b50641421ff17202a2fb51c553041c3def5314fe935f` |
| `independent.ml` | `a9abde4fc5b4f48548d47710170f9f0b7ee71a824c38930fc8cb5f9b3dc6aceb` |
| `scope_graph.py` | `00d794d475bc0c8437c2f613638043eab43e0cd1e132df82b831e5f787303579` |
| `check_scope.py` | `e092f0f942e02093c2c13de04bb5c86e5e6aab68d3b818db62773d6b904c465e` |
| `characterize_r8.py` | `35a67d6821c6e32ca2e25ef28ad367f2de8058895f96f4eb0fe82791399bafb8` |
| `out/hashes.json` | `2f23c821d5b94f00e07673d7987c7f579995285f62c4090a61b48272aca86b0d` |
| `out/reproducibility.json` | `b6dbea395f9aa741f754db62bb88955d4e4578450b80439adae7c2a034643639` |

Key evidence SHA-256 values:

- `passive-results.json`: `2ce7f3441751c32a4938cc0f5155f602dbf430657820d934541340491915165f`
- `probe-results.json`: `55bff3e46d0b41f5e5e548ddbe8aa0d72ae8f638218c4a477e00cf6b02967545`
- `coherent-results.json`: `2d14408e5188dcf7c2c01f85815d77d47c35892f4a0952234c40bf07d0480a52`
- `characterize-results.json`: `3b72295f8e470a45f456a4ad6468604ae1d14bc6eebfee14cb9c997104617908`
- `supplement-results.json`: `982a99eed70cfb6b44a363406dea07756a656247c23c49342a3b4e5b624c1af4`
- `production-details.json`: `fad04e28d4c3273d33e8a119eb7a379187d04f603c579256a0afc99d1b692ee7`
- `before.json`: `1d32eb49f0ea37ee217a644d422b505773930f4a0570b209f9479e9f0b56882a`

`final-results.json` retains the full audit-script/certificate hash manifest and preservation result. All **259 candidate files** retain their bytes, inode, size, and mtime; none was added. Candidate Git status remains clean at the reviewed commit. The dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11,628,007, inode `233350408`, and mtime_ns `1789392383807807861`. It was neither modified nor staged.

Only this report is committed. No push or integration occurred.

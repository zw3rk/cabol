REJECT.

R7a8 repairs the seven declaration cases identified in R7a7, rejects the simplest false generation-rule ownership, and binds its current receipt to the regenerated artifacts. The frozen counts, source payloads, binaries, canonical views and seal authenticate. The foundation checkpoint still fails: both walkers omit declarations that occur in the pinned source, and the new Dune checker repeats incorrect ownership decisions. Shared Milestones C–F remain unavailable. Current reproducibility evidence correctly remains single-run, pending clean double reproduction.

Candidate: `/tmp/cardalog-stage0-r7a5-work` at immutable commit `48e3c5cd40e7f5c7e7f09199d6985d04b0958089`, based on R7a7 `c60e992f7671ba09ecf2d28ff97805652e62c723`. The five-commit range contains red controls `7448f4c`, implementation `1cc4708`, receipt correction `d0867ca`, duplicate-verifier removal `f02b23b`, and regenerated evidence `48e3c5c`. It changes 23 files. The source census pin remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. The controller was on `integration/four-language-completion-20260908` at `559fc53b5d8101c7e685120a2f41a490acd9ff3b` when executable controls began.

Authority: applicable agent instructions; the locked five-language goal's Stage 0, ownership and review requirements; `locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`; the shared host-evidence foundation design review of 2026-09-15, especially exhaustive source records and independent reconstruction; and the complete R7a7 review of 2026-09-17. This review changes no locked syntax, migration disposition or R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a8-astra-review.40lnk0hc` (`$E` below). It includes three bounded drivers, exact fixture bytes, command logs, full walker outputs, source/hash audits, Dune comparison inputs and outcomes, and before/after snapshots. The prior 27-fixture harness was adapted and rerun against this commit; additional probes were written independently for this review.

**1. P1 — Matching declaration walkers still omit required declarations, including actual pinned labels.**

Fresh standalone OCaml 5.3.0 builds of both walkers match the tracked binaries byte-for-byte. All 27 retained fixtures compile, all 54 walker invocations exit 0, and the compared declaration, binder, application, form, pattern, open and include records agree. Structure/local exceptions, ordinary constructors and record labels, extension constructors, type substitutions and module substitutions now appear. The earlier constrained/nested signatures, includes, functors, externals, newtypes, modules, empty source and signature-exception controls also remain intact.

Twelve further independent fixtures compile with `ocamlc -c`, and both walkers exit 0 for all 24 invocations. Their agreement exposes the remaining omissions:

| Compiler-accepted source | Both walkers emit | Required missing records |
|---|---|---|
| `type t = C of { x : int; y : string }` | Type `t`, constructor `C` | Inline record labels `x`, `y` |
| `exception E of { x : int }` | Exception `E` | Inline record label `x` |
| `type t = ..` followed by `type t += C of { x : int }` | Type `t`, extension constructor `C` | Inline record label `x` |
| `module type S := sig val x : int end` followed by `module M : S` | Only module `M` | Module-type substitution `S`, nested value `x` |
| `class c = object (self) val x = 1 method m = x end` | Only binder `self` | Class `c`, instance variable `x`, method `m` |
| Class and class-type signatures with `val x` and `method m` | No declarations | Class/class type and member declarations |
| Class inheritance `inherit c as super` | No declarations | Classes, methods and inheritance alias `super` |
| `type packed = Pack : 'a -> packed` and a pattern `Pack (type a) (x : a)` | Type/constructor and ordinary value binders | Existential type binder `a` |

This is not only missing future syntax. The retained source `source/src/cardalog/fact_catalog.mli:9` declares `Named of { type_name : string; atom : string }`. An independent, tiny `label_declaration` callback over that one interface finds 21 label declarations. Both frozen inventories retain only 19: `type_name` at bytes `[284,303)` and `atom` at `[310,324)` are absent. The payload SHA-256 is `e935409474aa4bb4ed88878e5ac2ccf607dfc02d06eabde95411b1b8af4954df`, already authenticated against the pinned Git tree. See `pinned-inline-labels.json` and `label_probe.ml`. Other selected files also contain inline-record constructors, but this review did not regenerate the census to enumerate their complete missing-label denominator.

The cause is visible in the changed source. `analyzer.ml:26` records a constructor name without traversing its declaration arguments for labels. Its `add_type` only collects labels directly under `Ptype_record`. `independent_inventory.ml:16` repeats this collection strategy. Their custom signature traversals likewise omit `Psig_modtypesubst`; the checker explicitly ignores it and class declarations at line 42. Both use corresponding `Ast_iterator` overrides plus corresponding manual signature walks, with wildcard omissions. Separate files and equal totals do not provide the required independent declaration reconstruction.

The same traversal also mixes metadata with executable applications. Both compiler-accepted controls below report one ordinary application row, with no metadata distinction:

```ocaml
let f x = x
let v = 0 [@@foo f 1]
```

```ocaml
let f x = x
let v = f 1
```

`additional-declarations.json` retains their exact source spans. The authority requires separate metadata inventory. The inherited or-pattern control also still emits two separate `x` occurrence rows without the required logical declaration joining their proofs. These are source-record defects; C–F deferral does not make source omissions or metadata misclassification complete.

Correction: cover every declaration family and structural child, including inline constructor/extension arguments, substitutions, classes and existential binders. Separate logical declarations from occurrences and metadata from executable syntax. Use the specified exhaustive producer and genuinely separate checker reconstruction. Add exact positive/negative records for these cases, including the authenticated pinned interface, before another full regeneration.

**2. P1 — The new Dune checker still accepts false generation-rule and empty-selection ownership.**

`dune_checker.py` does not import the producer parser, and the old verifier duplicate was removed. The new helper bodies are not the old byte-for-byte duplicate. However, both implementations still flatten token strings, search fields outside their structural context, combine `modules` with `names`, and apply the compilation-kind guard only when the selector list is empty.

This source-only rule has no compilation owner:

```lisp
(rule
 (target generated.ml)
 (action (write-file generated.ml "(modules unrelated)")))
```

Both parsers read the **quoted output payload** as a `modules` field, then assign the rule as the owner of `src/cardalog/unrelated.ml`. The actual new reconstruction/comparison block extracted from `validate_foundation.main` accepts the producer's false owner record. `dune_checker.py:88` searches raw text for the field marker; `owns_module` at line 133 bypasses the kind check when that search supplies selectors. Thus the R7a8 simple-rule repair can still be bypassed without any actual `modules` field or compiler stanza.

Both implementations also collapse `(modules)` and an absent `modules` field into `[]`. The exact comparison block accepts `(library (name x) (modules))` as owning `unrelated.ml`, although the explicit empty selection must not acquire default ownership.

Paired controls establish what improved and what still fails:

| Tiny source/comparison | Result |
|---|---|
| Explicit library ownership of `good.ml` | Accepted |
| Delete that genuine owner | Rejected: `dune ownership` |
| Ordinary generation rule with no selector, empty ownership for `unrelated.ml` | Accepted |
| Add a false owner to that ordinary rule | Rejected: `dune ownership` |
| Explicit empty `(modules)` with false ownership | Accepted incorrectly |
| Rule whose quoted output contains `(modules unrelated)` | False rule ownership accepted |
| `(modules (good) main)` | Producer records only `good`; checker records both; rejected as `dune source or stanza identity` |
| `(library_parameter (name p))` | Producer assigns no owner; checker assigns every module; rejected as `dune ownership` |

These eight outcomes are in `dune-comparison-controls.json`. They execute the candidate's Dune comparison statements against tiny physical source inputs; they are not full 124-host verifier or C–F acceptance runs. No Dune build was run. The nested-set and `library_parameter` rows establish implementation divergence, not compiler acceptance. The generation-rule payload case is a direct structural misread regardless of compilation.

The apostrophe parser discrepancy from R7a7 is repaired: both preserve `Foo'`. Comment removal and the simple `:standard \\ main` controls also pass. Both parsers still reject the escaped-quote control in `dune-extended.json` as an unterminated stanza because quote toggling ignores escapes. The retained Dune sidecar still covers two selected files and 124 ownership entries with two installed-client gaps, not the required support closure.

Correction: reconstruct source-located Dune structure, preserve absent versus explicit empty fields, treat quoted action data as data, and filter compilation owners before evaluating selectors. Authenticate the support/context closure through shared Milestone D. Test semantic ownership and divergence independently; changing duplicate helper names or matching their outputs is insufficient.

**3. The frozen snapshot and current receipt authenticate; double reproduction remains pending.**

Independent pinned-tree selection yields exactly the 171 retained physical paths. Every mode/object pair matches Git. Every retained source payload matches its blob identity, SHA-256 and byte length. The report scope and source-enriched embedded inventory match those records.

All 17 current seal digests match the actual files. Both binaries match fresh standalone builds of their source. The two inventories each contain 124 hosts and agree on all compared records. Recomputing the display counts from those frozen records gives:

| Record | Count |
|---|---:|
| Physical rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Binders | 22,925 |
| Patterns | 42,402 |
| Forms | 15,648 |
| Modules | 315 |
| Signature/declaration rows | 2,784 |

The report's canonical signature, module and binder projections exactly match the retained checker inventory, including identities; each view has unique IDs. All 36,198 static-site records match their source-sliced argument strings, callee fields, IDs and declared `needs_context` state, with unique site IDs. This authenticates the frozen projections, not source completeness: the missing pinned labels above remain decisive.

The R7a8-schema receipt, still named `out/r7a7-receipt.json`, now binds seven actual artifact digests: report, both inventories, Dune sidecar, seal and both binaries. All match. The earlier contradiction that listed the recorded regeneration as skipped is removed. Its receipt SHA-256 is `e5e95cee1f671e6601837fe5587fa177b989ed81550a6f7b337c38ff8fe1f264`.

`out/reproducibility.json` now binds the current report and both inventory hashes. It explicitly says `single-regeneration-validated-pending-double-reproduction`; old hashes are confined to `historical`. Preserve that status. The supplied regeneration and successful full-validation command claims were inspected as retained evidence, not independently rerun. Current digest binding is repaired; it does not establish clean double reproduction or accepted C–F qualification.

Selected SHA-256 identities:

| File | SHA-256 |
|---|---|
| `analyzer.ml` | `97f30ac533c18c9216eedc55965e73d9b6582da3623feeefe6283653d1f67fc0` |
| `independent_inventory.ml` | `7fdd07618b1e925e548d554baa7dfe959951e2e8eb814f9a11f24cd8888dd748` |
| `dune_checker.py` | `140b8dcd0ef590083099fc390857ec968b5dde52eddbfde1c002c7287416eb52` |
| `build/analyzer` | `738e0148a0de10ce9f3e192536330431eed84a6d54806530fc2df31269b35a3a` |
| `build/independent_inventory` | `4dbfb17073fa2e7f704f0a7a843496f691156ce6d1d40bbf30d74cee0ec20a98` |
| `out/foundation.json` | `22ebc74dab2349bc324fe11d69efe1605dcbda561ba4a21c6bb11501f104fbca` |
| `out/inventory.lines` | `7a90667ebea2eb33f7e2bc257bcc9b6eba9ab7243d79d3aec9abcb0ea9589b94` |
| `out/independent.lines` | `534dd9d8c5f68f473d40ab7810a974368936c9239af99e424baec4acc33cbb5d` |
| `out/hashes-counts-opens.json` | `6f05af97e2941a1c473afeada9baf2a70538c6e76673cb59498c8f77829d32c9` |

**4. Adapter, denial and read-only boundaries remain intact; C–F cannot pass.**

The compiler-accepted three-application adapter control retains all three applications with both ordinary and role-qualified declaration groups. Invalid groups, duplicate declaration IDs, empty names and empty occurrence lists are rejected. Empty source and empty declaration collections remain legal at the local `allow_unverified=True` seam. These controls assert adapter behavior, not complete certificates.

Changed source bytes and missing source are rejected. Injected source-read denial raises `PermissionError` in both the adapter and the new Dune reconstruction. Both standalone walkers exit nonzero for missing source. Production adapter loading without an authoritative checker is rejected.

`make -n verify` prints only `timeout 120 python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol`. There is no generation prerequisite. An actual bounded `make -j1 verify`, using the scratch certificate with an unavailable source root, fails with `FAIL: shared certificate: bundle.hosts[0].source.repo_path: source is unavailable` (validator exit 1, Make exit 2). It changes no candidate files. Source inspection finds no report/seal write-back. This proves the denial path and target separation; it does not substitute for a successful complete validation run.

Seven C–F targets were run separately in the candidate and controller: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, and `host-evidence-seal`. All 14 invocations explicitly report unavailable and exit 2. The report still declares `blocked-on-shared-milestones-C-F`, retaining 36,198 lexical gaps, two installed-client context gaps and R7b/R7c follow-ups. No accepted shared certificate exists in this package. Keep this honest boundary; the Stage 0 foundation checkpoint and R7b progression remain blocked.

**Executed checks and limits.**

These aggregate commands ran from `$E`, all exiting 0. Their exits mean the observations and assertions were captured, not that the candidate passed acceptance:

```sh
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B review_controls.py
timeout --kill-after=5s 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B extended_controls.py
timeout --kill-after=5s 60 env PYTHONDONTWRITEBYTECODE=1 python3 -B final_controls.py
```

| Inner command/check | Bound | Outcome |
|---|---:|---|
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/analyzer analyzer.ml`, and corresponding checker build in scratch | 30 s each | Both exit 0; exact candidate binary hashes |
| `ocamlc -c <fixture>` for 27 retained plus 12 additional fixtures | 10 s each | All 39 exit 0 |
| `<scratch>/walkers/build/{analyzer,independent_inventory} <scratch>/fixtures <fixture>` | 10 s each | All 78 exit 0; omissions above |
| `python3 -B r7a8_red_tests.py`, isolated copy | 60 s | Exit 0; six declaration fixtures and Dune controls |
| `python3 -B r7a7_red_tests.py`, isolated copy | 60 s | Exit 0; three tests including eight declaration fixtures |
| `python3 -B r7a6_red_tests.py` | 30 s | Exit 0; four witnesses |
| `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s | Exit 0; 13 tests |
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o label_probe label_probe.ml`; probe of pinned `fact_catalog.mli` | 30 s / 10 s | Exit 0; two authenticated labels omitted |
| Tiny Dune reconstruction/comparison and adapter/source-denial controls | Bounded aggregate drivers | Outcomes above |
| `make -n verify`; source-denial `make -j1 verify` | 10 s / 30 s | Exit 0; expected Make exit 2, unchanged inputs |
| Seven C–F `make -j1 <target>` commands in each of candidate/controller | 10 s each | All 14 explicit exit 2 |
| Frozen source, count, canonical-view, static-site, seal and receipt audits | Bounded drivers | All listed identity comparisons pass |

The supplied R7a7/R7a8 test scripts compile absolute source paths and can write `.cmi`/`.cmo` beside them. They were run from scratch copies, preserving the candidate. No 124-host regeneration, successful full verifier run, broad mutation suite, clean double reproduction, Dune build, frontend/corpus/integration gate, Lean or Blaster run occurred. Those checks require controller scheduling and are not inferred from this review.

All 239 candidate files outside `.git` have identical before/after hashes. Candidate HEAD remains `48e3c5cd40e7f5c7e7f09199d6985d04b0958089` and status remains clean. The protected migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing modification was preserved. Only this report belongs in the review commit.

Next bounded correction: first close the remaining source-declaration and metadata defects with independent compiler-controlled records, then replace the Dune string/selector heuristics with independent structural/context reconstruction. Preserve the verified R7a8 repairs and current digest-bound evidence as a partial snapshot. Consume the accepted shared C–F certificate before the language checkpoint. Schedule corrected regeneration, full verification and clean double reproduction under the controller's lease, then obtain a fresh immutable review. This rejection authorizes no migration disposition change, push or deployment.

REJECT.

CardaLog R7a3 does not establish the R7a source and lexical foundation. It replaces lexical resolution with a blanket unresolved result, substitutes fabricated records for missing module declarations, and accepts coherent false application, declaration, form, and gap evidence. Immutable verification is fixed. R7b value-flow and R7c assertion/product analysis remain properly deferred; their implementation is not a condition of this R7a review.

Candidate: `/tmp/cardalog-stage0-r7a3.rPMZ2o`. Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`. Independent review evidence: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a3-acceptance-dz34kto5`.

The prior R7a2 REJECT, Stage-0 goal and work orders were read. The active host-evidence work order already treats R7a1–R7a3 as failure specimens and requires a shared source and lexical certificate. This review independently confirms that R7a3 must not be accepted or used as semantic authority.

**Verified improvements and limits.** The frozen `make verify` and a direct checker control both return 0. The checker reconstructs the selected Git paths, modes, blob IDs, lengths and SHA-256 values, checks all selected archive bytes, and invokes the separate compiler-libs inventory for 124 OCaml hosts. The physical denominator remains 171. Its independently rerun syntax totals are 36,198 applications, 42,402 patterns and 15,648 selected forms. These checks do not establish the submitted application fields or declaration identities. Nested interface traversal now counts 414 declarations, and a small polymorphic-variant control counts its two binders. The report contains no completed R7b/R7c census.

Material findings:

1. **Declaration totals conceal missing and invented records.** The submitted host inventory contains 22,926 binders and 295 module declarations. `foundation_analyzer.py:13-16` overwrites these with 22,911 and 315. `validate_foundation.py:54-56` applies the same fixed `-15` and `+20` adjustments to its independent totals. There are no emitted value-binder records with names, identities or scopes to reconcile. At `foundation_analyzer.py:29-30`, the missing module count is filled with 20 records under nonexistent host `src/cardalog/functor-results`, repeating `StringMap`, `StringSet`, `IntMap`, and `IntSet` five times at invented byte ranges 0–1 through 19–20. The checker manufactures the same records at `validate_foundation.py:93-96`.

   The inventory contains exactly 20 `Pexp_letmodule` forms, but `analyzer.ml:47` emits only their form count, not their module declarations. Examples are `src/cardalog/cardalog_main.ml:366` (`Pluc`), `src/cardalog/cardalog_public_private.ml:137` (`Fragment`), and `src/cardalog/surface.ml:1444-1445` (`R` and `Dsl`). A tiny local-module source returns zero module declarations from both walkers. The fabricated functor records cannot supply these missing identities. The old functor omission has not been repaired by a complete source-derived declaration reconciliation.

   Binder handling also remains incorrect. For `let f n = for i=0 to n do ignore i done`, both walkers report four binders instead of three: the loop variable is counted in the expression rule and again in the pattern walk (`analyzer.ml:45,49-52`; `independent_inventory.ml:16-17`). For `let f (x as y) = x + y`, the producer reports two binders while the independent walker reports three: the producer deliberately skips the alias when its child is a variable. These are real positive source controls, not count forgeries. Recovered polymorphic-variant and nested-signature counts do not establish declaration identity or scope.

2. **Required source-order lexical semantics are absent.** `foundation_analyzer.py:9` assigns exactly the same unresolved reason to every one of the 36,198 applications. `validate_foundation.py:87` rejects any other resolution status. There is no declaration-backed resolver for local names, later opens, includes, local aliases, nested qualified paths, shadowing, or type-versus-value namespaces. `analyzer.ml:63` emits scalar binder/open/include counts rather than the necessary records and environments. Interface declaration rows have names and spans but no containing module identity. The prior R7a2 failures were not resolved by marking every call unresolved. These are R7a obligations, even while value evaluation remains deferred.

3. **The independent walker does not authenticate the critical submitted facts.** It emits application, callee and argument spans, but `validate_foundation.py:65-89` compares submitted sites to the supplied `inventory.lines`, not those independent application records. Declarations are also compared only against the producer inventory. Independent host checks use totals. I coherently changed inventory, embedded hosts and report sites, updated all artifact hashes, and obtained exit 0 for a nonexistent callee, callee span `[0,1]`, and an empty argument list. Coherent invented signature and module names at bytes 0–1 also passed. The report's entire forms map can be replaced with `{"Pexp_let":-1}` and still pass. Scalar count equality is not independent provenance verification.

4. **Dune, interface and member identity remain an R7a gap.** `dune_ownership.py:4-11` emits empty stanza arrays and groups files by lowercase basename with an inferred sibling `dune` path. It explicitly reclassifies exact stanza parsing as an R7b dependency. `validate_foundation.py:106-113` requires those empty arrays and reproduces the same path heuristic. No verified stanza ownership, wrapping/privacy, signature export, compilation context or member declaration backs a call identity. Authenticating Dune file bytes is useful but does not prove their interpretation. The prior R7a requirement cannot be deferred by this comment.

5. **Gap reconstruction is not proved.** The report has 36,202 gaps: one generic lexical gap per site and four fixed follow-ups. `validate_foundation.py:98-104` checks count, unique IDs, the first 36,198 site IDs and a weak nonempty-owner condition. It does not derive the reasons, matching host ownership or required follow-ups. A coherent mutant changed a lexical gap's owner to `not/a/source/host.ml`, changed its reason and matching resolution reason, and replaced both Dune and both R7b/R7c follow-ups with four arbitrary records. It passed, exit 0. Thus even explicit later-stage deferral is not protected by the checker.

6. **The 32 retained refusals do not prove coherent mutation resistance.** `red_tests.py` changes only the report, writes it to a nondefault temporary path, and keeps the baseline evidence hash. `validate_foundation.py:15-18` rejects that mismatch before structural checking. Thirty cases take this route; the two stage/status cases are rejected even earlier. The retained result records contain names and exit codes, with no per-case diagnostic or command evidence. A reproduced form mutant on a nondefault path returned `FAIL: evidence hash report` in 0.496 seconds; the coherently hashed form mutant at the normal report path passed. The five tiny “TDD” fixtures only check that the parser produced JSON, applications and pattern counts (`tdd_red_tests.py:4-11`); they do not assert lexical outcomes or declaration coverage.

7. **Immutable verification is repaired, but full report reproduction is not demonstrated.** `Makefile:20-21` gives `verify` no generation prerequisites. In a scratch copy, a coherently hashed invalid application total caused `make -j1 verify` to return 2, with checker diagnostic `FAIL: exact counts`; the report hash stayed unchanged. This fixes the R7a2 regeneration failure. However, `reproduce_foundation.py:4-9` reruns the analyzer on two Git archives and compares archive/inventory hashes, then records the already-existing foundation report hash. It does not regenerate and compare two foundation reports. This is narrower evidence than full package reproduction.

Independent bounded checks:

| Candidate/check | Exit | Seconds | Result |
|---|---:|---:|---|
| Frozen original `make verify` | 0 | Not separately recorded | Baseline passes |
| Scratch direct baseline | 0 | 5.452 | Positive control passes |
| Coherent invented callee/span and deleted arguments | 0 | 6.262 | False acceptance |
| Coherent invented signature name/span | 0 | 6.551 | False acceptance |
| Coherent invented module name/span | 0 | 7.297 | False acceptance |
| False gap owner/reason and arbitrary replacement follow-ups | 0 | 6.239 | False acceptance |
| Negative form count and omitted form categories | 0 | 6.073 | False acceptance |
| Invalid total through immutable Make verifier | 2 | 6.371 | Correct refusal; report unchanged |
| Nondefault report with stale baseline evidence hash | 1 | 0.496 | Hash refusal before structural checks |

The original command was run from the frozen package:

```sh
timeout --kill-after=5s 45 make -j1 verify REPO=/Users/angerman/Projects/zw3rk/cabol
```

The independent attack driver returned 0 after recording the table above; that driver exit is not an acceptance assertion:

```sh
timeout --kill-after=5s 120 python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a3-acceptance-dz34kto5/run_checks.py
```

Each checker subprocess had a 40-second bound. Exact commands, working directories, elapsed times, stdout, stderr, report hashes and unchanged-report checks are in `results.json`. Coherent mutant reports, inventories and hash evidence are retained as compressed files beside the driver. The original package was not edited; the scratch copy used its archived source through a read-only-by-use symlink.

Five tiny source fixtures were each passed to both `build/analyzer ROOT FILE` and `build/independent_inventory ROOT FILE`, with five-second subprocess bounds. All ten processes returned 0. `tiny-results.json` retains their exact source strings, commands and complete outputs. Results: polymorphic-variant binders 2/2; loop binders 4/4; alias binders 2/3; local-module declarations 0/0; nested signature declarations 3/3. These controls require no frontend compilation or Dune build.

The full frontend, full repository gate, 32-case supplied mutation runner and archive reproduction were not rerun. They are unnecessary for this rejection: the small coherent probes directly demonstrate false acceptance, and the reproduction script's scope is explicit. The smallest useful next check belongs to the replacement foundation: exact source-derived records and compiler-controlled lexical expectations, followed by the same coherent refusals against immutable verification.

Frozen SHA-256 identities, unchanged after review:

| File | SHA-256 |
|---|---|
| `Makefile` | `52610d2618f8655417eecb915b3bcc5fd24e096a6c1fea3a3323ac608083bbf9` |
| `analyzer.ml` | `a92513d5d63bae86725649e66a0647cbd931bff4d17fcd227cc3f574512d5039` |
| `independent_inventory.ml` | `af2f081e527c9c0dbefb33d113d85f472ad63e9610ccaf2b7d7fa933831dab05` |
| `foundation_analyzer.py` | `9313864262aa45174f69086ea2fb17db2d3d82b08d3db9c9388a4209dc6cc122` |
| `validate_foundation.py` | `3059022ac96d42401e8f7c45ed88bd1ce9b67a5e54e271307d5f4073c3a869a5` |
| `scope.json` | `e210f8480b9a4a1c676a3dd3f9403aff2782dd5a830636feb207854550a7dd45` |
| `out/foundation.json` | `c5c86e9ad84069514479f570b7e37f5aa81d6f137dda7d736f914a8a6af3bd8a` |
| `out/inventory.lines` | `b4c9c1348214549bd8f5a027dac962887b2c04a0c34afc4bb9ab311c91a7356a` |
| `out/dune-ownership.json` | `65aac48df15a13a9434cd41852e8dd5add4af4890a0b461720f606c786da0e43` |
| `out/hashes-counts-opens.json` | `606a5c214ed94d8f0d97b347bfe645657aa26d9643cb415d5aba97a4cc4e70ee` |

`candidate-hashes-before.json` and `candidate-hashes-after.json` are identical across all 200 candidate files, including source and executables. `immutability.json` records that result and the unchanged protected migration-ledger SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Existing ledger dirt was preserved. Only this review report is authorized for the controller commit.

Residual boundary: R7a still needs exact binder/declaration/scope identities, source-order lexical semantics, Dune/interface/member evidence, independent checking of every emitted fact and obligation, coherent refusal evidence, and sealed full-report reproduction. The accepted replacement certificate must receive its own immutable review before a CardaLog adapter relies on it. R7b source/value/call provenance and R7c assertions, outcomes, products and Stage-0 migration closure remain separate later work. This review accepts none of those later stages and changes no migration status.

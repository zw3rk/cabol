REJECT.

CardaLog R7a4 repairs several R7a3 inventory defects, but it still certifies false lexical resolutions and false Dune ownership. Its checker also accepts forged embedded host evidence and does not verify the retained hash evidence. The source and lexical foundation is not accepted. R7b value/call provenance and R7c assertion/product closure remain valid explicit deferrals; this rejection concerns R7a requirements.

Candidate: `/tmp/cardalog-stage0-r7a3.rPMZ2o`. Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`. The submitted `out/foundation.json` SHA-256 is exactly `13c9d82c11da977d4fbe55c5db9d532b4cae06a82d7c468cf2643e8e13466aa2`. All 15 entries in `out/hashes-counts-opens.json` matched the files before testing. The preceding R7a3 review has SHA-256 `962319b947cee75dca1f4a4c3789964e79c4fd69d0d1da3f9ea2b3f1fb1f7f88`.

Independent evidence is retained under `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a4-review-o5qfvpn_`. The candidate was read only. Mutations, compiler controls and rebuilds ran in separate review directories. The active goal, Stage-0 work orders, R7a3 rejection and shared host-evidence design were read. The active work order requires R7a4 to consume an accepted shared source/lexical certificate. This package still uses its own local walkers and resolver; it supplies no accepted shared certificate or versioned adapter.

**Verified repairs.** The original frozen `make -j1 verify` returned 0. The source denominator is 171 rows and 124 OCaml hosts. The checked walker totals are 36,198 applications, 42,402 pattern occurrences, 22,925 value-binder occurrence records, 315 module records, 414 selected signature records and 15,648 selected forms. These totals describe the emitted views; they do not prove exhaustive logical declarations or lexical visibility.

Both walkers now count three binders for `let f n = for i=0 to n do ignore i done`, three for `let f (x as y) = x + y`, and two for the polymorphic-variant control. Both emit the actual local module for `let module M = ...`. The fixed binder subtraction and fabricated `src/cardalog/functor-results` rows have been removed. There is no longer an all-unresolved result: the report marks 11,120 applications resolved and 25,078 unresolved. The former static-site, declaration-view, form-map and report-gap comparison holes have received real structural checks. The remaining findings below prevent acceptance.

1. **The resolver produces false declaration identities, including in the frozen corpus.** `foundation_analyzer.py:6-12` selects the last earlier value-binder spelling anywhere in the host. It has no lexical environment or binding-owner scope. `validate_foundation.py:102-109` repeats that algorithm, so agreement with this checker does not establish resolution correctness.

   An independent compiler-libs inspection collected function parameter scopes and compared them with the submitted resolved links. It found **199 applications linked to parameters outside the parameter's owning function**, across 16 hosts. This is a concrete lower bound, not an estimate of every wrong resolution. For example, `src/cardalog/bounded_auth_plan.ml:307` calls `declarations checked`. The report links it to the `declarations` parameter of `declaration_for` at line 169, bytes 5354–5366, whose function span ends at byte 5523. The call begins at byte 12198. The actual top-level `declarations` function is at line 144. `invalid-parameter-resolutions.json`, `parameter-scopes.tsv` and `parameter_scopes.ml` retain the complete inspection and all 199 witnesses.

   Tiny source controls independently reproduce the same defect. The executable controls compile and print `1`; the submitted resolver chooses the wrong declaration in each case below. `tiny-results.json` records source bytes, both walker outputs, resolver results, compiler commands and execution results.

   | Control | Correct declaration | Submitted declaration |
   |---|---|---|
   | Nonrecursive `let f = f 0` after an earlier function `f` | Earlier `f`, byte 4 | New `f`, byte 20, which is not in scope in its RHS |
   | Call after a helper containing `let f ... in ...` | Outer `f`, byte 4 | Helper-local `f`, byte 31 |
   | `None -> use 0` after sibling `Some use -> ...` | Outer `use`, byte 4 | Sibling pattern `use`, byte 46 |
   | Call to `i` after a completed `for i = ...` | Outer function `i`, byte 4 | Loop variable `i`, byte 26 |
   | Later `open A` and local `A.(f 0)` | `A.f`, byte 22 | Earlier unqualified `f`, byte 38 |

   Even `module A = struct let f x=x+1 end; ... A.f 0` remains unresolved with `module member requires interface declaration`. All qualified callees take that branch regardless of available local declarations. Resolving names, aliases, opens, includes, namespaces and interface members is R7a work, not the deferred R7b value analysis.

2. **The Dune certificate authenticates bytes but misinterprets them.** `dune_ownership.py:6-28` and `validate_foundation.py:7-28` use the same scanner. It does not recognize Dune's `;` line comments. The actual `src/cardalog/dune` has a library and an executable. The certificate emits five stanzas: it additionally turns `(Gate 4 start)`, `(host tree)` and `(residual)` from comments into stanzas at bytes 30–44, 1152–1163 and 1174–1184. This is false submitted evidence, not merely a hypothetical parser edge case.

   `dune_ownership.py:35-39` assigns every interpreted stanza in a directory to every OCaml file there. Thus `cardalog_main.ml` receives all five source-directory stanza IDs, including the library and comment text, despite its explicit executable `(modules cardalog_main)`. `test_cardalog.ml` receives all 60 interpreted test-directory stanza IDs. Parsed `modules` fields never select ownership. Public names, wrapping, private modules, interfaces, dependencies, compiler flags and generated/copied/installed contexts are not reconstructed. The library explicitly has three `private_modules`; that distinction is absent from the certificate. `dune-inspection.json` retains exact submitted stanzas and source text.

   The report still carries two fixed, generic installed-client R7a gaps. It has neither the actual client compilation contexts required by the work order nor a source-derived support closure. These are unresolved R7a obligations.

3. **Declaration traversal and binding identity remain incomplete.** The repaired loop, alias and local-module cases do not establish a complete declaration census. Additional small controls produce the following counts:

   | Source control | Producer | Independent walker | Required observation |
   |---|---:|---:|---|
   | `module Outer = struct module Inner = ... end` | 3 modules | 2 modules | Two source module declarations |
   | Recursive structure modules `A` and `B` | 4 modules | 2 modules | Two source module declarations |
   | `.mli` `module type S = sig val f : int -> int end` | 0 signature rows | 0 signature rows | Inner value `f` and module-type identity must exist |
   | Structure module constrained by `sig val f ... end` | 0 signature rows | 0 signature rows | The actual signature value declaration must exist |
   | Recursive signature modules `A` and `B`, each with one value | 2 signature rows | 2 signature rows | Both module and both nested value declarations |
   | Functor `F (X : sig val f ... end)` | 1 module, 0 signature rows | 1 module, 0 signature rows | Named parameter `X` and its signature must also exist |
   | First-class module pattern `(module M : Map.OrderedType)` | 0 modules | 0 modules | Module binding `M` must exist |

   `analyzer.ml:57-59` manually collects module declarations and also invokes default traversal, duplicating nested and recursive modules. Both signature walkers recurse through only selected direct signature cases; they skip module types, recursive member signatures and structure-contained signatures. The independent implementation shares these omissions.

   Binder rows contain only name and byte range, then a value namespace and hash. They have no owner, logical binding, scope, environment or structural occurrence path. An or-pattern control emits both `x` occurrences, but there is no logical binding joining them. Pattern records and most syntax/form records are absent: patterns are a scalar count, and forms are a selected count map. Opens/includes likewise lack the records required to prove visibility. These omissions directly prevent the required source-order resolver and cannot be repaired by matching display totals.

4. **The checker leaves submitted evidence unchecked.** Static-site fields are now compared with independently parsed application records, including callee bytes/span and argument labels/spans/text. That is a real repair. However, `validate_foundation.py:93` checks only the length of each embedded host's application array. The separately loaded `--inventory` is parsed and then never used. Host `opens`, `includes`, `fors` and `vars` are also not authenticated by the host-field comparison.

   A serial, coherently rehashed mutant replaced an embedded host callee with `invented_callee`, changed its callee span to `[0,1]`, deleted its arguments and set those four host counters to `-1`. The same changes were made in `out/inventory.lines`; the top-level static sites remained intact. Verification returned 0. These are false facts inside the accepted report, not a stale-hash shortcut. A separate mutant deleted all `out/dune-ownership.json.gaps` records and also returned 0; the report's duplicate gap view remained present, so this proves an unchecked sidecar view rather than deletion of every top-level obligation.

   More seriously, the R7a4 checker never reads `out/hashes-counts-opens.json`. Replacing it with an invented pin, a zero report hash and empty counts still lets **`make -j1 verify` return 0**. The target claims to verify supplied evidence but does not bind its retained code/report/reproduction identities or receipts. The review's initial external hash check does not repair the verifier.

5. **Exact report-gap comparison is improved, but obligation reconstruction is still incomplete.** `validate_foundation.py:120-124` now rejects changed report gap owners/reasons and deleted fixed follow-ups. It reconstructs the generator's exact list, rather than merely counting it. However, both sides emit one lexical gap for every application, including all 11,120 applications marked resolved; those records say `prior value declaration`. They do not identify the 199 proved invalid parameter links, missing signature/module declarations, false stanza ownership or unavailable compilation contexts. The two generic client gaps and two R7b/R7c follow-ups are fixed constants. Equality of this list is not independent enumeration of the required obligations.

6. **The report bytes can be deterministic without the package being a complete reproducible gate.** The retained `determinism_r7a4.py` runs only the report generator twice over the existing inventory. `reproduce_foundation.py` independently regenerates archive/inventory bytes, but reads the already-existing report hash. Neither retained receipt alone proves a clean full-package rebuild. The independent clean-generation attempt is recorded below as inconclusive because it overlapped another inventory run. The following bootstrap finding comes from code inspection, not a claimed successful or failed clean gate execution. `Makefile:17-19` runs `artifact_evidence.py` before the attack/reproduction targets; that script requires their pre-existing output files. No Make target invokes `determinism_r7a4.py`. A clean supported `check` path therefore still needs its evidence-generation dependency order repaired.

**Verification and bounds.** No frontend, repository, Dune, Lean or Blaster build was run. Only standalone compiler-libs tools and tiny fixtures were compiled. Original-package verification used:

```sh
timeout --kill-after=5s 45 make -j1 verify REPO=/Users/angerman/Projects/zw3rk/cabol
```

It returned 0 in 12.267 seconds. The exact source-controlled tiny commands and outputs are in `tiny-results.json` and `extra-tiny-results.json`; each walker/compiler/executable subprocess had a five-second bound. The separate parameter-scope tool had a 30-second compilation bound and a ten-second inventory bound. It checks only the cited parameter-scope property, not a replacement full resolver.

Review test scheduling initially overlapped the attack and rebuild paths. Those outputs are retained under `contended/` with an explicit inconclusive status; no timing or reproducibility claim is taken from them. A later PasCard checker overlapped the first four cases of the first serial rerun. Those four timings are also excluded. The controller then granted a clear shared build lease. The remaining verifier cases and subsequent checks ran serially under that lease. No semantic assertion or timeout was weakened for scheduling.

The serial drivers use 45-second per-check subprocess limits. They update report/inventory/Dune hashes together, retain compressed mutants and record exact commands, cwd, stdout/stderr, elapsed time and before/after hashes. `baseline.json`, `attack-results.json` and `supplemental-attack-results.json` are the command records. The independently proved refusals and acceptances are listed in the final check table below.

| Independent check | Exit | Seconds | Result |
|---|---:|---:|---|
| Frozen original `make -j1 verify` | 0 | 12.267 | Positive control |
| Coherent invented static callee | 1 | 11.523 | Correct refusal: `static site field` |
| Coherent false callee span | 1 | 7.892 | Correct refusal: `static site field` |
| Coherent deleted application arguments | 1 | 7.423 | Correct refusal: `static site arguments` |
| False report gap owner/reason | 1 | 9.953 | Correct refusal: `gap reconstruction` |
| Deleted report follow-ups | 1 | 9.268 | Correct refusal: `gap reconstruction` |
| False embedded host/inventory applications and counters | 0 | 15.302 | False acceptance |
| Deleted Dune-sidecar gap records | 0 | 11.464 | False acceptance of an inconsistent sidecar |
| Forged retained hash evidence through `make verify` | 0 | 14.292 | False acceptance |
| Invalid total through immutable `make verify` | 2 | 14.162 | Correct refusal; all four evidence inputs unchanged |

The completed serial driver commands were:

```sh
timeout --kill-after=5s 420 python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a4-review-o5qfvpn_/run_serial_attacks.py
timeout --kill-after=5s 270 python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a4-review-o5qfvpn_/run_supplemental_serial.py
```

Both drivers returned 0 after recording their observations; their exit status is not package acceptance. Only the last four cases of the first driver enter this table. Its first four cases are excluded because of the PasCard overlap. The second driver completed all five refusals after the shared lease cleared.

The earlier `rebuild_twice.py` attempt started from directories containing only source scripts and the Makefile, rebuilt both standalone OCaml tools, reconstructed the source/inventory/Dune data, generated reports and ran verification. It reported matching bytes, but it overlapped `run_attacks.py`. Its commands, outputs and reports are preserved under `contended/`; **that reproduction result remains inconclusive**. No clean-reproduction acceptance is claimed. The controller directed the reviewer to stop adding probes and finalize from the already sufficient rejection evidence. The prepared `rebuild_serial_twice.py` was not run. The smallest remaining reproduction check is two fresh, serial generation/sealing runs after the R7a defects and evidence dependency order are repaired.

The supplied five-case mutation runner and broad `make check` were not rerun. Their source and retained results were inspected. The supplied tiny TDD runner only records successful parsing, application counts and pattern counts; it does not assert the required lexical/declaration identities. The fresh semantic controls above directly expose those missing assertions.

**Immutable verification.** `verify` still has no generation prerequisites. The serial invalid-count mutant made `make -j1 verify` return 2 with `FAIL: exact counts`. Its report, inventory, Dune and hash-evidence files stayed byte-for-byte unchanged. This R7a3 repair remains valid. It is distinct from the unchecked evidence described above.

**Frozen hashes and preservation.** The installed compiler used for the controls was OCaml 5.3.0. `candidate-hashes-before.json` and `candidate-hashes-after.json` match for all 215 candidate files, including archived source and prebuilt executables. Important SHA-256 identities are:

| File | SHA-256 |
|---|---|
| `Makefile` | `65b869dc86e8e48564adc4b6fd90494ed65502304b1dceb90fe96f5848e5bc90` |
| `analyzer.ml` | `ebc913761d01ae178dbc1a2e4970d5a65a43297cc0ff9f7b939e039a48b68a0e` |
| `independent_inventory.ml` | `6afe0a24ad0a4874f6bb95024c2ac8911ac7a6362a3d301af52c1553f567d5eb` |
| `foundation_analyzer.py` | `5afab9e2fcaa3169bfaa41ccce6a67e03dfd22f5f88de1b771126105fcef93a0` |
| `validate_foundation.py` | `92fd0f2fab1841ff5638e5b558223ec4959f45317c67a9e985bcd133d7f5378e` |
| `dune_ownership.py` | `9dbc760edc894b43b03786eb15a8c691127b5c4746c3194abb058b68560d51c3` |
| `out/foundation.json` | `13c9d82c11da977d4fbe55c5db9d532b4cae06a82d7c468cf2643e8e13466aa2` |
| `out/inventory.lines` | `24587983125bdd5bde01db37b713445d313496c284d470bae4e911c4b6918040` |
| `out/dune-ownership.json` | `1976749cddd469408c9fe5376a3e3658ba85aba8a5ded1a7aaa9ddb8cd90ff90` |
| `out/hashes-counts-opens.json` | `cac0eaa32cd956a7584abe93d3d213c08e8f06bea4a10801ef6dd4eda2973188` |

`immutability.json` also confirms the protected migration ledger remained byte-for-byte unchanged at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Its pre-existing Git modification was preserved. Only this review report is included in the review commit.

Residual obligations: use the accepted shared host-evidence certificate and a versioned CardaLog adapter as ordered; supply complete source/declaration records, persistent source-order environments, actual module/interface exports and correct Dune/client contexts; independently reconstruct every submitted view and required obligation; add compiler-controlled identity assertions and coherent mutation refusals; and repair clean evidence generation/sealing. Re-review the resulting immutable package before R7b. R7b source/value/call provenance and R7c assertion, outcome, product and migration closure remain separate required work. This review accepts none of those later stages, changes no migration status and authorizes no push or deployment.

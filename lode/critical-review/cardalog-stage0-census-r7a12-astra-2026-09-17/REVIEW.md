REJECT.

R7a12 repairs the named R7a11 subtraction, empty-selector, unknown-symbol/include and reproduction-lineage failures. Metadata separation and the frozen source snapshot still authenticate. The Dune evidence remains unsound: valid variable templates silently produce incorrect ownership; module matching erases meaningful case and accepts nonexistent selectors; duplicate fields and invalid comment syntax are silently accepted. The independent comparison accepts these incorrect producer records. Shared C–F acceptance and clean double reproduction also remain unavailable. This does not authorize R7b or Stage 0 closure.

Reviewed immutable candidate: `/tmp/cardalog-stage0-r7a5-work` at `7767e85783e1b1255b79e0edcc8041267faf06ff`, based on R7a11 `4b32fa9b6d9e063747afaa1a8943728094f654cd`. The range contains red controls `c9b44d5`, correction `84f52b1`, stale marker `1344df7`, regeneration seal `0933f6d` and receipt binding `7767e85`. Source census authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller preflight: `integration/four-language-completion-20260908` at `51771c70e2263dcf73cefe31a71893742b0b136f`, with pre-existing migration-ledger dirt.

Authority: applicable agent instructions; the locked five-language goal and its Stage 0 rules; `STAGE0-WORK-ORDERS.md`; the Phase 8 CardaLog lock; the shared OCaml host-evidence foundation design review of 2026-09-15; and the complete R7a11 Astra review of 2026-09-17. No applicable `CONTEXT.md` was found. This report changes no language syntax, migration disposition, ownership rule or R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a12-astra-review.xsvcg75s` (`$E` below). It includes exact tiny sources, bounded drivers and command logs, source-derived producer/checker records, compiler and installed-Dune observations, artifact/lineage audits and preservation hashes. Previous review drivers were adapted to this candidate; new Dune controls test the findings independently.

**1. P1 — Unsupported Dune templates silently become false ownership facts.**

With physical `good.ml`, `main.ml` and `unrelated.ml`, installed Dune 3.18.2 and both candidate paths disagree:

| Selector field | Installed Dune result | Producer and checker result |
|---|---|---|
| `(modules %{env:CARDALOG_REVIEW_UNSET=good})` | Own `good.ml` | Own nothing |
| `(modules "%{env:CARDALOG_REVIEW_UNSET=good}")` | Own `good.ml` | Own nothing |
| `(modules :standard \ %{env:CARDALOG_REVIEW_UNSET=main})` | Own `good.ml`, `unrelated.ml` | Own all three |

Each installed-Dune command exits 0. These are actual `dune describe workspace` results from isolated tiny projects, not an inference from successful formatting. The repeat controls explicitly remove the named environment variable before invoking Dune. The literal `(modules "good")` positive selects the correct owner in all three paths.

`dune_parse.py:128-138` and `dune_checker.py:157-168` turn both quoted and unquoted templates into ordinary literal atoms. Neither expands them nor emits a context obligation or unsupported-syntax error. The actual `dune_ownership.py` source-reading statements produce the wrong records. The actual Dune reconstruction/comparison block extracted from `validate_foundation.py` accepts them. Changing the first record to the correct `good.ml` owner makes that comparison reject with `dune ownership`.

This violates the foundation authority's explicit requirement to authenticate variable/context inputs or reject unsupported variables. It also shows why rejecting `:unknown` and `:include` alone does not close the admitted grammar. Dune distinguishes templates from plain atoms before ordered-set evaluation. Its pinned [unexpanded ordered-set decoder](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/ordered_set_lang.ml#L229) and [module-field evaluator](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/modules_field_evaluator.ml#L36) retain and expand those inputs.

Correction: recognize template tokens in both paths and either authenticate their expansion context or fail explicitly before emitting ownership. Add exact positive and negative record tests for unquoted, quoted, subtraction and private-module positions. Ordinary quoted module names must remain legal. Do not turn unsupported expansion into an empty owner set.

Evidence: `dune-cli-controls.json`, `extra-dune-controls.json`, their exact command logs and source directories. This is a bounded source/comparison witness, not a full-certificate mutation qualification.

**2. P2 — Module identity and selector existence are not checked.**

Using only physical `fooBar.ml` and `main.ml` avoids any case-sensitive-filesystem assumption:

| Field | Installed Dune 3.18.2 | Both candidate paths |
|---|---|---|
| `(modules fooBar)` | Exit 0, owns `fooBar.ml` | Correct |
| `(modules FooBar)` | Exit 0, owns `fooBar.ml` | Correct |
| `(modules foobar)` | Exit 1: `Module Foobar doesn't exist.` | Own `fooBar.ml` |
| `(modules :standard \ foobar)` | Exit 1: nonexistent excluded module | Exclude `fooBar.ml` |
| `(modules fooBar main) (private_modules foobar)` | Exit 1: nonexistent private module | Mark `fooBar.ml` private |

`_matches` lowercases every character, at `dune_parse.py:173` and `dune_checker.py:215`; the callers also lowercase the physical name. The meaningful inner `B` disappears. Normalizing a module's initial letter does not authorize folding its remaining letters.

The problem also occurs without mixed case: `(modules missing)` and `(modules :standard \ missing)` are accepted as empty/all-module selections, although Dune rejects the missing selector. A quoted `":unknown"` is correctly no longer a colon operator, but its nonexistent module still needs validation; the candidate accepts that exclusion too. All these emitted records pass the actual comparison block.

Correction: reconstruct exact module identities from the supplied physical/support context and validate every referenced module before set evaluation, including subtraction and private fields. Report missing support as an explicit obligation or refusal. Preserve the initial-letter positive pair and reject internal-case mismatches. Evidence: `extra-dune-controls.json` and `dune-cli-controls.json`.

The earlier exploratory cases listing both `fooBar.ml` and `foobar.ml` are excluded as physical-closure witnesses: this host's filesystem aliases those paths. The single-file controls above independently establish the defect.

**3. P2 — Invalid selector fields and lexical input still receive accepted evidence.**

The following complete stanzas are refused by installed Dune, but both candidate paths emit ownership and the actual comparison accepts it:

```lisp
(library (name x) (modules good) (modules main))
(library (name x) (modules good main)
  (private_modules good) (private_modules main))
```

Dune exits 1 because the field occurs more than once. The candidate's `_field` and `_field_expr` select the first match (`dune_parse.py:164-168,188-195`; `dune_checker.py:197-201,244-251`). Thus duplicate-field order changes accepted evidence instead of causing refusal. Reordering distinct fields remains a valid passing control.

Both comment scanners also erase OCaml-style `(* ignored *)` before a valid library stanza. Dune treats that as an invalid stanza and exits 1 with `Unknown constructor *`; the candidate emits and accepts the library owner. Semicolon-comment and quoted-action controls still pass. These findings concern existing code exposed by the expanded review, not newly introduced R7a12 regressions.

Correction: reject duplicate singleton selector fields and syntax outside the admitted Dune lexical/stanza subset. Use actual Dune parsing controls as well as formatting; formatting alone does not validate stanzas or module existence. Evidence: `dune-cli-controls.json`, `extra-dune-controls.json`, exact sources and stderr.

**4. The named R7a11 corrections pass, with a distinct set-algebra checker.**

The producer recursively parses each subtraction's remaining expression; the checker partitions unions and folds from the right. Their evaluators also differ: recursive membership versus an iterative postfix machine. This closes the named copied set-algebra finding. The small shared-shaped field helpers and near-identical quoted decoder do not establish independent lexical correctness; findings 1–3 show the remaining common assumptions.

The observed right association agrees with the pinned [Dune 3.18.2 parser/evaluator](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/ordered_set_lang.ml#L83). Exact controls now pass for:

- `:standard \ main \ main` selecting all physical modules, and `good \ good \ good` selecting `good`;
- repeated private subtraction retaining `good` as private;
- explicit left/right nesting, nested union/difference and subtraction of `:standard`;
- absent, empty and nested-empty selectors, union with empty sets, and empty left/right subtraction operands;
- `private_modules :standard` selecting no private modules and distinct-field order independence;
- decimal/hexadecimal quoted escapes and newline/CRLF continuation;
- explicit refusal of unquoted unknown colon symbols and `:include`, and the required quoted first element in nested lists.

The retained R7a9 empty-modules positive now passes. R7a7, R7a8, R7a9, R7a10, R7a11 and R7a12 focused scripts all exit 0 from isolated copies; `make -j1 r7a12-focused` also exits 0 in the candidate. No existing test was changed for this review.

The actual checker comparison accepts correct source-derived records and rejects owner deletion, deletion of the whole owner table, private-bit changes, invented ownership, changed stanza spans/hashes and gap deletion. Corrected repeated-subtraction records have paired ownership/private alterations that are refused. Thus exact comparison is active; it cannot compensate for a shared incorrect interpretation.

Evidence: `actual-dune-comparisons.json`, `dune-semantic-independence.json`, `extra-dune-controls.json`, `extended-commands.json`. The include-with-existing-file trial encounters an installed-Dune dependency cycle; it supports no claim of successful include evaluation. Candidate include refusal is explicit in all tested positions.

**5. Metadata separation and frozen snapshot authentication pass.**

Both unchanged OCaml walkers stop ordinary traversal at attribute payloads while retaining the separate metadata prepass. Eleven compiler-valid metadata controls exclude payload-only modules, local modules, types, constructors, record labels, classes, methods, binders, loops, opens, includes and applications from ordinary evidence. The walkers agree on exact rows and counters. Paired ordinary sources retain the corresponding declarations and executable constructs. The compiler rejects an attribute-only value reference with exit 2 and accepts its ordinary counterpart with exit 0.

The baseline 27 compiler fixtures and 52 valid sources from the 55-input extended driver compile. Two extended cases are intentional scope negatives. The remaining `[@@@foo: sig ...]` trial is invalid OCaml and is excluded; a separate valid module-type payload control passes. The independent compiler-libs label callback finds all 21 labels in pinned `src/cardalog/fact_catalog.mli`.

Independent selection from the pinned Git tree yields exactly 171 paths. Every source payload matches its Git object, mode, SHA-256 and length. The report scope and enriched hosts match. Both inventories have the same ordered 124 hosts and agree on every compared evidence field. Recomputed retained records are:

| Record | Count |
|---|---:|
| Physical rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Binders | 22,925 |
| Patterns | 42,402 |
| Forms | 15,648 |
| Modules | 315 |
| Signature/declaration rows | 2,903 |

All declaration/module/binder projections and unique IDs match. All 36,198 static sites match source-sliced argument bytes, callee fields, IDs and declared `needs_context` states. The frozen Dune sidecar matches reconstruction for two files and 124 ownership entries. These checks authenticate retained projections; they do not prove complete lexical or build-context support.

Every one of the seal's 17 file digests matches. Fresh standalone compiler-libs builds in scratch reproduce both tracked binaries byte-for-byte. Source report, inventories, Dune sidecar and binaries remain byte-identical to R7a11; the seal binds the changed tools.

| Artifact | SHA-256 |
|---|---|
| `dune_parse.py` | `bb793996a49fa9088ef3791b0490ee341c4b14fa317d14dc70e650b810a3cb5c` |
| `dune_checker.py` | `9886148c81092c7541f4969e274c729c58aa4deead52dd053ce2a76362d52ec1` |
| `build/analyzer` | `0699448f81b0f242857987e284686df8073c9a1a79c29d10bead77e63f68e930` |
| `build/independent_inventory` | `7e97aba509e51af686d01945ec2c9a6f22cecba1db4802b1f4d5b36b5c3b1c41` |
| `out/foundation.json` | `f984d31361746e08a13ae26fafb01f79156b40b03507607cece7128d9764cecb` |
| `out/inventory.lines` | `527e6bfae36818288440051e7afe1929698b38803758d0510a0f21210446d9e2` |
| `out/independent.lines` | `ba8845bb3d58554e3734e98215272f5423fc054a7837da523d52d6ccfe4ee58b` |
| `out/dune-ownership.json` | `e871cab0e4498e6d0bb9776178efb247bce1f9e2c0c74d461614cb90b1b439cb` |
| `out/hashes-counts-opens.json` | `f13ee544042f3b69f73c155db0ec1734780ff7fcce314d9891952ff3931a32c8` |
| `out/r7a7-receipt.json` | `69ed2b539604f32d6d021b9b46be6ba75b1771691c54f105ae439bff0883d6a3` |
| `out/reproducibility.json` | `51f726e851b7afe26c0830b1aa271aa9aa8a51511071fed179de46b13d9fb9b2` |

Evidence: `metadata-audit.json`, `tiny-walkers.json`, `new-declarations.json`, `pinned-inline-labels.json`, `frozen-audit.json`, `binary-audit.json`, `canonical-views.json`, `static-sites-audit.json`, `frozen-dune-audit.json`, `closing-audit.json`.

**6. Receipt lineage is current; refusal and C–F boundaries remain explicit.**

The receipt binds exact existing ancestor objects `base_commit=4b32fa9`, `red_commit=c9b44d5` and `green_commit=84f52b1`. All seven artifact digests match. The separate reproduction record now points to `1344df774bcf2d689e6003fd3d6ac066d8768d7b`, the ancestor immediately before regeneration, and binds report, both inventories, Dune sidecar, seal and both binaries. The old data is explicitly historical. Its status remains `single-regeneration-validated-pending-double-reproduction`. This closes the stale-lineage finding without establishing two clean reproductions.

The receipt's single regeneration and full validator pass are recorded claims, not commands repeated by this review. No inference from unchanged bytes upgrades those claims to clean reproduction.

The actual validator CLI rejects missing report/scope/inventory/Dune inputs with exit 1. Read-boundary controls refuse missing/denied seal reads, changed tool bytes and denied tool reads before host reconstruction. Both walkers fail on missing source; Dune reconstruction propagates source read denial. A scratch adapter retains three separate applications. The retained adapter/source-order unit tests pass, and actual `make -j1 verify` with the scratch certificate and an unavailable source root fails with validator exit 1 / Make exit 2. `make -n verify` remains a read-only validator command.

Seven C–F targets run separately in both candidate and controller checkouts explicitly report unavailable and exit 2: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, `host-evidence-seal`. These executions reached placeholders, not heavy generation or mutation jobs. The report still says `blocked-on-shared-milestones-C-F`, with 36,198 lexical gaps, two installed-client context gaps and R7b/R7c follow-ups.

**7. Commands, limits and preservation.**

The following aggregate commands ran with `PYTHONDONTWRITEBYTECODE=1` and `python3 -B`, under `timeout --kill-after=5s <bound>`:

| Driver/command | Bound | Result |
|---|---:|---|
| `$E/review_controls.py` | 120 s | Exit 0; baseline, source and binary audits |
| `$E/new_controls.py` | 120 s | Exit 0; compiler/formatter observations retained |
| `$E/independent_controls.py` | 90 s | Exit 0; metadata, exact comparison, lineage and denial controls |
| `$E/finish_extended.py` | 180 s | Exit 0; all six focused scripts pass; C–F exits recorded separately |
| `$E/final_controls.py` | 60 s | Exit 0; counts, source slices, receipt hashes and preservation |
| `$E/dune_cli_controls.py` | 120 s | Exit 0; 46 bounded installed-Dune observations, including defects |
| `$E/extra_dune_controls.py` | 90 s | Exit 0; 14 additional Dune controls, exact mutations and ancestry checks |
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/<walker> <walker>.ml`, in scratch | 30 s each | Exit 0; matching binaries |
| `ocamlc -c <tiny-fixture>` and walker calls | 10 s each | Positives and intentional negatives described above |
| `dune describe workspace --root <tiny-source> --no-config --cache=disabled -j 1` | 10 s each | 60 retained controls plus one initial smoke; no compiler artifacts created |
| `dune format-dune-file` | 10 s each | 37 lexical controls; formatting is not the semantic oracle |
| Focused R7a7–R7a12 scripts, isolated copies | 60 s each | All exit 0 |
| `python3 -B r7a6_red_tests.py`; adapter/source-order unit tests | 30 s each | Both exit 0; 13 unit tests |
| `make -j1 r7a12-focused` | 60 s | Exit 0 |
| Seven separate C–F targets in both checkouts | 10 s each | All 14 exit 2, explicitly unavailable |
| `git diff --check 4b32fa9..7767e85` | 10 s | Exit 0 |

Aggregate observation-driver success does not mean candidate acceptance. Every defect above has retained source and command output. Tiny Dune descriptions used standalone scratch projects without repository dependencies; they created no OCaml compiler output. No Dune build, 124-host regeneration, successful full verifier rerun, broad mutation suite, clean double reproduction, frontend/corpus/integration gate, Lean or Blaster run occurred. Those checks remain under the controller lease.

All 271 candidate files outside `.git` retain identical before/after hashes. Candidate HEAD remains `7767e85783e1b1255b79e0edcc8041267faf06ff`, with clean status. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing modification was preserved. Only this report belongs in the review commit. No push occurred.

Next bounded correction: reject unsupported template expansion, preserve exact module-name case and validate selector existence, and refuse duplicate selector fields/invalid lexical input. Add the exact negative and ordinary-positive pairs above and retain all passing R7a9–R7a12 controls. Freeze and independently review the next immutable candidate. Accepted shared C–F evidence and two clean, identical reproductions remain required before the foundation checkpoint can pass.

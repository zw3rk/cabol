REJECT.

R7a11 closes the tested attribute leaks and the named R7a10 nested-set and quoted-escape cases. The pinned source snapshot, counts, current receipt digests and rebuilt binaries authenticate. The foundation checkpoint still fails: both Dune implementations evaluate repeated subtraction incorrectly, reject valid empty expressions, and accept unsupported symbols as ordinary selectors. Their new semantic core is copied, so the checker approves the producer's errors. The separate reproducibility record still claims current R7a10 lineage. Shared C–F acceptance and clean double reproduction remain unavailable.

Reviewed immutable candidate: `/tmp/cardalog-stage0-r7a5-work` at `4b32fa9b6d9e063747afaa1a8943728094f654cd`, based on R7a10 `0ee3bc105227fec1cd6c4163858e2315bb32690b`. The range contains red controls `3d92e30`, correction `c23b068`, stale-evidence marker `0d6b9dc`, regeneration seal `74fe653` and receipt binding `4b32fa9`. Source census authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller preflight: `integration/four-language-completion-20260908` at `6bf48a79a662779255f0211ec59ad5afef585f49`, with pre-existing migration-ledger dirt.

Authority: applicable agent instructions; the locked five-language goal's Stage 0 and ownership rules; `STAGE0-WORK-ORDERS.md`; the shared OCaml host-evidence foundation design review of 2026-09-15; and the complete R7a10 Astra review of 2026-09-17. No applicable `CONTEXT.md` was found on the reviewed paths. This review changes no locked syntax, migration disposition or R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a11-astra-review.kbazyykd` (`$E` below). It includes bounded drivers, exact tiny sources, compiler and walker results, actual producer/checker comparisons, the pinned Dune parser source, artifact/source audits and before/after hashes. Previous review drivers were adapted to the new immutable candidate; new controls establish the findings below.

**1. P1 — Repeated Dune subtraction gives wrong ownership and visibility.**

With physical `good.ml`, `main.ml` and `unrelated.ml`, the actual producer's source-reading and ownership statements produce these results. The actual verifier's Dune reconstruction/comparison block accepts every incorrect result:

| Field | Correct result | Both implementations produce |
|---|---|---|
| `(modules :standard \ main \ main)` | All three modules | `good`, `unrelated` |
| `(modules good \ good \ good)` | `good` | Empty set |
| `(modules good main) (private_modules good \ good \ good)` | `good` private, `main` public | Both public |

Dune 3.18.2 parses subtraction recursively on the remaining expression: `A \ B \ C` means `A \ (B \ C)`. The candidate instead splits the list and folds differences from the left at `dune_parse.py:127-149` and `dune_checker.py:156-178`. The interpretation is directly supported by the pinned [Dune parser and evaluator](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/ordered_set_lang.ml#L98). The retrieved source is retained as `dune-3.18.2-ordered_set_lang.ml`.

Correcting only the erroneous ownership/private rows makes the same verifier block reject each case with `dune ownership`. Thus the checker actively enforces the same wrong result. The ordinary quoted-module control accepts its true owner and rejects owner deletion, which confirms that the comparison seam is active. These are tiny source-bound comparisons, not full-certificate mutation qualification.

The explicitly right-nested `:standard \ ("main" \ "main")` correctly selects all three, while `(:standard \ main) \ main` correctly excludes `main`. These paired controls isolate the association error. All exact inputs pass installed Dune 3.18.2 formatting. Formatting proves lexical acceptance only; the semantic expectation comes from the version-pinned parser/evaluator, not from an unperformed build.

The required independent strategy is also absent. `_ordered_expr`, `_matches`, `_decode_quoted` and `private_module` are AST-identical between producer and checker. Their files do not import each other, but copying the semantic algorithm repeats its failures. The foundation authority requires different reconstruction strategies. Evidence: `actual-dune-comparisons.json`, `dune-semantic-independence.json`, `new-dune.json` and `independent_controls.py`.

Correction: implement the exact admitted ordered-set grammar, including right association, and independently reconstruct selection and privacy. Add the three exact cases above with expected records, alongside both explicit parenthesizations. Preserve the already passing union, nested subtraction and private-standard controls.

**2. P2 — Empty ordered sets regress; unsupported syntax is silently accepted.**

Both parsers now raise `ValueError('invalid Dune difference operator')` for valid empty cases:

```lisp
(library (name x) (modules))
(library (name x) (modules ()))
(library (name x) (modules () good))
(library (name x) (private_modules))
(library (name x) (modules good \))
(library (name x) (modules \ good))
```

An empty union is a valid set. Dune's parser permits empty left/right operands; the candidate's unconditional `if not pieces[-1]` and its nonempty-left check reject them. Installed formatting accepts all six. Most directly, the retained `python3 -B r7a9_red_tests.py` now exits 1 on its existing `(modules)` positive at line 104. The new R7a11 focused script passes because it does not cover this prior positive. Do not change that test to accept the regression. Evidence: `extended-commands.json`, `new-dune.json` and the retained failing traceback.

Conversely, both implementations accept these unsupported forms and select every physical module:

```lisp
(modules :standard \ :unknown)
(modules :standard \ (:include modules.sexp))
```

The actual comparison block accepts those generated records. Dune's pinned grammar rejects undefined colon symbols. Its unexpanded decoder represents `:include` as an explicit include node, and module evaluation expands it before evaluating selection. The scratch source has no `modules.sexp`, yet the candidate neither reads that dependency nor reports an obligation: it treats the directive and filename as ordinary module atoms. See the [pinned grammar](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/ordered_set_lang.ml#L65), [include-capable decoder](https://github.com/ocaml/dune/blob/3.18.2/src/dune_lang/ordered_set_lang.ml#L244) and [module evaluator](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/modules_field_evaluator.ml#L36). The authority requires unsupported constructs and unavailable support inputs to fail explicitly.

Correction: distinguish empty sets from malformed syntax, preserve the established empty-selector positive, and reject unknown operators/symbols rather than interpreting them as harmless module names. Test admitted lexical syntax and semantic grammar separately.

**3. P2 — Reproducibility lineage remains stale.**

The current main receipt is correctly bound: `base_commit=0ee3bc1`, `red_commit=3d92e30` and `green_commit=c23b068`. Their full object IDs exist exactly and are ancestors of `4b32fa9`. All seven receipt artifact digests match actual files. Its R7a11 regeneration and validator commands remain receipt claims; they were not rerun during this bounded review.

However, `out/reproducibility.json` still says `candidate_base_commit=1a994c6ac377e1acf0ee7d449f3f7a2ec543f90c`, `current_candidate_bound=true`, and “One corrected bounded R7a10 regeneration and read-only validator pass are current.” Its three current hashes cover only the report and two inventories, whose bytes did not change. They do not bind the changed R7a11 Dune evidence, binaries or seal. Its SHA-256 is `47b9b236e413148f0c8991dd8ab8737bc570f502940d767c32daf572398db1e2`.

The status `single-regeneration-validated-pending-double-reproduction` remains appropriately incomplete. Correct the claimed current lineage and bind the corrected candidate's artifacts without upgrading that status. Keep the older reproduction data explicitly historical. Evidence: `lineage-audit.json` and `receipt-audit.json`.

**4. Attribute separation and the named R7a10 repairs pass.**

Both ordinary OCaml iterators now stop at the attribute edge: `analyzer.ml:262-265`, `independent_inventory.ml:95`. The separate metadata prepass still collects attribute ranges. Eleven exact metadata controls verify that payload-only local/structure/nested modules, types, constructors, record labels, classes, methods, binders, loops, opens, includes and applications do not enter ordinary evidence. Signature payloads are covered through an attribute containing a module-type declaration. The walkers agree on exact declaration/application rows and counters in these controls.

Paired ordinary sources retain local modules, type/class/signature declarations, loops, opens, includes and executable applications. The compiler scope pair independently rejects a reference to an attribute-only value (exit 2), while the ordinary declaration is visible (exit 0). The original R7a10 metadata-module, loop and open/include failures are closed. Evidence: `metadata-audit.json`, `new-declarations.json`, fixture bytes and compiler output.

One exploratory `[@@@foo: sig ...]` spelling was invalid OCaml and is excluded as a witness. Its compiler/walker failures remain recorded; the corrected compiler-valid `[@@@foo module type HiddenSig = sig ... end]` probe passes. Likewise, the exploratory inline Dune `#;` input fails formatting and supports no finding.

The new driver has 55 inputs: 52 compiler-positive cases, two intended scope negatives and that excluded syntax trial. The corrected signature probe adds one compiler-positive case. The baseline 27 fixtures and 12 additional declaration/application fixtures also compile. Both walkers retain the previously repaired declaration categories. The direct compiler-libs label callback again finds all 21 labels in pinned `src/cardalog/fact_catalog.mli`. This is bounded evidence for the named repairs, not proof of the foundation's complete structural-node, logical-binding or lexical requirements.

Dune's named R7a10 cases now pass: nested union, subtraction of `:standard`, nested subtraction, private-module subtraction, decimal `\103`, hexadecimal `\x67`, escaped newline and CRLF continuation. `private_modules :standard` selects nothing, as required by its empty standard set. Changing field order preserves computed ownership/privacy. The ordinary semicolon, quoted-action and foreign-library controls retain their expected behavior. The escape expectations follow the official [Dune lexical rules](https://dune.readthedocs.io/en/stable/reference/lexical-conventions.html).

**5. Frozen snapshot authentication passes.**

Independent selection from the pinned Git tree yields exactly 171 paths. Every retained source payload matches its Git object, mode, SHA-256 and byte length. The report scope and enriched host records match. The inventories contain the same ordered 124 hosts and agree on all compared fields. Every one of the seal's 17 file digests matches. Fresh standalone compiler-libs builds outside the candidate reproduce both tracked binaries byte-for-byte.

| Independently recomputed retained record | Count |
|---|---:|
| Physical rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Binders | 22,925 |
| Patterns | 42,402 |
| Forms | 15,648 |
| Modules | 315 |
| Signature/declaration rows | 2,903 |

Declaration/module/binder projections match the frozen checker records with unique IDs. All 36,198 static sites match exact source-sliced arguments, callee fields, IDs and declared `needs_context` states. Dune reconstruction matches the frozen sidecar's two files and 124 ownership entries. These checks authenticate retained projections; they do not prove missing syntax or complete build support closure.

| Artifact | SHA-256 |
|---|---|
| `analyzer.ml` | `0eba7e27a6e7e1c469f1cab16615c62c388a818248594d289fdd615ece43f4f4` |
| `independent_inventory.ml` | `602e879857bd456d73443c04e6d26e2652c978bb45cfeae2bcdb803a6007b5a2` |
| `build/analyzer` | `0699448f81b0f242857987e284686df8073c9a1a79c29d10bead77e63f68e930` |
| `build/independent_inventory` | `7e97aba509e51af686d01945ec2c9a6f22cecba1db4802b1f4d5b36b5c3b1c41` |
| `out/foundation.json` | `f984d31361746e08a13ae26fafb01f79156b40b03507607cece7128d9764cecb` |
| `out/inventory.lines` | `527e6bfae36818288440051e7afe1929698b38803758d0510a0f21210446d9e2` |
| `out/independent.lines` | `ba8845bb3d58554e3734e98215272f5423fc054a7837da523d52d6ccfe4ee58b` |
| `out/dune-ownership.json` | `e871cab0e4498e6d0bb9776178efb247bce1f9e2c0c74d461614cb90b1b439cb` |
| `out/hashes-counts-opens.json` | `a6a9df4524a62e6c961870960398846b3129bfdea11f6d7cccd581c623eb2d78` |
| `out/r7a7-receipt.json` | `64d52f0e3c79c49b3af281fce2439492ee5a7787d6925a3b4131aa1bc542ac29` |

The report and inventories remain byte-identical to R7a10, consistent with the tested corrections. The changed Dune sidecar and binaries have current hashes. This review did not independently repeat the supplied 124-host regeneration or successful full verifier run. Evidence: `frozen-audit.json`, `binary-audit.json`, `canonical-views.json`, `static-sites-audit.json`, `frozen-dune-audit.json` and `closing-audit.json`.

**6. Refusal behavior, C–F boundary and verification limits.**

Adapter controls preserve three distinct applications with ordinary and role-qualified declaration groups. Invalid groups, duplicate declarations, empty names and empty occurrence lists fail. Empty source/declaration collections remain legal at the local `allow_unverified=True` seam. Changed, missing or denied source reads fail; production loading without the authoritative checker fails. These local adapter controls are not accepted certificates.

The actual validator CLI rejects missing report, scope, inventory or Dune inputs with exit 1. Read-boundary controls reject missing/denied seal reads, changed tool bytes and denied tool reads before host reconstruction. Both walkers fail on missing source; Dune reconstruction propagates read denial. `make -n verify` remains one read-only validator command. Actual `make -j1 verify` with a scratch certificate and unavailable source root gives validator exit 1 / Make exit 2 with `shared certificate: bundle.hosts[0].source.repo_path: source is unavailable`.

Seven C–F targets run separately in both checkouts explicitly report unavailable and exit 2: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, `host-evidence-seal`. The report retains `blocked-on-shared-milestones-C-F`, 36,198 lexical gaps, two installed-client context gaps and R7b/R7c follow-ups. No accepted shared C–F certificate or clean double reproduction exists here. Foundation acceptance and R7b remain blocked.

| Executed command/check | Bound | Outcome |
|---|---:|---|
| `timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/review_controls.py"` | 120 s | Exit 0; baseline, binary and frozen-source audits |
| Corresponding `new_controls.py` command | 120 s | Exit 0; recorded compiler/Dune observations, including defects |
| Corresponding `extended_controls.py` command | 180 s | Exit 1 on valid empty Dune selector, after adapter and extra declaration controls |
| Corresponding `finish_extended.py` command | 120 s | Exit 0; remaining focused scripts and C–F checks recorded separately |
| Corresponding `independent_controls.py` command | 90 s | Exit 0; exact metadata assertions, source-bound Dune comparisons, lineage and refusals |
| Corresponding `final_controls.py` command | 60 s | Exit 0; projections, receipt digests, label/source-denial checks and preservation |
| Standalone `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/<walker> <walker>.ml`, in scratch | 30 s each | Exit 0; tracked binary hashes reproduced |
| `python3 -B r7a11_red_tests.py`, R7a10/R7a8/R7a7 scripts, isolated copies | 60 s each | All exit 0 |
| `python3 -B r7a9_red_tests.py`, isolated copy | 60 s | Exit 1; existing empty-modules positive regressed |
| `python3 -B r7a6_red_tests.py`; `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s each | Both exit 0; 13 unit tests |
| `ocamlc -c <tiny-fixture>` and walker invocations | 10 s each | Compiler positives and intended scope negatives described above |
| `dune format-dune-file`, 37 stdin controls | 10 s each | 36 exit 0; exploratory inline `#;` exits 1 |
| Seven separate C–F targets in both checkouts | 10 s each | All 14 exit 2, explicitly unavailable |
| `git diff --check 0ee3bc1..4b32fa9` | Small read-only command | Exit 2; extra blank line at EOF in four R7a11 fixture files |

Aggregate driver success means its observations/assertions completed, not candidate acceptance. The extended driver's empty-selector failure was retained; the separate finish driver ran the untouched remaining checks. Focused scripts can place compiler intermediates beside their source, so they ran from isolated copies. No candidate file was used as a compiler output target.

No 124-host regeneration, successful full verifier rerun, broad mutation suite, clean double reproduction, Dune build, frontend/corpus/integration gate, Lean or Blaster run occurred. Those checks remain subject to the controller lease.

All 270 candidate files outside `.git` retain identical before/after hashes. Candidate HEAD remains `4b32fa9b6d9e063747afaa1a8943728094f654cd`, with clean status. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing modification was preserved. Only this report belongs in the review commit.

Next bounded correction: fix repeated subtraction and empty expressions; reject unsupported ordered-set grammar; implement a distinct checker strategy with exact paired records; update reproduction lineage; run the retained R7a9 positive together with R7a11 controls; then freeze a new immutable candidate. Preserve the verified metadata and declaration repairs. Accepted C–F evidence and two clean, identical reproductions remain necessary before a fresh foundation checkpoint. No push or migration disposition change is authorized by this review.

REJECT.

R7a9 repairs the main R7a8 fixtures, including the two missing pinned `fact_catalog.mli` labels. The fresh 171-row, 124-host, 2,903-declaration snapshot authenticates. It still cannot pass the Stage 0 foundation checkpoint: compiler-valid declarations remain missing, attribute declarations enter ordinary inventories, and both Dune implementations accept incorrect ownership. The receipt also retains the previous candidate's commit metadata. Shared C–F acceptance and clean double reproduction remain unavailable, as the package correctly states.

Reviewed immutable candidate: `/tmp/cardalog-stage0-r7a5-work` at `1a994c6ac377e1acf0ee7d449f3f7a2ec543f90c`, based on R7a8 `48e3c5cd40e7f5c7e7f09199d6985d04b0958089`. The range contains red controls `79074bae5b66a9ed90fbcf165d500b9fd6ecb1f8`, implementation `ec16b59465d54f8f87810c825bc368beb19bad14`, producer-parser wiring `afa522d76f4a8bae72022efa1372c2ce7d1d0883`, and regenerated evidence `1a994c6`. Source census pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller preflight: `integration/four-language-completion-20260908` at `69cfe34c0bb9b300783953261fa79b012192e7db`, with pre-existing migration-ledger dirt.

Authority: applicable agent instructions; the locked five-language goal's Stage 0, ownership and immutable-review rules; `STAGE0-WORK-ORDERS.md`; the shared OCaml host-evidence foundation design review of 2026-09-15; and the complete R7a8 Astra review of 2026-09-17. This review changes no locked syntax, migration disposition or R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a9-astra-review.cguq3dsx` (`$E` below). It contains bounded drivers, exact fixture bytes, compiler and walker outputs, Dune comparison inputs, source/hash audits and before/after snapshots. Three retained R7a8 drivers were adapted to the new immutable pin and actual R7a9 producer entry; independent new controls cover the findings below.

**1. P1 — Declaration coverage remains incomplete, and the checker diverges on signature exceptions.**

All 27 retained baseline fixtures, 12 R7a8 fixtures and 16 new fixtures compile with OCaml 5.3.0. All 110 corresponding walker invocations exit 0. The new compiler-valid cases establish these failures:

| Source | Producer | Checker |
|---|---|---|
| `exception E of { x : int; y : string }` in an `.mli` | Exception and both labels | Exception only |
| `exception E : 'a. 'a -> exn` in an `.mli` | Exception and existential `a` | Exception only |
| `let o = object (self) val x = 1 method m = x end` | Ordinary binders `o`, `self`; no members | Same omissions |
| `class c = (fun x -> object val v = x method m = v end) 1` | Class `c`; no members | Same omissions |
| An object expression containing `inherit base as super` and `method n` | Omits alias `super` and method `n` | Same omissions |
| `module type U = S with module type T = sig val hidden : int end` | Omits nested value `hidden` | Same omission |

`new-declarations.json` retains complete records and source. Paired controls pass: the inline exception in an `.ml` has both labels; the direct class body has `c`, `x` and `m`; an ordinary nested module-type signature has `hidden`; explicit constructor and extension existentials have their type binder. Thus the issue is structural coverage, not compiler refusal of the failing forms.

The specific causes are visible at `independent_inventory.ml:79` (`Psig_exception` records only the exception name), `analyzer.ml:106` and `independent_inventory.ml:51` (`Pcl_apply` is skipped), and `analyzer.ml:119` and `independent_inventory.ml:62` (`Pmty_with` visits only the base). Object-expression members have no corresponding collector. The two walkers still use corresponding manual child collectors attached to `Ast_iterator` callbacks. They do not implement the authority's exhaustive producer traversal and separate declaration reconstruction. Matching output therefore preserves common omissions.

The R7a9 positive repairs are real. Both walkers now retain ordinary inline constructor/extension/exception labels, module-type substitutions and nested values, direct classes/class types/members, class inheritance aliases, and constructor/pattern existential binders in the supplied controls. An independent `label_declaration` callback finds 21 labels in pinned `src/cardalog/fact_catalog.mli`; all 21 now exist in the frozen inventory. In particular, `type_name` at bytes `[284,303)` and `atom` at `[310,324)` are present. The source SHA-256 remains `e935409474aa4bb4ed88878e5ac2ccf607dfc02d06eabde95411b1b8af4954df`. Do not regress these repairs.

Correction: make declaration reconstruction cover structural children wherever they occur, including signature exceptions, object expressions, applied class expressions and module-type constraints. Assert exact records independently of producer/checker agreement. The inherited or-pattern control also still has separate occurrences without the logical binding and occurrence proofs required by the shared authority; it is not evidence of complete declaration identity.

**2. P1 — Attribute calls are filtered, but attribute declarations and forms remain ordinary evidence.**

The R7a8 metadata application defect is repaired: `let v = 0 [@@foo f 1]` contributes no application, while `let v = f 1` contributes one. The supplied R7a9 mixed control also retains exactly its ordinary application.

The new attribute filtering only guards `Pexp_apply`. Both attribute callbacks still invoke the default iterator, so other collectors visit the payload without a metadata distinction:

| Compiler-valid input | Both inventories incorrectly mix into ordinary records |
|---|---|
| `let actual = 0 [@@foo let hidden = 1]` | Binder `hidden`, alongside `actual` |
| `[@@@foo type t = C of { x : int }]` | Type `t`, constructor `C`, label `x` |
| `[@@@foo class c = object val x = 1 method m = x end]` | Class `c`, instance variable `x`, method `m` |
| `let actual = 0 [@@foo let hidden x = f x]` | Binders `hidden`, `x`, and a function form, although its call is filtered |

The separate compiler pair confirms the distinction: appending `let use = hidden` after the metadata-only binding exits 2 with `Unbound value "hidden"`; an ordinary `let hidden = 1` followed by the same use exits 0. See `metadata-compiler-pair.json`. These are missing metadata boundaries, not legitimate ordinary declarations.

Correction: inventory metadata separately, with its structural origins. Exclude its declarations, binders, forms and applications from ordinary executable/source-declaration collections. Preserve exact blockers for executable extensions or preprocessing whose transformation is unavailable.

**3. P1 — Dune structure is parsed, but field interpretation still loses ownership and the producer retains an inconsistent scanner.**

The specific R7a8 false-owner repairs pass. Fields are now selected from immediate stanza children. A quoted action containing `(modules unrelated)` creates no selector; rule kinds cannot acquire module ownership even with a selector; and absent `(modules)` differs from explicit empty `(modules)`. The actual verifier comparison block accepts authentic empty ownership and rejects invented owners for both the quoted-action rule and explicit empty library selection. Genuine explicit ownership passes; deleting it fails with `dune ownership`.

However, `dune_parse.py:83` and `dune_checker.py:112` both discard every field child that is not a Python `str`. The parser represents quoted atoms as tuples and nested expressions as lists. Both are silently dropped. The actual reconstruction/comparison block consequently accepts the following incorrect records:

| Dune input | Source-derived record accepted by both implementations |
|---|---|
| `(library (name x) (modules "good"))` | `modules=[]`; no owner for `good.ml` |
| `(library (name x) (modules (:standard \ main)))` | `modules=[]`; no owner for `good.ml` |
| `(library (name x) (private_modules "good"))` | Empty private list; `good.ml` marked public |
| `(foreign_library (archive_name c_stubs) (language c) (names c_stubs))` | Compilation owner of unrelated OCaml `unrelated.ml` |

The nested `:standard` form is the documented library exclusion form, and ordered-set expressions require recursive interpretation. Quoted atoms cannot simply disappear. The `foreign_library` stanza describes foreign object archives, not an OCaml compilation owner. These semantic expectations follow the official [library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html), [ordered-set rules](https://dune.readthedocs.io/en/stable/reference/ordered-set-language.html), and [foreign-library reference](https://dune.readthedocs.io/en/stable/reference/dune/foreign_library.html).

Another accepted lexical control, `(modules :standard \ ("main"))`, loses the exclusion and returns ownership for `main.ml`. Six exact controls passed installed Dune 3.18.2's bounded `dune format-dune-file`, including quoted selectors, nested sets and escaped action strings. This proves lexical acceptance only; no Dune build or complete build-context check was run. The initial exploratory unquoted nested `(good)`/`(main)` cases are retained in raw evidence but are not claimed as valid ordered-set witnesses.

The producer also does not use its new scanner. `dune_ownership.py:114` calls the old local `top_level` at line 17. It toggles strings on escaped quotes and treats `(*` inside a string as a comment. Therefore both of these valid action payloads make the producer fail with `unterminated Dune comment or stanza` while the checker and installed formatter accept them:

```lisp
(rule (target generated.ml)
 (action (write-file generated.ml "let s = \"(\"")))
(rule (target generated.ml)
 (action (write-file generated.ml "(*")))
```

Evidence: `new-dune.json`, `dune-lexical-controls.json`, `dune-comparison-controls.json` and `dune-paired-refusals.json`. The controls extract the actual producer functions and verifier comparison statements without executing generation. They are tiny physical-source checks, not full-certificate mutation qualification.

Separate modules do not establish independent reconstruction here: the producer and checker repeat the same string-only field projection and selector algorithm, so the checker approves the producer's omissions. Correction: preserve and interpret the full field syntax, or explicitly reject unsupported forms; independently reconstruct ownership; distinguish OCaml owners from foreign archives; and remove the old producer scan path. The support/compilation-context closure still requires shared Milestone D.

**4. P2 — Current artifact hashes are correct, but current receipt commit fields remain stale.**

`out/r7a7-receipt.json` describes the R7a9 regeneration and binds its seven actual artifacts. Yet its unqualified `base_commit`, `red_commit` and `green_commit` remain `c60e992...`, `7448f4c` and `1cc4708`, which identify the previous R7a8 package. `out/reproducibility.json` also retains `candidate_base_commit=c60e992...` while declaring its current candidate bound. These fields are outside `historical`.

The correct R7a9 range is recorded above. Update the current receipt's commit lineage and keep older lineage explicitly historical. This finding does not invalidate the matching artifact digests; it prevents treating their current command/source provenance as fully consistent.

**5. Frozen snapshot authentication passes; this is not source-completeness or C–F acceptance.**

Independent pinned-tree selection yields exactly the 171 retained paths. Every retained source payload matches its Git object, mode, SHA-256 and byte length. Report scope and source-enriched embedded hosts match. All 18 seal entries match actual files. Fresh standalone builds of both walkers match the tracked binaries byte-for-byte. The two frozen inventories have 124 hosts and agree on every compared record.

| Recomputed record | Count |
|---|---:|
| Physical rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Binders | 22,925 |
| Patterns | 42,402 |
| Forms | 15,648 |
| Modules | 315 |
| Signature/declaration rows | 2,903 |

The report's declaration/module/binder projections exactly match the frozen checker records, with unique IDs. All 36,198 static sites match exact source-sliced arguments, callee fields, IDs and their declared `needs_context` state. The Dune checker reconstructs the frozen sidecar's two files and 124 ownership entries exactly. This authenticates the submitted projections, not the omitted source cases or complete support closure.

Selected SHA-256 identities:

| Artifact | SHA-256 |
|---|---|
| `analyzer.ml` | `4b80215d9d81a1beef02f8526f5e330c2627e38bd4415da15255fdd85693815b` |
| `independent_inventory.ml` | `104c7f230d70c85caa659e04b639bd5c2d7823fdd248557936d9dc765d434fca` |
| `build/analyzer` | `3254029854ea99f2203165c12587159185b94c10fbea5f88e2ad15eff8cb2c8d` |
| `build/independent_inventory` | `9839938fcc5c76b11cd5cc01fadaa6b3243f30f781be293f59fd4e39071ef4be` |
| `out/foundation.json` | `f984d31361746e08a13ae26fafb01f79156b40b03507607cece7128d9764cecb` |
| `out/inventory.lines` | `527e6bfae36818288440051e7afe1929698b38803758d0510a0f21210446d9e2` |
| `out/independent.lines` | `ba8845bb3d58554e3734e98215272f5423fc054a7837da523d52d6ccfe4ee58b` |
| `out/dune-ownership.json` | `7128746e158e33cca7544eb1bceea620cb6c84080ccdd8d34b409e826f976554` |
| `out/hashes-counts-opens.json` | `9f4b0fb09528988c3abeff224d5263ff43ca6d4232a6d931b1d9f680b20d6ac7` |
| `out/r7a7-receipt.json` | `eae08c40711abbf55a02e64a539e1f883d47ab84371ae333a0071f42dea55cbe` |

The reproducibility record binds the current report and both inventory hashes. Its status remains `single-regeneration-validated-pending-double-reproduction`. Preserve that status. The supplied regeneration and successful full-validation claims were inspected as retained evidence; they were not independently rerun here. A clean second generation remains required.

Adapter positive/negative and source-denial controls remain intact. The three-application control preserves all three applications with ordinary and role-qualified declaration groups. Invalid groups, duplicate declarations, empty names and empty occurrence lists are rejected. Empty source/declaration collections remain legal at the tested local `allow_unverified=True` seam. Modified or missing source fails; injected source-read denial propagates `PermissionError` through the adapter and Dune reconstruction. Production adapter loading without its authoritative checker fails. Both walkers exit nonzero on missing source.

`make -n verify` still prints only the bounded validator command, with no generation prerequisite. Actual `make -j1 verify` with a scratch certificate and unavailable source root fails before reconstruction: validator exit 1, Make exit 2, `shared certificate: bundle.hosts[0].source.repo_path: source is unavailable`. No candidate file changes. Seven C–F targets run separately in both candidate and controller all explicitly report unavailable and exit 2: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, and `host-evidence-seal`.

The report correctly retains `blocked-on-shared-milestones-C-F`, 36,198 lexical gaps, two installed-client context gaps and R7b/R7c follow-ups. No accepted shared C–F certificate exists in this package. Neither source-count agreement nor these denial tests permits the foundation checkpoint or R7b progression.

**Executed checks and limits.**

These aggregate commands ran from `$E`, each exiting 0. Their assertions capture the observations above; an aggregate exit 0 is not candidate acceptance:

```sh
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B review_controls.py
timeout --kill-after=5s 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B extended_controls.py
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B new_controls.py
timeout --kill-after=5s 60 env PYTHONDONTWRITEBYTECODE=1 python3 -B final_controls.py
timeout --kill-after=5s 30 env PYTHONDONTWRITEBYTECODE=1 python3 -B closing_controls.py
```

| Inner check | Bound | Outcome |
|---|---:|---|
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/analyzer analyzer.ml`, corresponding checker build, in scratch | 30 s each | Exit 0; exact binary hashes |
| `ocamlc -c <fixture>` for 55 positive fixtures; both walkers on each | 10 s each | All exit 0; missing records captured |
| Metadata scope compiler pair | 10 s each | Expected exits 2 and 0 |
| `python3 -B r7a9_red_tests.py`, `r7a8_red_tests.py`, `r7a7_red_tests.py`, isolated copies | 60 s each | All exit 0 |
| `python3 -B r7a6_red_tests.py` | 30 s | Exit 0 |
| `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s | Exit 0; 13 tests |
| Standalone independent label probe build/run | 30 s / 10 s | Exit 0; all 21 pinned labels retained |
| `dune format-dune-file`, six exact stdin controls | 10 s each | All exit 0; lexical checks only |
| Frozen source/count/view/site/hash/Dune and receipt audits | Bounded drivers and read-only inspection | Identity comparisons pass; stale receipt commit fields remain |
| `make -n verify`; source-denial `make -j1 verify` | 10 s / 30 s | Exit 0; expected exit 2 |
| Seven C–F targets in each of two checkouts | 10 s each | All 14 exit 2, explicitly unavailable |

The supplied focused scripts compile absolute OCaml source paths and can write `.cmi`/`.cmo` beside them. They ran from isolated copies. No 124-host regeneration, successful full verifier rerun, broad mutation suite, clean double reproduction, Dune build, frontend/corpus/integration gate, Lean or Blaster run occurred. Schedule those required checks under the controller lease after correction.

All 254 candidate files outside `.git` have identical before/after hashes. Candidate HEAD remains `1a994c6ac377e1acf0ee7d449f3f7a2ec543f90c` and status remains clean. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing modification was preserved. Only this report belongs in the review commit.

Next bounded correction: close the demonstrated structural declaration and metadata gaps with independent compiler-controlled records; fix full Dune field interpretation and the production scan path; correct current receipt lineage; then freeze another immutable candidate. Preserve the verified R7a9 repairs and snapshot as partial evidence. Consume accepted shared C–F evidence, schedule corrected regeneration/full verification and clean double reproduction, and obtain fresh review before the foundation checkpoint. No migration disposition change, push or deployment is authorized by this review.

REJECT.

R7a10 repairs the named R7a9 declaration omissions, the production Dune scanner, and stale receipt lineage. Its frozen source snapshot, artifact digests and rebuilt binaries authenticate. The foundation checkpoint still fails: attribute-only local modules enter the producer's ordinary declarations, metadata changes ordinary syntax counters, and both Dune implementations accept incorrect ownership after flattening ordered-set expressions. Both also reject valid quoted selector escapes. Shared C–F acceptance and clean double reproduction remain unavailable and correctly disclosed.

Reviewed immutable candidate: `/tmp/cardalog-stage0-r7a5-work` at `0ee3bc105227fec1cd6c4163858e2315bb32690b`, based on R7a9 `1a994c6ac377e1acf0ee7d449f3f7a2ec543f90c`. The reviewed range contains red controls `5f993a8`, implementation `1bc7c43`, receipt correction `63c1ef9`, independent local-module counter correction `16ae0f5`, and seal `0ee3bc1`. Source census pin remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller preflight: `integration/four-language-completion-20260908` at `54a61503c00b808bc545284e52028727c67d2bcc`, with pre-existing migration-ledger dirt.

Authority: applicable agent instructions; the locked five-language goal's Stage 0 and ownership rules; `STAGE0-WORK-ORDERS.md`; the shared OCaml host-evidence foundation design review of 2026-09-15; and the complete R7a9 Astra review of 2026-09-17. This review changes no locked syntax, migration disposition or R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a10-astra-review.0gfwuyr4` (`$E` below). It contains exact fixture bytes, bounded drivers, compiler/walker outputs, Dune inputs and comparisons, independent declaration probes, source/hash audits and immutable before/after snapshots. Three retained review drivers were adapted to this candidate; new controls independently exercise the findings below.

**1. P1 — Attribute exclusion remains incomplete.**

This compiler-valid source still creates an ordinary module declaration in the producer:

```ocaml
let actual = 0 [@@foo let hidden = let module Hidden = struct end in ()]
```

The producer emits `module_rows=[{"name":"Hidden","start":46,"end":52}]` and `module_declarations=1`. The checker correctly emits an empty module list and count zero. Both keep only the ordinary binder `actual`. The ordinary paired source `let actual = let module Visible = struct end in ()` retains `Visible` in both walkers. Thus `16ae0f5` preserves ordinary local-module counts but does not finish producer metadata exclusion.

Other compiler-valid metadata controls still affect ordinary counters in both walkers:

| Attribute payload | Incorrect ordinary evidence |
|---|---|
| `let hidden = for i = 0 to 1 do () done` | `fors=1` |
| `let hidden = let open List in length []` | `opens=1` |
| Floating attribute `[@@@foo open List include List]` | `opens=1`, `includes=1` |

Each paired ordinary loop/open/include retains the corresponding count. These are confirmed by `ocamlc -c` exits 0, followed by both walkers exiting 0. The inherited compiler scope pair also remains decisive: a value defined only in an attribute is unbound afterward (compiler exit 2); the ordinary definition is available (exit 0).

The cause is explicit in `analyzer.ml:211-218`: loop/open/local-module updates bypass `ordinary_span`; structure opens/includes also bypass it at lines 240–241. The checker guards local-module rows at `independent_inventory.ml:89`, but its loop/open/include counters remain unguarded. Both ordinary traversals still descend into attributes. A prepass collecting attribute spans is not a complete metadata boundary when every recorder must remember to consult it.

Correction: separate metadata traversal structurally from ordinary declaration and executable-syntax traversal, including all counters and module rows. Retain metadata origins separately where the shared schema requires them. Add exact positive/negative assertions for local modules, loops, opens and includes. The current focused metadata assertions do not inspect these fields. Evidence: `new-declarations.json`, `new-commands.json` and the paired fixture sources.

**2. P1 — Both Dune implementations still approve wrong ownership.**

The R7a9 corrections are real: quoted module/private-module atoms now survive; the basic nested `(:standard \ main)` case works; explicit empty modules differ from absent modules; quoted action text cannot create a selector; foreign archives own no OCaml modules. The producer imports `top_level` from `dune_parse.py`; its old local scanner is gone. Escaped quotes and `(*` inside action strings now pass both implementations and the installed Dune formatter. Ordinary semicolon comments also pass.

However, `dune_parse.py:84-106` and `dune_checker.py:113-135` recursively flatten every nested list. Their corresponding `owns_module` implementations then retain one global subtraction flag. This loses union boundaries and subtraction operands. With physical `good.ml`, `main.ml` and `unrelated.ml`, the following source-derived ownership is accepted by the actual verifier comparison block:

| `modules` field | Required selected modules | Both implementations select |
|---|---|---|
| `(:standard \ main) main` | All three | `good`, `unrelated` |
| `good \ :standard` | None | `good` |
| `:standard \ (:standard \ main)` | `main` | `good`, `unrelated` |

Nested lists denote sets; concatenation and set difference must preserve their structure. These expected results follow the official [ordered-set rules](https://dune.readthedocs.io/en/stable/reference/ordered-set-language.html). All three exact inputs pass Dune 3.18.2's bounded `format-dune-file` command. This is lexical acceptance plus the documented semantics, not a Dune build claim.

Private-module selection is also wrong. For `(modules good main) (private_modules ("good" "main" \ "main"))`, both implementations mark both modules private, although `main` was removed. They test membership in the flattened token list instead of evaluating the expression. Dune 3.18.2 itself evaluates `private_modules` as an ordered set with an empty standard set, then derives visibility from that result: [version-pinned module evaluator](https://github.com/ocaml/dune/blob/3.18.2/src/dune_rules/modules_field_evaluator.ml#L362). A copy of that primary source is retained in `$E`.

The tiny controls execute the exact producer's source-reading and ownership statements, stopping before its output-writing tail. They then execute the actual checker reconstruction/comparison block on those scratch inputs. All four wrong source-derived results are accepted. Correcting their ownership/visibility rows causes `rejected: dune ownership`. The ordinary quoted-selector control accepts its genuine owner and rejects owner deletion. This is direct evidence that corresponding producer/checker logic approves the same error; separate files do not establish independent reconstruction.

Correction: retain and interpret the ordered-set tree, with the field's correct standard set, or report an explicit unsupported construct. Independently reconstruct the expected ownership and privacy sets. Do not flatten syntax before meaning is established. Evidence: `new-dune.json`, `actual-dune-comparisons.json`, `new_controls.py` and `comparison_controls.py`. These are bounded tiny comparison controls, not full-certificate mutation qualification.

**3. P2 — Quoted atoms use JSON escapes instead of Dune escapes.**

Both `_atom` implementations call `json.loads` on Dune string contents. These valid selector spellings all mean `good`, pass installed Dune formatting, and raise `ValueError('invalid Dune quoted atom')` in both candidate implementations:

```lisp
(modules "\103ood")
(modules "\x67ood")
(modules "go\
  od")
```

Dune supports decimal/hexadecimal escapes and escaped newline continuation. JSON does not implement that lexical contract. See the official [Dune string rules](https://dune.readthedocs.io/en/stable/reference/lexical-conventions.html). Correct the decoder and add ordinary/escaped equivalence tests for both production entry points. The passing escaped-action tests do not cover this path because action strings are not decoded as selector fields. Evidence: `new-dune.json` and all formatter outputs in `new-commands.json`.

The exploratory inline `#;` control fails installed formatting and is not a valid defect witness. No finding relies on treating it as a Dune comment.

**4. Named declaration repairs and frozen snapshot authentication pass.**

All ten R7a10 fixture files compile with OCaml 5.3.0. Both walkers now retain signature exception labels/existentials, anonymous and applied class/object members, inheritance aliases and nested module-type values. A separately written probe uses direct compiler-libs declaration/field callbacks and skips attributes structurally. Its exact kind/name/span records match both walkers for the tested categories, with no missing or extra records. It does not reuse the candidate's manual class/module-type collectors. Evidence: `declaration_probe.ml`, `independent-declaration-audit.json` and `declaration-probe-build.json`.

The prior 27 baseline controls and 12 additional controls also compile. The new driver has 45 inputs: 44 compiler-positive inputs and the intentional metadata-scope negative above. All 168 corresponding walker invocations exit 0. This establishes these tested repairs and the recorded metadata failures, not an exhaustive declaration proof. The authority's structural node/edge and logical declaration requirements, including one logical binding with multiple or-pattern occurrences, still require the shared foundation; source occurrence rows alone do not satisfy them.

Independent pinned-tree selection yields exactly 171 paths. Every retained source payload matches its Git object, mode, SHA-256 and byte length. The report scope and source-enriched hosts match. All **17** entries in the seal's `sha256` table match actual files. Fresh standalone builds of both walkers match tracked binaries byte-for-byte. The two frozen inventories have 124 hosts and agree on all compared fields.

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

Declaration, module and binder projections exactly match the frozen checker records, with unique IDs. All 36,198 static sites match exact source-sliced arguments, callee fields, IDs and declared `needs_context` states. Dune reconstruction matches the frozen sidecar's two files and 124 ownership entries. The direct label callback again finds all 21 labels in pinned `src/cardalog/fact_catalog.mli`, including the repaired `type_name` and `atom` labels. These checks authenticate retained projections; they do not prove omitted syntax or complete support closure.

| Artifact | SHA-256 |
|---|---|
| `analyzer.ml` | `efbdb4beaa20c8bdfa4a875035a351b8aa74b75fbe3088c027745fe5767ff08b` |
| `independent_inventory.ml` | `7a23a79d2525d0561e2cebe559bafcad4488eea09a552c526758998249b0a681` |
| `build/analyzer` | `82d179eb3df1667a8e2cbd8a36b4198b50cfdcb633aef573b795f32f64140418` |
| `build/independent_inventory` | `da013a4e2c41efcefcdcc12281c805fa122341d9b85b6c968ad4c05aefeb1cbb` |
| `out/foundation.json` | `f984d31361746e08a13ae26fafb01f79156b40b03507607cece7128d9764cecb` |
| `out/inventory.lines` | `527e6bfae36818288440051e7afe1929698b38803758d0510a0f21210446d9e2` |
| `out/independent.lines` | `ba8845bb3d58554e3734e98215272f5423fc054a7837da523d52d6ccfe4ee58b` |
| `out/dune-ownership.json` | `7128746e158e33cca7544eb1bceea620cb6c84080ccdd8d34b409e826f976554` |
| `out/hashes-counts-opens.json` | `8de9d4bebba82bc057688052f9db483b806f48b114605fabcb3487db550d2d6e` |
| `out/r7a7-receipt.json` | `e679ee394b3352abb804f4bbd71a23ec774a9f6a7396eb9b4e54fad8a21ba63e` |

Current receipt `base_commit`, `red_commit` and `green_commit` now identify `1a994c6`, `5f993a8` and `16ae0f5`. Each full object ID exists exactly and is an ancestor of the candidate. All seven receipt artifact digests match; reproducibility's current digests and candidate base match. The stale-lineage finding is closed. The receipt's statement that `make r7a10-focused` covers “16 new compiler-controlled declaration/metadata fixtures” is inaccurate: the committed directory and script cover ten unique fixture files, with one repeated walk. Correct that small evidence claim when revising the receipt.

The report and two inventories remain byte-identical to R7a9. Matching bytes are consistent with these tested corrections; they do not independently prove the reported regeneration run occurred. The supplied regeneration/full-validation commands and outcomes were inspected as receipt claims, not rerun here. Reproducibility correctly remains `single-regeneration-validated-pending-double-reproduction`.

**5. Shared acceptance, verification limits and preservation.**

Adapter controls preserve three distinct applications with ordinary and role-qualified declaration groups. Invalid groups, duplicate declarations, empty names and empty occurrence lists fail. Empty source/declaration collections remain legal at the local `allow_unverified=True` seam. Modified/missing source fails, read denial propagates, and production loading without the authoritative checker fails. These adapter tests do not produce an accepted certificate.

`make -n verify` prints only the bounded validator, with no generation prerequisite. Actual `make -j1 verify` with a scratch certificate and unavailable source root fails before full reconstruction: validator exit 1, Make exit 2, `shared certificate: bundle.hosts[0].source.repo_path: source is unavailable`. Both walkers fail on missing source. Dune read denial propagates `PermissionError`.

Seven C–F targets run separately in both checkouts all explicitly report unavailable and exit 2: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, `host-evidence-seal`. The report retains `blocked-on-shared-milestones-C-F`, 36,198 lexical gaps, two installed-client context gaps, and R7b/R7c follow-ups. No shared C–F acceptance certificate exists here. The foundation checkpoint and R7b remain blocked.

Executed aggregate commands, each exit 0:

```sh
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/review_controls.py"
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/new_controls.py"
timeout --kill-after=5s 180 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/extended_controls.py"
timeout --kill-after=5s 60 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/final_controls.py"
timeout --kill-after=5s 30 env PYTHONDONTWRITEBYTECODE=1 python3 -B "$E/comparison_controls.py"
```

Aggregate success means that the recorded observations completed, including expected refusals and reproduced defects. It is not candidate acceptance.

| Inner check | Bound | Outcome |
|---|---:|---|
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/analyzer analyzer.ml`, corresponding checker build, in scratch | 30 s each | Exit 0; exact tracked binary hashes |
| `ocamlc -c <fixture>` and walker invocations | 10 s each | 83 compiler-positive checks pass; one expected compiler exit 2; 168 walker exits 0 |
| `python3 -B r7a10_red_tests.py`, R7a9/R7a8/R7a7 scripts, isolated copies | 60 s each | All exit 0 |
| `python3 -B r7a6_red_tests.py` | 30 s | Exit 0 |
| `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s | Exit 0; 13 tests |
| Direct declaration and pinned-label probes | 30 s build, 10 s per run | Exit 0; tested repairs match exact records; 21 pinned labels present |
| `dune format-dune-file`, 19 stdin controls | 10 s each | 18 exit 0; exploratory inline `#;` exits 1 and is excluded as a witness |
| Frozen source/count/view/site/hash/Dune/lineage audits | Bounded drivers | Identity comparisons pass |
| `make -n verify`; source-denial `make -j1 verify` | 10 s / 30 s | Exit 0; expected exit 2 |
| Seven C–F targets in each checkout | 10 s each | All 14 exit 2, explicitly unavailable |
| `git diff --check 1a994c6..0ee3bc1` in candidate | Small read-only command | Exit 0 |

Supplied focused scripts can write OCaml intermediates beside absolute source paths; they ran from isolated copies. No 124-host regeneration, successful full verifier rerun, broad mutation suite, clean double reproduction, Dune build, frontend/corpus/integration gate, Lean or Blaster run occurred. Those checks remain subject to the controller lease.

All 265 candidate files outside `.git` retain identical before/after hashes. Candidate HEAD remains `0ee3bc105227fec1cd6c4163858e2315bb32690b`, with clean status. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its existing modification was preserved. Only this report belongs in the review commit.

Next bounded correction: complete structural metadata separation; preserve and evaluate Dune ordered-set syntax independently for ownership and privacy; decode Dune quoted atoms correctly; correct the fixture-count receipt claim; then freeze a new immutable candidate with paired exact-record controls. Preserve the verified declaration repairs and current snapshot as partial evidence. Corrected regeneration/full verification, accepted shared C–F evidence and clean double reproduction remain required before a fresh foundation checkpoint. No push, deployment or migration disposition change is authorized by this review.

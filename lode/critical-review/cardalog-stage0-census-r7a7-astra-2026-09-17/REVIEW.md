REJECT.

CardaLog R7a7 fixes the adapter crash and several signature traversal gaps. Its current frozen counts, source payloads, binaries and seal are consistent. It still cannot pass the Stage 0 foundation checkpoint: both walkers omit required declarations, the Dune checker duplicates the producer's ownership algorithm and its errors, and the new receipt does not bind its command claims to the current sealed artifacts. Shared Milestones C–F remain unavailable. These are separate blockers; no heavy build is needed to establish them.

Candidate: `/tmp/cardalog-stage0-r7a5-work` at immutable commit `c60e992f7671ba09ecf2d28ff97805652e62c723`, based on reviewed R7a6 `f47fca5c13831862f2ab7d93ead73a7cdba66072`. The range contains seven commits, including implementation `2de647c`, signature-exception correction `f62a8a8`, and regeneration/seal `c60e992`; 25 files differ. The unchanged source census pin is `e6827f7ef3aca40b685f08f7de10c36af280540e`. The controller was on `integration/four-language-completion-20260908` at `7c7d1878e37cd3f2c0c9b049a59c091d18d3aee2` when the executable controls began. Its unrelated concurrent progress is not part of this candidate.

Authority: applicable agent instructions; the active five-language locked-surface goal's Stage 0, ownership and review requirements; `locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`; the shared host-evidence foundation design review of 2026-09-15; and the complete R7a6 review of 2026-09-17. This review does not revise locked syntax, migration dispositions or the R7b/R7c boundary.

Raw evidence is retained at `/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a7-astra-review.1arbdme_` (`$E` below). The three drivers are `review_controls.py`, `extended_controls.py` and `final_controls.py`. Their command logs, exact fixture bytes, outputs, source/hash audits and before/after snapshots are retained there. The prior review's harness was adapted and rerun against this commit; the findings below use current executions and independent source checks.

**1. The declaration walkers still agree on incomplete source records.**

Both standalone walkers were freshly compiled outside the candidate using OCaml 5.3.0. All 27 independent tiny fixtures compile with `ocamlc -c`; both walkers exit 0 for all 54 invocations. The following missing declarations are directly visible in `tiny-walkers.json`:

| Compiler-accepted source | Producer and checker result | Missing declaration |
|---|---|---|
| `exception E of int` in `.ml` | No signature, module or binder rows | Structure exception `E` |
| `let f () = let exception E of int in raise (E 1)` | Only value binder `f` | Local exception `E` |
| `type t = A \| B of int` | Only type row `t` | Constructors `A` and `B` |
| `type t = { x : int; y : string }` | Only type row `t` | Record labels `x` and `y` |
| `type t = ..` followed by `type t += C of int` | Only initial type row `t` | Extension constructor `C` |
| `type t := int` followed by `val f : t -> t` in `.mli` | Only value row `f` | Type substitution declaration `t` |
| `module M := List` followed by `val x : int M.t` in `.mli` | Only value row `x` | Module substitution declaration `M` |

The paired `.mli` control `exception E of int` now emits the same `exception` row in both walkers. This verifies the narrow `f62a8a8` repair, while the `.ml` and local controls show that exception coverage remains incomplete. `analyzer.ml:66` handles `Pstr_type` by recording only the type name and does not handle `Pstr_exception` or `Pstr_typext`; its expression match at line 49 omits `Pexp_letexception`. `independent_inventory.ml:37` and line 40 repeat these omissions. Its signature match explicitly ignores `Psig_typesubst`, `Psig_modsubst` and type extensions at lines 32–35. The producer's wildcard ignores the same signature cases.

The shared authority requires all declaration namespaces, structural source records and independent reconstruction. Both local walkers still use corresponding `Ast_iterator` overrides, corresponding custom signature traversals and wildcard omissions. They do not provide the required independent declaration reconstruction. The or-pattern control also still emits two separate `x` occurrence rows without a logical declaration joining the two proofs. Matching raw totals do not address these gaps.

Preserve the verified repairs: constrained structure signatures, direct and constrained signature includes, named functor parameters and their signatures, signature opens, primitive externals and locally abstract types now emit matching rows. The direct/constrained include controls retain both `t` and `f`. Nested modules and recursive module controls preserve their distinct declarations. Two nested signatures each declaring `x` retain two source-distinct `x` rows. Empty source emits empty declaration collections without crashing. All tested signature row sequences agree; the problem is what neither walker emits.

**2. The Dune checker is separately named, but its ownership logic is identical and wrong.**

Removing the import of `dune_parse` fixes an implementation dependency. It does not make ownership reconstruction independent. After stripping function names, annotations and locations, the Python AST bodies of `dune_parse.owns_module` and `validate_foundation.dune_owns_module` are exactly equal. `dune-extended.json` records that comparison.

Both functions still treat any stanza with no parsed `modules` or `names` as owning every module. For example:

```lisp
(rule (target generated.ml) (action (write-file generated.ml "let x = 1")))
```

Both producer and checker assign this generation rule to `good`, `main` and `unrelated`. A generation rule supplies a derivation for its target; it is not the compilation owner of unrelated source files. The checker loop at `validate_foundation.py:212` still considers every same-directory stanza without filtering compilation owners. The local empty-modules control also collapses an explicit empty selection into the absent-field default and assigns unrelated modules.

The exact ownership-comparison statements from the candidate's `main` were exercised with tiny in-memory Dune inputs, without running the 124-host pass. Correct explicit `good` ownership is accepted; deleting that ownership is rejected with `dune ownership`; the false rule ownership of `unrelated.ml` is accepted. Thus the equality check detects a simple divergence but repeats the producer's semantic error. `dune-comparison-controls.json` retains these four results. This is a narrow execution of the actual comparison block, not an end-to-end certificate acceptance claim.

The independent parser also introduces a local discrepancy: `(modules Foo')` remains `Foo'` in the producer and becomes `Foo` in the checker because the latter's token regular expression omits apostrophes. No Dune build was run for this probe, so this is a demonstrated parser disagreement, not a claim of Dune compilation acceptance.

The comment-removal and `:standard \\ main` controls continue to pass. The retained sidecar still has two selected Dune files, 124 ownership entries and two installed-client context gaps. It is not the support closure or independent context proof required by shared Milestone D.

**3. The adapter repair passes its positive and negative controls.**

The independently compiled positive source is:

```ocaml
let f x = x
let a = f 1
let b = f 2
let c = f 3
```

Source-bound adapter records for `f` load with both the ordinary owner-path group and the role-qualified group. Both preserve all three distinct applications. An invalid group is rejected with `binding_group: identity mismatch`. Duplicate declaration IDs, an empty declaration name and empty name occurrences are each rejected with `CertificateError`. An empty declaration collection preserves its applications at the local seam, and an empty source/empty collection is legal local data. These controls use `allow_unverified=True`; they do not assert source completeness or shared C–F acceptance.

Changed source bytes and missing source are rejected. An injected source-read denial propagates `PermissionError` rather than returning accepted data. Both walkers exit nonzero for a missing source. Production adapter loading without an authoritative checker is rejected. The former ordinary-group `UnboundLocalError` is therefore repaired, as is application retention. See `adapter-extended.json` and `extended-commands.json`.

The supplied R7a7 tests also pass: three test functions, including eight declaration fixtures. They were run from a scratch copy because `r7a7_red_tests.py:27` compiles absolute source paths and would otherwise write `.cmi`/`.cmo` files in the candidate. Their name-subset and producer/checker equality assertions do not cover the omitted constructs above. The four retained R7a6 witnesses and 13 adapter/source-order unit tests pass unchanged.

**4. The current frozen snapshot authenticates; the command and reproduction receipts do not qualify it.**

Independent Git-tree selection gives exactly the 171 retained paths. Every mode/object pair matches the pinned tree, and every retained payload matches its Git blob identity, SHA-256 and byte length. The report's physical scope and source-enriched embedded inventory match those artifacts. All 16 digests in the current seal match the actual files. Both tracked executables match fresh builds of their current source byte-for-byte.

The two retained inventories each contain 124 hosts and agree on every compared form, pattern, binder, declaration, open/include and application-row field. Recomputing totals from the frozen records gives:

| Record | Count |
|---|---:|
| Physical source rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Binder rows | 22,925 |
| Patterns | 42,402 |
| Forms | 15,648 |
| Module rows | 315 |
| Signature rows | 875 |

The canonical report signature, module and binder views exactly equal their reconstructed inventory projections, including identities. Each view has unique IDs. All 36,198 static-site records also match source-sliced arguments, callee fields, IDs and the declared `needs_context` state, with unique IDs. This authenticates the frozen records and their projection; this review did not regenerate the 124 hosts or establish that those records are exhaustive.

The old live `r7a5-receipt.json`, `r7a4-attack-results.json` and `determinism-r7a4.json` were removed in this range and remain available in Git history. However, `out/reproducibility.json` still binds report digest `13c9d82c11da977d4fbe55c5db9d532b4cae06a82d7c468cf2643e8e13466aa2` and inventory digest `24587983125bdd5bde01db37b713445d313496c284d470bae4e911c4b6918040`, neither of which is current. It must remain historical, not current reproduction evidence.

`out/r7a7-receipt.json:13` records generation and validator commands and says the validator passed. Yet lines 30–38 still list 124-host regeneration and resealing as skipped, and regeneration as deferred. The receipt contains no current report, inventory or seal digest and is not among the seal's hashed files. Git identifies the candidate bytes, but the command receipt itself does not bind its pass claim to those bytes. Correct the contradiction and retain current digest-bound command evidence. The current seal's internal consistency does not prove either the recorded validator execution or a clean double generation. No accusation about whether those commands ran is needed to establish this evidence gap.

Selected SHA-256 identities:

| File | SHA-256 |
|---|---|
| `analyzer.ml` | `99e3a88e4d6704c8716d038063cbbc53a98b910f9f9830b711ed01e84a413e54` |
| `independent_inventory.ml` | `9382bf8128b43d44c055c7e85d9d2a21849b0970a9ff7ef84b45a2c8d1871f97` |
| `shared_adapter.py` | `4daf5f52d81c7c0bba265c63b263808f398dcf984d2b86af9b296fe0bed393a9` |
| `validate_foundation.py` | `fe0f9d0eed587be950f6b09c289d40a8f98ad3a18cc5fbbafc9b6a6a1347e033` |
| `build/analyzer` | `54c7e73c815c95aed3a39d5b74aa48d201a068ec9586fcf0d96b2acaddd0e67f` |
| `build/independent_inventory` | `08477a1132e032fad12050eb240df1a8e0e0257b3e809d48e69435935c34d429` |
| `out/foundation.json` | `5d5145602fc70bcfbf2176fd8fc4859d2d3d82e54f500582a465763c7f0ddde4` |
| `out/inventory.lines` | `8e9e731183fa3aa910aa498cee3005318d91516d21775f6902aa4dc09c4ee789` |
| `out/independent.lines` | `192c6404ba4f8f024416e76635e433b167cbaba6077c5ccbcbbbb2e187981364` |
| `out/hashes-counts-opens.json` | `10070b6274e383810b0fc121753cea1a16fd290ab3d3a9c1775f132ce83484fc` |

**5. Read-only verification and the shared boundary remain explicit.**

`make -n verify` prints only `timeout 120 python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol`; it has no generation prerequisite. A bounded actual `make -j1 verify` run with the scratch certificate and an unavailable scratch source root fails with `FAIL: shared certificate: bundle.hosts[0].source.repo_path: source is unavailable` (validator exit 1, Make exit 2). It does not rewrite candidate files. Source inspection finds no report/seal write-back. This verifies the denial path and target separation; a successful full baseline was excluded by the review lease and is not inferred.

Seven named C–F targets were run separately in both the candidate and controller: `test-host-evidence-scope`, `test-host-evidence-dune`, `test-host-evidence-mutations`, `host-evidence-verify`, `host-evidence-generate`, `test-host-evidence-reproducibility`, and `host-evidence-seal`. All 14 invocations print an explicit unavailable statement and exit 2.

The report still says `blocked-on-shared-milestones-C-F` and `syntax-only shared records are not lexical or Dune acceptance`. It retains 36,198 lexical gaps, two Dune context gaps and the R7b/R7c follow-ups. No accepted C–F certificate is present. Preserve this honest boundary; it does not pass the foundation checkpoint or authorize R7b.

**Executed checks and limits.**

The following aggregate commands ran from `$E`, all with exit 0. Their exits mean the observations and assertions were captured, not that the candidate passed acceptance:

```sh
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B review_controls.py
timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B extended_controls.py
timeout --kill-after=5s 60 env PYTHONDONTWRITEBYTECODE=1 python3 -B final_controls.py
```

| Inner command / check | Bound | Result |
|---|---:|---|
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/analyzer analyzer.ml` and corresponding checker build, in scratch | 30 s each | Both exit 0; binaries match candidate |
| `ocamlc -c <fixture>` for 27 independent fixtures | 10 s each | All exit 0 |
| `<scratch>/walkers/build/{analyzer,independent_inventory} <scratch>/fixtures <fixture>` | 10 s each | All 54 exit 0; omissions above |
| `python3 -B r7a7_red_tests.py`, in scratch copy | 60 s | Exit 0; three tests / eight declaration fixtures |
| `python3 -B r7a6_red_tests.py` | 30 s | Exit 0; four tests |
| `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s | Exit 0; 13 tests |
| Adapter group/declaration/source controls and Dune comparison controls | 120/60 s aggregate drivers | Results above |
| `make -n verify` | 10 s | Exit 0; validator only |
| `make -j1 verify`, scratch source-denial environment | 30 s | Make exit 2 / validator exit 1; input unchanged |
| `make -j1 <named C–F target>`, candidate and controller | 10 s each | All 14 exit 2 explicitly |
| Frozen source, hash, canonical-view and static-site audits | Bounded drivers; final read-only projection audit | All comparisons pass |

No 124-host regeneration, successful full report verification, broad mutation suite, double clean reproduction, Dune build, frontend/corpus/integration gate, Lean or Blaster run occurred. The explicit review order excluded them. The supplied generation/verification pass claim was inspected as retained evidence, not rerun.

All 231 candidate files outside `.git` have identical before/after hashes, including existing bytecode/build outputs. Candidate HEAD remains `c60e992f7671ba09ecf2d28ff97805652e62c723` and Git status remains clean. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing modification was preserved. Only this report belongs in the review commit.

Next correction: add compiler-controlled positive/negative coverage for the omitted declaration categories in the shared foundation, with a genuinely separate checker; replace duplicated Dune ownership with independent stanza/context reconstruction and semantic controls; correct the receipt and archive or replace stale reproduction evidence. Consume the accepted shared C–F certificate before the language checkpoint, then schedule current full verification/reproduction under the controller's build lease and obtain a fresh immutable review. Preserve the now-working adapter and authenticated physical snapshot. No migration disposition changes, pushes or deployments are authorized by this report.

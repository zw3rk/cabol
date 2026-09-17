REJECT.

CardaLog R7a5 records the shared lexical/Dune dependency honestly and repairs the two concrete Dune ownership examples from R7a4. It does not supply a consistent immutable candidate. The retained report and seal are still R7a4; the new verifier rejects them. Regeneration would overwrite the submitted evidence and still encounters incompatible declaration records and gap reasons. Several R7a4 authentication and declaration findings remain open. These local defects prevent acceptance independently of the acknowledged shared dependency.

Candidate: `/tmp/cardalog-stage0-r7a5-work`, commit `9657ad032bd1e7c895ccd0a4d9ca318285c4325c`. Reviewed range: `fefb3bab98bc14a530334ebb2e28064973ddb286..9657ad032bd1e7c895ccd0a4d9ca318285c4325c`, all six commits and all 13 changed files. Source census pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller HEAD at review start: `5453437b9c8a41287a95d8701b4a1526db764b4b`. The active five-language goal, Stage-0 work orders, shared host-evidence boundary and complete R7a4 rejection were read. The candidate and protected migration ledger were not changed.

Independent evidence is retained at `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a5-astra-review-b3j_zzur`. `review_controls.py`, `supplemental_controls.py`, `commands.json`, `tiny-walkers.json`, `lexical-controls.json`, `dune-controls.json`, `adapter-unit-result.json`, `retained-evidence-audit.json`, `binary-audit.json` and `immutability.json` retain commands, source controls, outputs and identities. All execution used a separate package copy. No 124-host inventory, full mutation suite, clean reproduction, Dune build, frontend gate, integration test, Lean or Blaster command was run. The controller reserved the heavy-build lease for PasCard and directed this review to finalize from the sufficient bounded evidence.

**1. The supplied frozen report and hash evidence fail the new verifier.**

`out/foundation.json` still has schema `cardalog-stage0-r7a4-foundation-v1`, the same SHA-256 as the rejected R7a4 report, and its 11,120 `resolved` plus 25,078 `unresolved` application records. `out/inventory.lines` and `out/hashes-counts-opens.json` are also unchanged from R7a4. The seal lacks the new R7a5 schema. Six retained file digests disagree with their current bytes: `Makefile`, `dune_ownership.py`, `foundation_analyzer.py`, `independent_inventory.ml`, `out/dune-ownership.json`, and `validate_foundation.py`.

The exact copied baseline command `python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol` returned 1 with `FAIL: schema` in 1.124 seconds, before an inventory subprocess could run. This is a conclusive frozen-package failure, not a skipped heavy gate. The new `out/r7a5-receipt.json` reports focused tests and explicitly skips full inventory and reproduction; it does not repair these retained inputs.

The supplied forged-hash witness changes a seal and asserts only a nonzero validator exit. Its unmodified positive control already fails schema validation. Therefore the six passing supplied witnesses do not establish authentication of this package's retained hash evidence. Repair and demonstrate the passing immutable positive control before counting refusal tests as semantic evidence.

**2. `verify` regenerates its inputs, regressing the accepted immutable-check boundary.**

`Makefile` now declares `verify: evidence`, `evidence: analyze`, `analyze: inventory`, and `inventory: build manifest`. The independently captured `make -n verify` schedules both compiler builds, scope/source reconstruction, inventory generation, Dune generation, report generation and evidence sealing before the verifier. It can replace a corrupted supplied report and seal before checking them. Calling this target “immutably verify supplied report and evidence” is incorrect. The dry run alone establishes the write dependency; no destructive experiment on the candidate was needed.

Removing the old sealer's dependence on pre-existing attack/reproduction output is a useful repair. The replacement is still not the required clean generation/verification/sealing protocol. `check` does not invoke `determinism_r7a4.py`; `reproduce_foundation.py` still rebuilds archives/inventories but reads an existing report hash. The new seal omits the reproduction and mutation receipts rather than establishing their provenance. Under parallel Make, `reproduce` has no generation dependency. No clean full-package reproduction is claimed here. Keep immutable verification free of generation prerequisites, build checker tools in controlled scratch space, and give clean generation, checking, reproduction and final sealing explicit dependencies.

**3. Declaration repairs were applied to only one walker, and some required cases still fail in both.**

`analyzer.ml` is byte-for-byte unchanged from R7a4. `run_inventory.py` still uses that producer for `out/inventory.lines`. The new independent walker adds namespaces and some declarations, but the checker compares producer and independent `binder_rows` without normalization (`validate_foundation.py:121`). Even the valid source `let f x=x; let y=f 0`—written with newlines, not semicolons—produces three rows without `namespace` in the producer and three otherwise identical rows with `namespace: value` in the checker. Thus a fresh report from the supplied producer cannot pass that host comparison once it reaches a host with binders.

Freshly compiled standalone walkers produced these independent tiny results:

| Control | Producer | Independent walker | Required observation |
|---|---:|---:|---|
| Nested `Outer.Inner` structure | 3 modules | 2 modules | Two declarations; producer duplication remains |
| Recursive structure modules `A` and `B` | 4 modules | 2 modules | Two declarations; producer duplication remains |
| `.mli` module type containing `val f` | 0 signature rows | 2 signature rows | Module-type identity and nested value |
| Structure module constrained by `sig val f ... end` | 0 signature rows | 0 signature rows | Actual signature value declaration |
| Recursive signature modules, each containing `val f` | 2 signature rows | 4 signature rows | Both modules and both nested values |
| Structure functor with named argument `X : sig val f ... end` | 1 module, 0 signature rows | 1 module, 0 signature rows | Functor parameter and its signature |
| First-class module parameter `(module M : Map.OrderedType)` | 1 binder (`use`) | 2 binders (`use`, `M`) | Module binder in the producer and report too |

The typed or-pattern control `Some x | Some x -> x` compiles and still yields separate occurrence rows without a logical declaration joining the two `x` occurrences. Binder rows still lack structural ownership and scope; patterns remain a count. Adding a namespace to one walker does not supply those records. These observations cover the R7a4 declaration controls without scanning the whole corpus.

**4. Lexical facts are now honestly blocked, but the new adapter is not a working source-record path.**

The generator's former last-spelling resolver has been removed. Without a certificate its exact `resolution` function returns `needs_context` with `shared source/lexical certificate required`. Eleven fresh OCaml 5.3 controls cover nonrecursive RHS, helper-local lifetime, sibling branch lifetime, loop lifetime, parameter lifetime, later open, include, module alias, local module, qualified module and local open. All compile and print `1`; every application fed through the new fallback is `needs_context`. This prevents the former false identities when a report is regenerated, but it is no proof of lexical resolution. The stale frozen report still contains the old identities noted above.

`source_order.py` is not imported by the adapter, generator or checker. Its tests construct environments directly. The first two “compiler-controlled” red witnesses in `r7a5_red_tests.py` filter handwritten Python binder lists; they do not call a compiler or the candidate resolver. They cannot prove that OCaml syntax produces the right scope. No aliases, qualified module exports or source-to-environment traversal have been wired into this helper.

There is also a concrete adapter data-loss bug: `shared_adapter.py:198` initializes `applications = []`, checks each input application, and returns that still-empty list without appending any application. A bounded unit control supplied one locally valid application and observed zero returned applications, while `raw.applications` retained one. This control deliberately uses the existing `allow_unverified=True` test seam; it is not an authenticated shared certificate and is not presented as shared acceptance. The source code proves that even an application accepted by the authoritative checker would be dropped before `foundation_analyzer.py` searches it. The next report would fail “no unique application” for a populated host.

The production adapter now requires an authoritative checker and a matching C–F acceptance receipt. That restriction is a correct honesty boundary. The repository's shared Make targets at the reviewed controller HEAD implement syntax/checker work; scope, Dune, mutations, generation, verification, reproduction and sealing remain explicit unavailable placeholders. No accepted C–F receipt or certificate exists in this candidate. Authenticated shared syntax may be consumed through a clearly bounded syntax path while retaining that dependency; it must not be labelled accepted lexical, Dune, mutation or sealing evidence. This review does not require inventing a local substitute for the shared implementation.

**5. The concrete top-level Dune repairs pass, but exact parsing and context reconstruction remain incomplete.**

The updated sidecar has two real `src/cardalog/dune` stanzas, excludes comment text such as `(Gate 4 start)`, gives `cardalog_main.ml` its executable stanza, and records the source library's private modules. The supplied focused test verifies the first two ownership properties. These are real improvements over R7a4.

Field extraction still applies regular expressions to raw stanza text, including comments. An independent tiny control:

```lisp
(library (name good)
 ; (modules fake)
 (modules good))
```

is emitted with `modules: ["fake"]`. The top-level comment scanner does not protect `field_words` from commented fields. The checker repeats this approach. A separate ordered-set control `(modules :standard \ main)` is reduced to the positive words `standard` and `main`, losing the exclusion. The ownership algorithm also does not distinguish compilation stanzas from arbitrary same-directory stanzas with no explicit module list. These are exact source interpretation defects, not hash defects.

The record still lacks public names, wrapping, interfaces, dependencies, compiler flags, generated/copied/installed context reconstruction and a source-derived support closure. The two fixed generic installed-client gaps do not enumerate those obligations. Shared Milestone D remains the owner of the accepted context foundation; the local partial view must not be presented as that certificate.

**6. Embedded host/inventory and sidecar authentication findings remain open.**

The new checker validates a fixed set of file hashes and checks the report's static application fields. Those additions should be retained. They do not repair the R7a4 coherent-evidence holes:

- `--inventory` is still parsed into `inv` at line 41 and then never compared with independently reconstructed data.
- Embedded host applications are still checked only by length at line 123. Their callee, span and argument contents are not compared.
- Host `opens`, `includes`, `fors`, `vars`, `aliases` and `variants` are absent from the host-field reconstruction loop. Source SHA-256 and byte count are even allowed to be omitted.
- The Dune sidecar's `gaps` field is never compared; only its source and ownership views are checked. The sidecar schema is not checked either.
- Hash evidence `opens` metadata is not verified. The checker executes `build/independent_inventory`, but the new hash set does not bind that executable to the checked source or rebuild it in immutable scratch space.

These are findings from the complete checker dataflow, not claims that a new coherent mutant passed R7a5. Full mutations were deliberately not run, and the baseline already fails. Hash equality proves supplied bytes, not the truth of unaudited fields inside coherently rehashed files. Add independent comparisons and paired positive/negative controls after establishing a valid frozen baseline.

**7. Gap reconstruction is neither consistent nor complete.**

The generator still emits the installed-client reasons `installed-client source owner remains unresolved` and `installed-client consumer owner remains unresolved`. The checker now expects `installed-client source context requires host certificate` and `installed-client consumer context requires host certificate` (`validate_foundation.py:153`). A fresh generated report will therefore fail exact gap comparison even after the earlier namespace defect is fixed.

Application gaps now correctly say that shared lexical evidence is required. However, their list is still constructed from submitted static sites, plus two fixed Dune gaps and two fixed R7b/R7c follow-ups. There is no independent enumeration of missing signature declarations, support units, Dune contexts or installed consumers, and no check of the duplicate Dune gap view. The shared dependency may remain explicit; missing local obligations may not disappear behind generic gap strings.

**Tracked binaries, verification bounds and preservation.**

The candidate is Git-clean. An independent audit compared every tracked file's working Git object hash with `HEAD` and found no mismatch, so clean status is not hiding changed binary bytes. The 12 tracked `__pycache__/*.pyc` files, four `.cmi`/`.cmo` files and two `build/*` executables were inherited unchanged from `fefb3ba`; none was introduced or updated by the R7a5 range. They are retained baseline artifacts, not evidence of a frontend implementation change. However, their current placement does not distinguish historical artifacts from active checker inputs. A fresh standalone build proves that `build/independent_inventory` and its `.cmi`/`.cmo` files are stale relative to R7a5 source. The analyzer binary reproduces exactly. Preserve historical artifacts as historical evidence and ensure the active verifier uses an authenticated build of its current source; do not rely on the stale executable.

| Check | Bound | Exit | Outcome |
|---|---:|---:|---|
| `timeout --kill-after=5s 120 make -j1 build` in review copy | 120 s; each compiler 60 s | 0 | Standalone compiler-libs tools built; one existing unused-variable warning |
| `python3 -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s subprocess | 0 | 13 focused tests pass, within their limited seams |
| `make -n verify` | 30 s subprocess | 0 | Confirms generation and sealing precede verification |
| `python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol` | 30 s subprocess | 1 | `FAIL: schema` on unmodified retained evidence |
| `python3 r7a5_red_tests.py` | 60 s subprocess | 0 | Six supplied witnesses pass; no valid baseline control for hash refusal |
| Nine tiny source controls through each freshly built walker | 5 s each | 0 | Declaration discrepancies above; parser-only controls |
| Eleven compiled/executed lexical controls | 5 s per compiler, executable and walker | 0 | Every executable prints `1`; fallback is always `needs_context` |
| Typed or-pattern control | 5 s per subprocess | 0 | Separate binder occurrences lack a logical declaration |
| Tiny Dune and local adapter controls | Within 120 s bounded drivers | 0 | False commented module selection; one input application dropped |

The driver commands were `timeout --kill-after=5s 120 python3 review_controls.py` and `timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 supplemental_controls.py`, from the evidence directory. Their successful exits mean the observations were recorded, not package acceptance. No broad acceptance result is inferred from them. The smallest useful next verification is a corrected passing immutable baseline plus focused coherent refusals, followed by controller-scheduled full inventory and two clean serial generation/sealing runs.

Selected SHA-256 identities:

| File | SHA-256 |
|---|---|
| `Makefile` | `08d46b94570dbbe2dba5ff1e2b25909eb70d3f492995c8a828a9a54d2fe42412` |
| `analyzer.ml` | `ebc913761d01ae178dbc1a2e4970d5a65a43297cc0ff9f7b939e039a48b68a0e` |
| `independent_inventory.ml` | `4d305ea6a6e5aaf69e5f92a193e0779a8cdc94396e35b9565183fd2a23dba937` |
| `foundation_analyzer.py` | `9bd5d7b991514b37262bf0e05085f99371f873239a243ef6acf338abaf2d5944` |
| `validate_foundation.py` | `000af2c9fe6634ec9eef54ec9926cb8eee2ec77c37eade61be9cf91a61d268aa` |
| `dune_ownership.py` | `0e28dd8c57e1c02db679dc2541b40347939418bb1dd64b11611b06131810d87b` |
| `shared_adapter.py` | `794f78c29c5c5fa1960bcaa7e7e5eefb87fc39421f220c5debf4a624f4211194` |
| `out/foundation.json` | `13c9d82c11da977d4fbe55c5db9d532b4cae06a82d7c468cf2643e8e13466aa2` |
| `out/inventory.lines` | `24587983125bdd5bde01db37b713445d313496c284d470bae4e911c4b6918040` |
| `out/dune-ownership.json` | `1443865ee4237282fec4abc71206b767b8bfc70155da45deb4b58dab0cd0f16e` |
| `out/hashes-counts-opens.json` | `cac0eaa32cd956a7584abe93d3d213c08e8f06bea4a10801ef6dd4eda2973188` |
| `out/r7a5-receipt.json` | `a6ef0fe1bd34ff2412b52c03101264bcbc1b7c76e89678b618bcd1e698f8f15d` |
| Retained `build/independent_inventory` | `0d700007bc7abfad5f5a491144c908675191ca733fd891c5a5e30c4f614503e1` |
| Fresh `build/independent_inventory` | `031d594db902710f163c36511698883080edf8e898ad95a6fdc78db91a8af1a9` |

All 221 candidate file hashes match before and after review, including tracked and untracked files outside `.git`. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`; its pre-existing tracked modification is preserved. Only this report belongs in the review commit.

Residual dependencies: correct the lane-local candidate, adapter, declarations, evidence comparisons and immutable generation/checking boundary; complete and freshly review shared host-evidence Milestones C–F before claiming accepted lexical/Dune/context/mutation/sealing evidence; then obtain another immutable CardaLog review before R7b. R7b value/call provenance and R7c assertion, outcome, product and migration closure remain separate required packages. No locked language decision needs user clarification for these corrections. This rejection changes no migration status and authorizes no push or deployment.

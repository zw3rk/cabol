**REJECT — PasCard Stage 0 R7 semantic producer, lexical route and independent-checker closure.**

Independent Astra review dated 2026-09-16 of the frozen package at
`/tmp/pascard-baseline-r4-work`, against the R6 rejection preserved in
`lode/critical-review/pascard-stage0-r6-astra-2026-09-16/REVIEW.md` and the active
`GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`.

R7 fixes the three concrete R6 structure/local-module shadow examples and
requires successful Git reads. It does not establish full lexical identity or
source-derived evaluation. Fresh compiler-libs controls still classify local
arithmetic calls as public compiler routes. The generator and checker agree
on stale product bytes after actual pinned source operands change. The public
checker accepts a coordinated argument/result swap and a graph forgery.
These verified blockers reject this bounded R7 milestone.

**Scoped acceptance:** retain the clean immutable package, exact pinned
file/application inventory, unresolved semantic-call labels, structural
callback inventory, deterministic regeneration, and the same 19 producer
expression associations accepted in R6. Retain the repaired R6 shadow
controls and the rejection of missing source boundaries and coordinated
retired-route promotion. None of these results accepts the full lane or
permits Stage 0 exit.

**Frozen identity and review boundary**

| Item | Verified identity |
|---|---|
| Candidate repository HEAD | `2496aab82766a93af8b8850478943f3e2ad3d8d0` |
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| `tests/generated.json` SHA-256 | `2e4fee6b4ed1f00c983f461dc001adbdc23b510e51a1f3f2fa4a14ae9818f5a9` |
| `artifacts/MILESTONE-3-R7-RECEIPT.json` SHA-256 | `043a94f0bada39f6421d504169f3ad20463ae644631771ed4e5d672293579d7a` |
| `artifacts/MILESTONE-3-R7-HANDOFF.json` SHA-256 | `b06e7fe22ae804ef613643ba3be86a8e565d636f5b0c15de86ff42def084b15e` |
| Controller HEAD at review start | `5c1a649469a789894f9a0c6c47ee490ec64b2e8e` |
| Existing dirty migration ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The candidate starts and ends clean. All 27 tracked files match their blobs
at the claimed commit, including the candidate, receipt, handoff, all nine
test modules, shared dry driver and tool sources. All 11 receipt tool hashes
match. The recorded commit therefore **does bind the supplied tracked
artifacts**. The handoff's statement that the directory has no `.git`
metadata and cannot produce a commit is stale and false.

The reviewer copied the tracked package to
`/tmp/pascard-r7-independent-review/work` and rebuilt only its small
compiler-libs inspector. Tests and source mutations ran in reviewer scratch
space. The altered source repositories use real Git commits and inherited
source objects; no Git source read was mocked in the semantic controls.
All candidate tracked hashes and the controller ledger hash remain unchanged.
The pre-existing controller ledger modification, analysis HTML, and another
agent's reconciliation review are preserved. Only this report is committed.

The controller authorized serial lightweight inspector, generation and
checker probes, and expressly excluded the full nine-probe suite and
frontend/Dune/Lean builds. Sampled load fell from 17.83 to 3.81 and later
4.16. No probe was interrupted or timed out. No unrelated process was
signalled. Tool line references below are relative to the frozen candidate.

**Verified inventory and repairs**

| Metric | Value | Accepted meaning |
|---|---:|---|
| Rows / sources / consumers | 235 / 80 / 155 | Pinned file inventory |
| Parsed OCaml hosts / parse errors | 143 / 0 | Physical source parsing |
| Applications / binding-and-application occurrences | 29,273 / 48,959 | Syntactic inventory |
| Unresolved / saturated applications | 29,273 / 0 | No semantic call closure |
| Module aliases / module bindings | 343 / 364 | Emitted lexical records |
| Builder records / source products / producer edges | 1,085 / 19 / 19 | 18 call associations and one direct construction |
| Route entries / refusals | 260 / 6 | Classification inventory, not verified route availability |

Fresh full generation reproduces the frozen candidate byte-for-byte. The
19 product IDs, selected call IDs and source expressions agree exactly with
the retained R6 source audit. B05 selects its actual line-160 construction;
E10 selects the two distinct builders; P3 original selects the real
concatenation and P3 changed selects the line-206 replacement. This preserves
source-span association, not exact invocation or value ownership.

Actual parsed controls now keep the following arithmetic calls non-public:

```ocaml
module Pascard = struct let compile_source x = x + 1 end
module Alias = Pascard
let local_shadow = Alias.compile_source 1
```

The nested structure shadow and `let module P = Arithmetic in ...` controls
also pass, with the valid outer compiler alias restored afterward. A
three-link public alias chain resolves; an unknown arithmetic alias remains
unresolved. These tests use committed source files, the rebuilt inspector
and `ocaml_facts`, not fabricated module rows.

The five supplied lexical/source-boundary tests pass. Additional public CLI
checks reject a missing repository, invalid pin, and a PATH-provided Git
executable that always exits 73. The checker also rejects the coordinated
R6 retired-route promotion after its original refusal is removed. It reports
both route-set and refusal-set drift. The producer-edge multiplicity check
now compares a list against the expected set; this is a source-inspected
repair, not a freshly executed duplicate-edge mutation result.

**Findings requiring correction**

1. **P1 — Lexical module binding remains incomplete and magic spellings can
   establish public routes.**

   This committed, parsed control still emits `public-compile` for the
   arithmetic call inside the functor:

   ```ocaml
   module P = Cabol_pascard.Pascard
   module F (P : sig val compile_source : int -> int end) = struct
     let arithmetic = P.compile_source 41
   end
   let real = P.compile_source "real"
   ```

   The same false promotion occurs for an unpacked first-class module
   `(module P : Arithmetic)`, `open Arithmetic` when it exports a local `P`,
   and `let open Arithmetic in P.compile_source 41`. Positive outer-alias
   controls remain public. The inspector handles structure bindings and
   `Pexp_letmodule` at `ocaml_inventory.ml:142–186`; it does not establish
   the functor-parameter, unpack-pattern or open/include environments.
   The resolver consequently reuses the outer public alias.

   A positive same-name alias control is lost:
   `module P = Cabol_pascard.Pascard; module P = P` becomes unresolved.
   The corresponding `let module P = P in ...` also loses the valid route.
   Alias RHS resolution at `census.py:505–506` uses `visible_start`; this
   can select the binding being defined. The name-only cycle guard cannot
   distinguish successive declarations. A public alias exported through a
   nested structure is instead treated as an opaque local module.

   `census.py:497–500` additionally trusts the spellings `Pascard`, `Parse`,
   `Canonical_v2`, `Surface_bridge` and others without proving their effective
   module identity. In the standalone source repository, the unproved
   `module Alias = Pascard` becomes `Pascard.compile_source` and a public
   route. Unknown spellings outside that allowlist remain unresolved.
   A spelling allowlist is not declaration identity.

   This is also a **public checker failure**, not only a helper finding.
   The full mutated source pin below appends a functor parameter named
   `R7RouteForReview` to an existing host. R7 emits
   `call:test/pascard/test_ox_e11_nongoal_negatives.ml:25226:25260`
   as `Cabol_pascard.Pascard.compile_source`, although the parameter declares
   `int -> int`. The full public checker accepts it because it recomputes
   through the same incomplete resolver. Resolve declaration identities and
   all relevant binders; keep unproved routes unresolved.

2. **P1 — The product evaluators still implement product-ID recipes, and the
   checker trusts candidate-supplied invocation arguments.**

   `census.py:189–270` and `check.py:18–58` read and hash pinned source, then
   choose hand-written constructions by product ID. Several branches use
   hardcoded wrapper text and newline separators. Dynamic values originate
   in the generator's copied recipes or in the candidate's own
   `ordered_arguments`. Product evaluation runs before
   `attach_product_call_provenance` (`census.py:697–698`); AST argument spans
   are attached afterward. They do not supply the evaluator's operands.

   The checker no longer imports the generator's product recipe. Its
   separate implementation repeats the same assumptions, so the claimed
   independence still does not provide independent source semantics.

   The reviewer extracted actual producer expressions at compiler-libs
   application spans, compiled them with OCaml 5.3.0 and `Str`, and executed
   B05, E11 and P3 controls. All three original-source controls match the
   candidate. At real scratch source commits, the extracted OCaml results
   change when source operands change; both Python evaluators retain the
   original bytes.

   The final full-census control uses source pin
   `dac62ba3b70a562a031abf7ed685a7b907a442ae` in
   `/tmp/pascard-r7-independent-review/mutated-source`:

   | Source construction change | Actual extracted OCaml | R7 generator and checker |
   |---|---|---|
   | B05 `String.concat "\n"` becomes `String.concat "\t"` | Tab separators | Old newline-separated output |
   | E11 selected wrapper's `"end."` becomes `"END."` | Uppercase terminal bytes | Old lowercase terminal bytes |
   | P3 replacement `"(ben, 41)"` becomes `"(ben, 42)"` | Payment operand 42 | Old payment operand 41 |

   These changes preserve source byte offsets and the original nonempty
   producer witnesses. Full regeneration retains **19 products and 19
   producer edges**, and creates candidate SHA-256
   `b93773623a50ea1bf6ed7da54ee1d6bd564e6502a8d084bbf54e6f3adefbde48`.
   The public `make check` exits **0** for that candidate and pin. It also
   accepts the false functor route described above. Source hashes changing
   alongside stale results do not establish semantic derivation.

   An earlier control changed E11's `params Context` witness itself. Direct
   extracted evaluation already proved stale results, but full checking
   failed with `IndexError` at `check.py:310` because that product lost its
   producer. That run is **not** counted as an accepted forgery. The final
   control preserves those witnesses and demonstrates the public failure.

   A coordinated replay against the **original frozen source pin** also
   swaps the first/second B05 products' result bytes, valid hashes and
   ordered arguments, then updates their result occurrences and graph
   copies. The checker exits **0**. It evaluates the submitted `selected`
   value instead of proving which invocation the product represents.
   The unchanged candidate passes as the same-fixture positive control.

   Derive constructors, primitive operands and actual/formal bindings from
   pinned ASTs or independent extracted execution. Do not select expected
   bytes by product ID, copied templates or candidate-provided inputs.

3. **P1 — Exact primitive arguments and full graph consistency remain
   unproved.**

   P3 now labels its arguments in the correct order: regexp, replacement,
   source. This is a limited repair. `check.py:239–241` verifies only the
   positions/names; `_product_source` uses the submitted regexp and
   replacement and ignores the submitted source value. The changed-source
   control above demonstrates that the actual replacement operand is not
   reconstructed. The producer argument spans preserve syntax, not values.

   B05 is unchanged from R6: its two-argument `String.concat` has three
   product argument entries, a separator recorded as the two characters
   backslash and `n`, and a list described as “ordered 11 line expressions”
   although the actual list has 12 elements. `selected` is an input to a
   nested construction, not a third primitive argument. Similar separator
   and operand conflation remains in other product recipes. Correct P3
   labels do not close exact ordered-input evidence.

   A single coordinated public-checker probe retained the valid 19 producer
   edges while introducing all four of these defects:

   - a graph product copy with different bytes and a valid matching hash;
   - removal of every graph edge other than the producer relations;
   - the selected B05 builder's literal witness replaced by `[""]`;
   - P3 direct-construction argument spans replaced by `[]`, including its
     graph copy.

   The checker exits **0**. These four defects were tested together; this
   report does not claim four separate checker executions. The unchanged
   candidate is the positive control. Source inspection confirms the gaps:
   builder literals are only checked for list shape (`check.py:249–255`),
   the containment predicate accepts an empty supplied literal (276–278),
   the direct branch omits argument comparison (260–270), and graph checks
   validate IDs and producer relations without matching repeated contents
   or requiring ownership edges (297–315). Compare the full typed graph and
   all pinned literal/argument evidence in both directions.

4. **P2 — The retained tests and freeze metadata still overstate the proof.**

   The new three lexical tests construct module rows directly. They do not
   test compiler-libs extraction or the public checker. The independent
   source tests here show that those passing helpers cover only a subset of
   the required binders. Source-boundary rejection tests prove reads are
   mandatory; they do not prove the values depend on the read expression.
   The handoff's statements “ordered AST arguments” and “independent checker
   replays those source expressions” exceed the verified behavior.

   The commit improves the immutable boundary by binding the complete
   tracked test and shared-driver files, including files omitted from the
   receipt's tool-hash list. It does not bind the asserted raw command logs,
   executed toolchain or an enforced permitted-input boundary. The freeze
   script still copies counters and labels without invoking verification.
   Its `source_derived_product_count` counts hash-field presence. That count
   is not proof of source-derived values. `Makefile` also retains milestone
   default 6 and defaults `OUT` to the older tracked R6 `run-a.json`; the
   explicit R7 handoff correctly selects `tests/generated.json`. Correct
   the stale handoff/defaults and freeze only reviewed evidence.

**Commands and outcomes**

Commands ran from `/tmp/pascard-r7-independent-review/work`. The wrappers
retain exact argv, elapsed time, exit code, stdout and stderr under the
reviewer directory. Every long command used `timeout --kill-after=5s`; the
extracted OCaml compiler and executable children additionally use 30-second
and 10-second subprocess limits. No frontend, Dune, Lean, installed-client
or corpus build ran.

```text
timeout --kill-after=5s 60 make build
  exit 0; rebuilt the inspector from frozen source.
timeout --kill-after=5s 60 python3 -B /tmp/pascard-r7-independent-review/scope_controls.py
  exit 0; 15 source fixtures parsed; observations in scope-results.json.
timeout --kill-after=5s 180 make generate OUT=/tmp/pascard-r7-independent-review/fresh.json
  exit 0; 21.404 s; exact frozen candidate bytes and SHA-256.
timeout --kill-after=5s 120 python3 -B /tmp/pascard-r7-independent-review/source_controls.py
  exit 0; 8.533 s; three original controls agree; three source changes expose stale values.
timeout --kill-after=5s 180 python3 -B /tmp/pascard-r7-independent-review/probes.py baseline
  checker exit 0; 19.693 s inside the runner.
timeout --kill-after=5s 180 python3 -B /tmp/pascard-r7-independent-review/probes.py coherent_swap_results_and_argument_identities graph_and_witness_forgery coherent_promote_unavailable_route
  runner exit 0; it records checker results rather than asserting acceptance.
  swap checker exit 0, 18.894 s: FAILURE TO REJECT.
  graph checker exit 0, 23.569 s: FAILURE TO REJECT.
  retired-route checker exit 1, 23.623 s: expected rejection.
timeout --kill-after=5s 60 python3 -B -m unittest tests.test_lexical_scope tests.test_source_boundary -v
  exit 0; five tests passed; 0.098 s.
timeout --kill-after=5s 60 python3 -B /tmp/pascard-r7-independent-review/boundary_controls.py
  exit 0; public checker exits 1 for missing repo, invalid pin and failing Git.
timeout --kill-after=5s 180 make generate REPO=/tmp/pascard-r7-independent-review/mutated-source PIN=4b80746286e0fc13745bfb64385136ecc6cd0a9d OUT=/tmp/pascard-r7-independent-review/mutated-source-candidate.json
  exit 0; 12.834 s; changed E11 witness leaves 18 producer edges.
timeout --kill-after=5s 180 make check REPO=/tmp/pascard-r7-independent-review/mutated-source PIN=4b80746286e0fc13745bfb64385136ecc6cd0a9d CANDIDATE=/tmp/pascard-r7-independent-review/mutated-source-candidate.json
  make exit 2; 16.680 s; checker IndexError; not accepted-forgery evidence.
timeout --kill-after=5s 180 make generate REPO=/tmp/pascard-r7-independent-review/mutated-source PIN=dac62ba3b70a562a031abf7ed685a7b907a442ae OUT=/tmp/pascard-r7-independent-review/source-with-witnesses.json
  exit 0; 9.054 s; all 19 producer edges retained.
timeout --kill-after=5s 60 python3 -B /tmp/pascard-r7-independent-review/replay_candidate.py
  exit 0; 1.522 s; all three products disagree with extracted OCaml; false functor route present.
timeout --kill-after=5s 180 make check REPO=/tmp/pascard-r7-independent-review/mutated-source PIN=dac62ba3b70a562a031abf7ed685a7b907a442ae CANDIDATE=/tmp/pascard-r7-independent-review/source-with-witnesses.json
  exit 0; 14.271 s: FAILURE TO REJECT stale source values and false public route.
```

Of the nine exact coordinated R6 negative probes, this review freshly runs
argument/result swapping and retired-route promotion. The other seven
(fabricated result, unrelated same-host producer, wrong direct construction,
omitted call with reconciled coverage, forged public callee, wrong callback
argument, removal of all graph edges) remain **unrun and unverified in R7**.
The combined graph probe is additional evidence, not a claim to have rerun
those seven. The source-row identity mutation, standalone duplicate-edge
probe, full mutation module, no-oracle enforcement, full pure-slice suite and
shared-schema dry integration were not rerun under the bounded controller
schedule. No unrun probe is counted as a pass or rejection. Fresh generation
against the frozen bytes establishes deterministic reproduction; the separate
deliberate-drift unit test was not rerun.

**Retained evidence**

Reviewer files are in `/tmp/pascard-r7-independent-review/`. `identity.json`
binds all 27 frozen tracked files; `hashes.json` covers the retained review
scripts, observations, mutated candidates, raw logs and command manifests.
`producer-source-audit.json` retains every selected expression. Both source
mutation commits and all compiled extracted controls remain in scratch.
These files supplement this committed report and do not complete the
candidate's own immutable proof package.

| Evidence | SHA-256 |
|---|---|
| `hashes.json` | `827b3fa2511f1195ac88ff04ecae5b2c0a4421d33e195b5b282e641fd3abcfcd` |
| `identity.json` | `8a5ce465a0ac1e7f036033e5ff9356850911a21fd64bd9a0c3dd7c099609adb5` |
| `scope-results.json` | `2df6aa436e7149d080c9be8336a043b2004d01dd36c4de0859567b44e56f7f7c` |
| `source-control-results.json` | `7544e30c53d18d1002757bde7a5a2618bd1750caed273c41e7ab638ae9a5f8ae` |
| `witness-retained-results.json` | `27098f4633b20249aa421bf50ab4b18f1a5ea6b3f098fa0b80888c19dcb30333` |
| `probes.py` | `5299cdd41228b8aafab2fce437d8e91064109cfcf99cde13eb5a4e6ce3669572` |
| `unchanged.json` | `66675ae8e6ddf963515fdeeb635933fe6ac9e211869b93eb69813ea348124b58` |

**Remaining broader Stage 0 obligations**

- Close lexical declaration identity, exact source evaluation, invocation
  ownership, argument binding and graph/witness consistency. Complete the
  remaining coordinated negative and same-fixture positive controls.
- Resolve actual/formal arguments, closures, labelled/optional parameters,
  partial applications and callback invocations. All 29,273 applications
  currently remain semantically unresolved.
- Complete all finite source constructions, L-P2 alpha-renaming and derived
  products, formatter/reparser outputs and their exact invocation identities.
- Separate source input, source-origin text, parsed/checked/direct AST,
  lowering, artifacts and runtime products with explicit types and producers.
- Replace blanket measured/supported-positive rows with assertion contracts,
  purpose/ABI evidence, source refusals, runtime outcomes, Unit success,
  skipped-tool dependencies and publication evidence.
- Complete Dune transformations, effective module/exception identities,
  generated parser/lexer hosts, installed/copied clients, exact file inputs,
  documentation ownership and a faithful projection of every known consumer.
- Enforce the permitted-input boundary, retain independent source-derived
  controls, complete shared-schema projection and the full reproducible
  freeze, then obtain fresh Astra acceptance before Stage 0 exit.

The clean-break requirement remains unchanged: one canonical PasCard surface
and public route. Historical/retired-source inventory does not authorize
compatibility aliases, adapters, fallback parsers, legacy executable branches
or spelling-based acceptance. This review changes only this report. It does
not accept R7, update the migration ledger, alter the candidate, push or deploy.

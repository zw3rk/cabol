**REJECT — PasCard Stage 0 R4 call, route and producer provenance closure.**

Review date: 2026-09-16. This is an independent review of the frozen bounded
Milestone 4 slice, not a frontend implementation review or overall Stage 0
acceptance. The application inventory is reproducible, but its stronger
resolution, callback, route and producer claims are not proved. Seven coherent
invalid mutations pass the purported independent checker.

The prior bounded partial remains preserved: 19 finite source products, 16
L-P2 specimens and five pure-slice control groups. Their presence does not
qualify the new provenance edges. Do not integrate this R4 candidate as accepted
evidence or mark the remaining PasCard census obligations closed.

**Frozen identity and scope**

- Controller branch at review start:
  `integration/four-language-completion-20260908`.
- Controller HEAD at review start:
  `82652aaef9f8f3faa22a553d79473da28c80b17b`.
- Source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Candidate: `/tmp/pascard-baseline-r4-work/run-a.json`, SHA-256
  `f5d1ab47395ad8625004ff84a5584ecc717c19aea0e6c3bcc6cc01490ff52001`.
- Receipt: `/tmp/pascard-baseline-r4-receipt.json`, SHA-256
  `9c2cf7d13ca904ef0feb582d54945c6075ecadda77ebc07b9aa988c8290f6f22`.
- Handoff: `artifacts/MILESTONE-3-R4-HANDOFF.json` beneath the candidate root,
  SHA-256 `acba541448bd9c3ad675f5001e6f3d6cbede1388c45cfde85fccdb157d67c17a`.
- Shared checker commit: `4165d737020635cc9ba6d8843b897ef8ef87382a`;
  `scripts/test/family/check_locked_surface_migration_ledger.py` at that commit
  hashes to `5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d`.
- Controller ledger was already modified at review start. Its SHA-256 remains
  `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
  It was not edited or staged by this review.

Authority: the active five-language locked-surface migration goal and the R4
work order retained in
`lode/critical-review/pascard-stage0-census-r4-design-astra-2026-09-15/REVIEW.md`.
All repository source references below mean the source commit above. Tool
references mean files beneath `/tmp/pascard-baseline-r4-work/`.

The receipt's five tool hashes match the reviewed bytes:

| Tool | SHA-256 |
|---|---|
| `Makefile` | `c48c28efefa643ccdfc658dea665715baf41389fa43dcf2a7eed34cb94c89bc3` |
| `src/census.py` | `10728a9b6d28774e00676107f3d9309ba189e5008523e7d31027f48ed1a35369` |
| `src/check.py` | `a7a45ec86abcb8124af287b3e9722fed0a812c79b97e88cdac1a748af67504b3` |
| `src/ocaml_inventory.ml` | `03fb777de1a55ec486db4ed9d38368c1f75d8645e8d9e909388f34565eb95655` |
| `tests/test_inventory.py` | `8e6a37a99b809d1cbd0d5393f949391f496a2e959828cde6c7c8e004c0b594a0` |

Additional reviewed tools are not pinned by that receipt:

| Tool | SHA-256 |
|---|---|
| `check/shared_dry.py` | `949f5abd6b0205b35233aa8bd0d29f924c9f95f98976278265854e25ea4f1eb0` |
| `artifacts/freeze_milestone.py` | `2775e25178d94a15fbcd80bf1322d17635fb136cd12341548e877f8f7d034899` |
| `tests/test_mutations.py` | `ff38012b95614d73160313d1ee0df2fbf659f5f6fbd48c619790f11d9df27ae8` |
| `tests/test_no_oracle.py` | `dfca7fce3434f9216d0b7f08f2904dad83e3d4b6f37fad0bcf8a5273c2141210` |
| `tests/test_l_p2_pure_slice.py` | `863a428c31429d804de77fed6ca077dead91f5a3b623a8fd715b1ad519eb7f57` |
| `tests/test_named_pure_slices.py` | `92bd0cb8828b36ebaca62c1c8456812af8eb32caba8bde7594c852c185fc9c93` |
| `tests/test_required_source_slices.py` | `687f3a441a63e960f8ac4b03bf01fd418ecf0f2f1571a3609bbf2032878f19c1` |

**Findings requiring correction**

1. **P1 — Syntactic names are reported as resolved calls and routes.**
   `ocaml_inventory.ml:9–76` renders `Longident` spelling and applies fixed
   arity/callback tables. It does not resolve declarations, lexical scopes,
   module aliases, opens, includes, optional defaults, partial applications or
   effective compilation units. `census.py:259–268` correctly labels the raw
   field `syntactic-longident`, but the receipt upgrades it to
   `resolved_saturated_call_context_count`. The work order expressly requires
   declaration resolution before primitive identification.

   A scratch control with local `module String = struct let concat x y z =
   x + y + z end` reports the partial `String.concat 1 2` as `saturated`.
   `module L = Stdlib.List; L.map succ [1]` remains `unresolved`. A local
   arithmetic function named `Pascard.compile_source` is classified
   `public-compile` by `route_role` despite having no product relationship.
   These are executed analyzer controls, not inferred possible failures.

   The route projection at `census.py:327–343` is a spelling table over AST
   applications. It avoids comment-only matches for this table, but still
   misses real aliases. For example,
   `test/pascard/test_l27_parse_state_isolation.ml:25` declares
   `module P = Cabol_pascard.Pascard`; its public calls at lines 59–61, 69–71
   and 78–83 produce no route evidence. `test_p3_surface_core.ml:10` similarly
   aliases the public facade to `Smoke`, whose calls are omitted.

   Conversely, the route count includes
   `test/pascard/retired_private_smoke_v1_client.ml:12` as `legacy-compile`.
   This is an intentionally unavailable installed API probe. The owning test
   at `test_ox_e01_e03_e09_route_consolidation.ml:788–815` requires its OCaml
   compile/link failure. A parsed reference in that client does not establish
   an executable compiler route. The 335 entries are spelling-selected AST
   applications, not 335 observed public/parser executions or a complete
   resolved route graph.

   Required repair: retain the useful syntactic inventory, add scoped
   declaration and effective-unit identities, and derive route ownership from
   interfaces, Dune exposure and actual call flow. Keep unreachable/refused
   client references separate from executable routes and executed outcomes.

2. **P1 — Fold callbacks point at the wrong argument.**
   `ocaml_inventory.ml:64–72` assigns callback position 1 to both
   `List.fold_left` and `List.fold_right`. Both take the function at position
   0. The candidate contains 38 `fold_left` and four `fold_right` callback
   records with this rule.

   Exact example: `src/pascard/assign.ml:25–27`, call ID
   `call:src/pascard/assign.ml:847:936`, is
   `List.fold_left (fun acc a -> S.union acc (free_vars_expr a)) S.empty args`.
   The callback record points to `S.empty` at bytes 924–931 instead of the
   lambda at bytes 870–915. The 904 count therefore includes incorrect
   callback provenance. A scratch standard fold independently reproduces it.

   Required repair: derive positions from resolved function contracts, retain
   the actual callback declaration/closure identity and invocation bindings,
   and test every supported higher-order primitive with positive and negative
   controls. Correcting this table entry alone does not resolve finding 1.

3. **P1 — Producer links are proximity matches and cross-wire products.**
   `census.py:348–368` finds every matching function spelling whose call begins
   inside a hardcoded line range. It does not trace a product's result binding
   or argument flow. This already produces false edges in the frozen source:

   | Products | Claimed producers | Source truth |
   |---|---|---|
   | Both `ox-e10:arbitrary_precision*` | Both `String.concat` calls at lines 81 and 98 and both formatting calls at 85 and 102 | Separate positive and negative declarations in `test_ox_e10_subranges.ml` |
   | Both `ox-e11:wrap:*` | Both calls at lines 71 and 75 | Separate `wrap` and `wrap_v1` bodies in `test_ox_e11_nongoal_negatives.ml` |
   | Both `threshold-v2:huge:*` | Both calls at lines 771 and 776 | Separate positive and negative inputs in `test_threshold_v2.ml` |

   Repeated B05, target-word and six-purpose products share a syntactic
   application ID without a resolved invocation/iteration identity. Their
   hand-authored argument records are not proof of the binding at that call.
   The graph does not distinguish immediate result producers from nested
   dependencies.

   `p3:fc01:original` receives `direct-construction` merely because no operation
   name matches. Its source is a chain of `^` applications at
   `test_p3_surface_core.ml:186–194`; no exact construction node or declared
   result type is cited. Defaulting every unmatched product to direct
   construction cannot prove that classification. All 19 byte records remain
   present, but 18 nonempty producer lists and one fallback classification do
   not prove 19 correct producers.

   Required repair: exact construction/result identities, argument and branch
   bindings, separate invocation instances and dependency edges; no line/name
   proximity inference. Direct construction needs its own positive evidence.

4. **P1 — The checker accepts coherent provenance falsification.**
   `check.py:83–111` checks self-consistent byte hashes, field shapes, ranges,
   known enum values and membership in the candidate's own ID set. It does
   not independently parse application coverage, resolve targets, replay
   products against source, verify callback positions/saturation, enforce
   producer ownership, or reconcile graph edges. Route evidence only needs an
   existing call ID, nonempty role and fixed evidence string. The test at
   `tests/test_mutations.py:37–42` changes saturation to the invalid enum
   `invented`; it does not test a plausible but false semantic fact.

   Reviewer probes used the frozen checker executable source and untouched
   pinned Git bytes. Source-result mutations moved the bytes, hash and length
   together. Graph copies/edges were updated for product and call mutations.
   Results:

   | Probe | Required checker exit | Actual exit |
   |---|---:|---:|
   | Unchanged candidate, canonical serialization | 0 | 0 |
   | Correct first fold callback to argument 0 | 0 | 0 |
   | Swap B05 `first`/`second` result bytes and identities | nonzero | 0 |
   | Attach B05 source producer to an unrelated `assign.ml` fold | nonzero | 0 |
   | Remove every call producer and classify all 19 as direct construction | nonzero | 0 |
   | Omit one application call and its graph node/edges | nonzero | 0 |
   | Add a public-compile route for `List.fold_left` | nonzero | 0 |
   | Point the fold callback at argument 2 | nonzero | 0 |
   | Label a three-argument fold partial-or-overapplied | nonzero | 0 |

   Every invocation prints `independent PasCard census check: PASS (235 rows,
   80 sources, 143 OCaml hosts)`. Independent implementation files alone do
   not make the semantic validation independent. The shared-schema dry driver
   only audits row/schema fields and cannot repair this missing proof check.

   Required repair: independently derive source-supported call/product facts
   and exact coverage, validate bidirectional graph integrity, and reject all
   seven attacks while accepting valid corrections. Do not solve this by
   comparing the candidate to an analyzer-produced expected report.

5. **P2 — Determinism, no-oracle and tool-freeze claims exceed the gates.**
   `census.py:472–474` runs generation twice in one process and only prints a
   Boolean. It returns success when the outputs differ. An isolated control
   replacing `generate` with a function that writes different bytes produced
   `deterministic False`, returned `None`, and exited 0. The Make target would
   therefore pass that failure.

   `census.py:445–448` also reads `preflight.json` from the mutable checkout,
   outside `git show PIN:PATH`, to set `reviewed_base`. The claimed pinned-tree
   input boundary is incomplete. `tests/test_no_oracle.py` only forbids four
   literal filename strings in two Python files; it does not restrict reads.
   The no-oracle test passes, but that does not establish a prohibited-read
   boundary or source-independent classification. Several pure controls in
   `test_required_source_slices.py` hand-copy the same constructors/constants
   as the producer, so agreement is weaker than replay of extracted source.

   `freeze_milestone.py` copies candidate counts into a receipt; it neither
   invokes verification nor pins all checker, mutation, pure-slice, dry-driver
   and freeze tools or command logs. The reported 21-test run and deterministic
   generation were not accompanied by retained raw logs in the handoff tree.

   Required repair: two fresh generator processes with isolated state,
   nonzero exit on drift, pinned/declared auxiliary inputs, enforced old-report
   read exclusion, source-extracted independent controls, and a complete
   toolchain/tool/log manifest. Do not present a schema-only dry pass as
   provenance acceptance.

**Metric audit and commands actually run**

I rebuilt the exact hashed OCaml inspector in a separate scratch directory,
materialized all 143 owned `.ml`/`.mli` hosts with `git show PIN:PATH`, and ran
the inspector there. Toolchain: OCaml 5.3.0 from
`/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/lib/ocaml`, using the
existing Nix environment. No Dune, frontend, corpus or heavyweight build ran.

| Metric | Independent result | Qualification |
|---|---:|---|
| Owned rows / Pascal source files / OCaml hosts | 235 / 80 / 143 | Pinned identities checked; host parse succeeds |
| AST applications / binding-and-application occurrences | 29,273 / 48,959 | Reproduced from pinned bytes; every candidate application tuple matches |
| Saturated labels / calls with callback records | 1,692 / 904 | Reproduced labels; semantic resolution is rejected above |
| Route entries / roles | 335 / 8 | Candidate count agrees; spelling projection is incomplete and unqualified |
| Finite products / nonempty producer lists / direct labels | 19 / 18 / 1 | Candidate structure agrees; producer correctness rejected |
| L-P2 specimens / pure-slice groups | 16 / 5 | Prior retained bounded evidence; not full source closure |
| Builder-operation records | 1,183 | `census.py:390–395` is a regex occurrence scan, not 1,183 replayed builders |
| Effective-host records | 16 | Present; full scoped/generated-host proof remains open |
| Tests claimed in handoff | 21 | Worker report; full suite not rerun during this review |

Commands and outcomes:

```text
timeout --kill-after=5s 120 python3 -B /tmp/pascard-r4-independent-review/replay_ast.py
  exit 0; exact source/tool replay and identity controls described above.
  Its ocamlfind/ocamlopt build and each helper run had a 30-second subprocess bound.

timeout --kill-after=5s 300 python3 -B /tmp/pascard-r4-independent-review/probes.py
  exit 0; nine probes completed in 129.567 seconds in total.
  Each frozen check.py invocation had a 60-second subprocess bound.
  Seven invalid candidates were wrongly accepted; the harness exit is not acceptance.

timeout --kill-after=5s 30 python3 -B tests/test_no_oracle.py
  exit 0; one test passed in 0.001 seconds, with the limited meaning stated above.
```

Each checker invocation in the probe runner is:

```text
python3 -B /tmp/pascard-baseline-r4-work/src/check.py \
  --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r4-independent-review/<probe-name>.json
```

Retained reviewer evidence is under `/tmp/pascard-r4-independent-review/`:

| File | SHA-256 |
|---|---|
| `probes.py` | `8f247b036d427c1ed248b93a025ab24adee20da22a0a8983fdeb469d4966dbef` |
| `results.json` | `71a509845477bc84815dacbca94104284f1819a2cb6c56429e380f353e4d9984` |
| `replay_ast.py` | `ffd8356e5e03f96a32df973e3eea2a3d9bde5896a1e1898c78c5e06cee15f3b5` |
| `ast-results.json` | `35387d4a0a9ab58b34ed91416763219ca6e8cbf05c4754df1417093b43aca2c4` |
| `reviewed-tool-hashes.json` | `8d81f6e406ded0c822edf9a0158e333f6b66c62d5517ccf1c516504da63f122b` |

Full candidate generation, the 21-test suite, builder replay, full mutation
suite, shared-schema dry integration and real two-run determinism were not
rerun. The controller's schema suite was active, the task required lightweight
checks, and these focused failures already decide this slice. The smallest
useful next check is the corrected focused provenance suite with the seven
semantic attacks above, followed by a fresh frozen candidate review.

**Remaining unclosed PasCard Stage 0 obligations**

- Correct the five findings above, including scoped bindings, saturated and
  callback invocations, exact source/product producers, truthful routes and
  independent semantic checking.
- Complete all finite source construction, L-P2 alpha-renaming and derived
  products, formatter/reparser outputs and their exact invocation bindings.
- Distinguish parsed, checked, lowering, source-origin, directly constructed
  AST, artifact and runtime products with exact declared types and producers.
- Classify assertion contracts and separate source refusal, lowering refusal,
  runtime rejection, successful Unit, skipped external tools and publication
  outcomes. Record purpose and ABI from exact evidence rather than host-wide
  defaults. The current rows still contain blanket measured/positive claims.
- Complete Dune transformations, generated parser/lexer action hosts, module
  and exception identities, copied/installed clients, generated OCaml probes,
  exact file inputs, documentation containers and public/installed ownership.
- Preserve every known source consumer in a faithful checked projection, with
  exact owned dependencies where evidence remains unavailable; no obligation
  may disappear into a generic row or summary count.
- Run the full paired adversarial/correction sequence, enforced no-oracle
  sequence, fresh-process deterministic generation, faithful shared-schema dry
  integration, complete immutable freeze and fresh independent Astra review.

The clean-break rule remains in force: migrate supported behavior to one
canonical Pascal form. Baseline v1/v2 inputs and retired-probe references are
migration evidence, not permission to retain aliases, fallback routes or dual
live fixtures. This review changes no frontend, source fixture, canonical
syntax, candidate, receipt or ledger. Only this report is committed. No push
or deployment is authorized or performed.

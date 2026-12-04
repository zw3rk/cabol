**REJECT — PasCard Stage 0 R5 producer, scoped-route and independent-checker closure.**

Review date: 2026-09-16. This is an independent review of the frozen R5
package against the prior R4 rejection. It is not overall Stage 0 acceptance.
The seven original invalid mutations now fail, but stronger coordinated
forgeries still pass. The frozen candidate itself contains incorrect producer
edges. Do not integrate those edges as accepted provenance or close the lane.

**Scoped partial acceptance:** retain the exact pinned file/application
inventory, the explicit unresolved-call classification, corrected structural
lambda arguments, the previously bounded finite-value evidence, and the
fresh-process determinism repair. These facts are useful and independently
reproduced. They do not establish saturated invocations, resolved declarations,
exact product ownership, executable routes, or full source closure.

**Frozen identity and authority**

- Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Candidate: `/tmp/pascard-baseline-r4-work/run-a.json`, SHA-256
  `ea18bc36327ff96d9053a71cbd38814570bb73aabbc357be71f576fe6f4a9346`.
- Receipt: `/tmp/pascard-baseline-r5-receipt.json`, SHA-256
  `5e618c56e55c26b6c1f92e0689e88bce6c50e86124e4f467d3d2c89289322c5f`.
- Handoff: `artifacts/MILESTONE-3-R5-HANDOFF.json` under the candidate root,
  SHA-256 `f56ebf07e4019f14491e1cf7d796252074a0428f82043ff82bd5824997f3a9d1`.
- Controller branch: `integration/four-language-completion-20260908`.
  First recorded HEAD: `5961ef77b93fd6ffb99c7993b55be861beb8210e`.
- The controller ledger was already modified. Its SHA-256 is unchanged:
  `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
  This review neither edits nor stages it.

Authority is the active
`lode/language-family/GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`,
the retained R4 work order in
`lode/critical-review/pascard-stage0-census-r4-design-astra-2026-09-15/REVIEW.md`,
and the prior rejection in
`lode/critical-review/pascard-stage0-r4-astra-2026-09-16/REVIEW.md`.
Tool line references below are relative to `/tmp/pascard-baseline-r4-work/`.
Repository source references mean the frozen source pin.

All eight receipt tool hashes match the reviewed bytes:

| Tool | SHA-256 |
|---|---|
| `Makefile` | `b7876833082ee99c3426c1c0d29a69128a91a9c1142b2b46496683d78d970de7` |
| `src/census.py` | `4cf96d2f4b572d625568f31b63e8a6ffa4cc249cbaa51c556430d9cb81ebff68` |
| `src/check.py` | `666a2d0dca33cc660a5d66ebe134d8aee87dcccb1a3da71e149df92d7bbccebe` |
| `src/ocaml_inventory.ml` | `464fd38dfddae9accf325b281f9f9ef634e68b607e84cfc3f1068bd53743c412` |
| `tests/test_inventory.py` | `8685572f06435ff9e13a808dc96b2f234e0da0764df563e601e164e3ee34d776` |
| `tests/test_mutations.py` | `d13dba2f9c7716b47070e05e5028b628f8a36008d0b2921268831e785a6ba069` |
| `tests/test_determinism.py` | `33fefc1341062cae50ba1bf5e601686f9b226fddaf8e835c92c40b91dc813607` |
| `artifacts/freeze_milestone.py` | `b556abe6d97370661ff548fd8e428f8893963b5f5cabf27c4566aaa36dc76a0b` |

The shared checker pin remains `4165d737020635cc9ba6d8843b897ef8ef87382a`,
with declared SHA-256
`5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d`.
A shared-schema pass would not establish the missing provenance proofs.

**Verified repairs and metric qualifications**

The reviewer rebuilt the exact OCaml inspector in separate scratch space and
parsed all 143 hosts from `git show PIN:PATH`. Every application location and
original syntactic callee matches the candidate. Every structural lambda
candidate also matches the fresh AST output.

| Metric | Verified value | Accepted meaning |
|---|---:|---|
| Owned rows / Pascal files / other consumers | 235 / 80 / 155 | Exact pinned identities and denominator |
| Parsed OCaml hosts / parse errors | 143 / 0 | Physical `.ml` and `.mli` parsing |
| Applications / binding-and-application occurrences | 29,273 / 48,959 | Syntactic AST occurrences |
| Unresolved / saturated application labels | 29,273 / 0 | Honest semantic non-resolution |
| Calls with lambda candidates / lambda candidates | 1,258 / 1,308 | Argument syntax, not callback invocations |
| Fold lambda candidates at argument 0 | 36 `fold_left`, 4 `fold_right` | Correct structural argument positions |
| Builder-operation records | 1,085 | Real AST application spans selected by callee spelling |
| Finite source products | 19 | Retained bounded values; producer closure rejected |
| Products labelled resolved / direct | 18 / 1 | Candidate labels, not accepted semantic resolution |
| Claimed call-to-product edges | 751 | Includes false edges described below |
| Route entries / module aliases / refusal entries | 262 / 343 / 6 | Present in the candidate; scope and availability incomplete |
| L-P2 specimens / pure-slice control groups | 16 / 5 | Prior bounded value evidence retained; all five control tests pass |
| Effective-host records | 16 | Present; effective-unit closure remains open |

The handoff's `structural_callback_candidates: 1258` and receipt's
`callback_candidate_count: 1258` count **calls containing candidates**. They
must not be reported as the number of lambda-argument records, which is 1,308.
Identifier-valued function arguments are not proved callback invocations.

R5 removes the old nonzero saturated-call claim. The inspector emits
`unresolved`, the generator preserves that classification, and the checker
rejects any other saturation label. A shadowed three-argument `String.concat`
partially applied to two arguments now remains unresolved. That repair is
accepted. The separate `resolved-call` producer labels and claimed scoped
route identities remain overstated for the reasons below.

The simple aliases from the R4 report are now represented: the l27 host has
12 route entries, and the P3 host has 17. The six retired-client application
references are separated into `route_refusals`. Their owning source tests
require installed compilation/link refusal; no installed build was rerun here.
That separation is useful, but filename selection is not an availability proof.

**Findings requiring correction**

1. **P1 — Literal matching still attaches unrelated source producers.**

   `census.py:392–393` accepts a witness when either string contains the
   other. Most `String.concat` builders contain an empty final component, so
   `"" in wanted` makes every desired literal match. The checker repeats the
   same predicate at `check.py:140–142`.

   This is already wrong in the untouched candidate:

   | Product group | Producer IDs per product | Concrete false ownership |
   |---|---:|---|
   | Both B05 redeemer selections | 3 | Also owns `RecordOccurrences` at line 84 and `NarrowOccurrences` at line 137 |
   | Both OX-E10 large bounds | 24 | Also owns `BoundedVesting`, `ReversedDeadline`, `SingletonRange`, and the opposite-sign source |
   | Both OX-E11 wrappers | 13 | Owns both wrapper declarations and unrelated later test inputs |
   | Each target, purpose and scalar-expression product | 74 | Owns unrelated `String.concat` calls across `test_pascard.ml` |
   | Both threshold huge integers | 2 | Positive and negative constructions remain cross-wired |

   For example, `b05:redeemer-membership:first` includes
   `call:test/pascard/test_b05_source_occurrences.ml:4601:5002`, whose exact
   AST expression starts with `program RecordOccurrences;`. Its real builder
   is `call:test/pascard/test_b05_source_occurrences.ml:8962:9299`, at line 160.
   Eighteen nonempty producer lists represent 751 edges, not 18 proved
   immediate producers.

   The move from line-window matching to exact call IDs improves location
   identity. It does not establish data flow. `finite_source_products` still
   constructs its outputs from copied Python literals and named recipes;
   `repo` and `pin` do not drive that function's evaluation. Builder selection
   uses a fixed spelling set at `census.py:465–468`. Literal extraction is a
   regex over the call's source substring, followed by Python
   `ast.literal_eval`, rather than traversal of OCaml literal nodes.

   The direct P3 candidate now cites an actual concatenation expression at
   bytes 7762–8032, line 187. That is a useful positive witness. Its selection
   still special-cases the product ID and chooses a largest matching span;
   `check.py:129–132` accepts any single `^` application in that host. The
   reviewer replaced it with diagnostic assembly
   `call:test/pascard/test_p3_surface_core.ml:535:608`, which constructs
   `label ^ ": " ^ String.concat " | " ...`, and the checker passed.

   Required repair: bind each result to its actual expression and value
   declaration, trace ordered arguments and dependency expressions, and keep
   invocation instances distinct from shared syntax. Empty-string handling
   alone is insufficient. Resolve primitive declarations before claiming
   their semantics; otherwise label the edges as unproved candidates.

2. **P1 — Whole-file alias substitution is labelled scoped resolution.**

   `census.py:307–320` builds one dictionary from every module alias in a
   physical file. It neither respects declaration order nor enters/leaves
   nested scopes. It performs only one substitution. `route_role` remains a
   spelling projection.

   Executed controls show all three failures:

   - A local arithmetic module named `Pascard`, followed by
     `module Alias = Pascard`, turns `Alias.compile_source 1` into a claimed
     `public-compile` route with `resolution: scoped-module-alias`.
   - With outer `module P = Cabol_pascard.Pascard` and inner
     `module P = Arithmetic`, calls before and after the inner module are
     both rewritten to `Arithmetic.compile_source`. The inner alias escapes
     its scope and retroactively changes preceding calls.
   - `module P = Cabol_pascard.Pascard; module Q = P` leaves
     `Q.compile_source` at `P.compile_source`, omitting the public route.

   The 343 alias occurrences are real. They are not 343 resolved scoped
   bindings. Qualified spelling also does not establish effective Dune
   exposure, a declaration's type, saturation, or executable availability.

   `census.py:454–457` classifies unavailable references by `"retired_" in p`.
   The checker only checks the supplied refusal status and call membership.
   Moving the retired `compile_source ~surface_version:P.V1` reference into
   public route evidence passes. Its unavailable API argument remains in the
   pinned bytes. No interface or installation proof is consulted.

   Required repair: lexical module/value scopes, transitive alias resolution
   with declaration identities, and effective-unit/interface ownership. Keep
   observed executions, available references and intentional refusal probes
   distinct. Retain unresolved dependencies where those proofs are absent.

3. **P1 — The checker rejects the old attacks but accepts coordinated false facts.**

   `check.py` reads pinned source bytes for file identity. It does not
   independently parse their applications or evaluate their products.
   Application coverage at lines 164–165 trusts the candidate's own
   `host_facts`; callback validation compares two candidate fields; product
   validation checks hashes and substrings; route validation checks spelling
   and the candidate's resolution label. Graph validation checks membership,
   not required edges or agreement between repeated records.

   Original R4 probes were ported to R5 field names. Product/call graph
   copies and applicable edges were updated together. Results:

   | Probe | Required exit | Actual exit |
   |---|---:|---:|
   | Unchanged candidate, canonical serialization | 0 | 0 |
   | Correct fold callback at argument 0 | 0 | 0 |
   | Swap B05 result bytes/hash/length | nonzero | 1 |
   | Attach B05 to an unrelated `assign.ml` fold | nonzero | 1 |
   | Demote all 19 products to direct construction | nonzero | 1 |
   | Omit one application and its graph node/edges | nonzero | 1 |
   | Add a public route for an unchanged fold | nonzero | 1 |
   | Point the fold callback at argument 2 | nonzero | 1 |
   | Claim the fold is partial-or-overapplied | nonzero | 1 |

   These targeted repairs are real. The following stronger invalid candidates
   all return exit 0 and print the normal independent-check PASS message:

   | Coordinated mutation | Why the candidate is false |
   |---|---|
   | Swap B05 results **and** argument identities | The `first` product now records the `second` invocation |
   | Prepend fabricated text and recompute result hash/length | Result bytes are not produced by the pinned builder |
   | Retain only B05's unrelated `RecordOccurrences` producer | Same-host spelling and empty literal pass without ownership |
   | Substitute another P3 `^` call for direct-construction evidence | The cited expression does not construct the claimed result |
   | Omit a call, occurrence and graph records; decrement all copied host counters | Candidate-controlled coverage conceals a real AST application |
   | Rename an `assign.ml` fold to `Cabol_pascard.Pascard.compile_source` and qualify it | Source bytes still call `List.fold_left` |
   | Relabel fold argument 2 as a lambda and move the callback there | The pinned argument is `args`, not a lambda |
   | Promote a retired unavailable API application into public route evidence | The source still uses removed `surface_version` syntax |
   | Delete every product-graph edge | Required ownership and production relationships disappear |

   Required repair: independently derive source facts and exact application
   coverage, validate result bytes and invocation bindings, and enforce
   bidirectional graph agreement. Do not compare against an analyzer-produced
   expected report. Test plausible coherent forgeries and valid corrections,
   not just invalid enums or isolated inconsistent fields.

4. **P2 — The immutable proof package and enforced no-oracle gate remain incomplete.**

   The mutable `preflight.json` read is removed: `reviewed_base` now equals
   the source pin. Reviewer-audited fresh generation reproduces the exact
   frozen candidate SHA. It records 1,624 Python audit events, including 714
   subprocess launches, and observes no prohibited old-ledger, preflight or
   review reads. The audit covers the producer process and child arguments;
   it is not an OS sandbox for arbitrary child reads.

   `tests/test_no_oracle.py` is unchanged. It still forbids four literal
   filename strings in two Python files. That passing test is not an enforced
   input boundary. The three source-extracted control groups are L-P2,
   script-record and E10. The E11/B05 and P3/threshold controls still use
   hand-copied constructors, as in R4. Their passes establish agreement with
   those copied controls, not independent ownership or source-slice extraction.

   The receipt now pins eight tools, but omits the no-oracle test, all three
   pure-slice test files, and the shared dry driver. `freeze_milestone.py`
   still copies counts without invoking verification. The handoff has command
   summaries but no complete hashed raw-command log manifest. The present
   reviewer logs supplement this review; they do not turn the handoff into a
   complete immutable proof package.

   Required repair: declare and enforce permitted inputs, extract the remaining
   independent controls from pinned source, and freeze the complete checker,
   test, driver, toolchain and raw-log set. Keep schema qualification separate
   from semantic acceptance.

**Determinism repair accepted**

`census.py:551–558` now launches two fresh generator processes and exits 1 on
different output bytes. Both the equal-run positive and deliberate-drift
negative pass. The reviewer also regenerated through its separately rebuilt
inspector and obtained the exact frozen candidate SHA. The R4 success-on-drift
blocker and mutable-preflight input are repaired. This does not repair the
independent semantic checker.

**Commands and evidence**

No Dune, frontend, corpus, installed-package, Lean or heavyweight build ran.
The only compiled artifacts were the small compiler-libs inspector and bounded
pure OCaml construction controls. Toolchain: OCaml 5.3.0 from
`/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/lib/ocaml`.

```text
timeout --kill-after=5s 120 python3 -B /tmp/pascard-r5-independent-review/replay_ast.py
  exit 0; 143 pinned hosts, exact syntactic application and callback checks,
  and scoped-alias/shadowing controls. Each compiler/helper process bounded to 30 s.

timeout --kill-after=5s 900 python3 -B /tmp/pascard-r5-independent-review/probes.py
  exit 0; baseline, valid correction, seven R4 attacks and stronger controls.
  18 checker invocations took 199.296 s in total.
  Each frozen checker invocation bounded to 60 s. Harness exit is not acceptance.

timeout --kill-after=5s 90 python3 -B /tmp/pascard-r5-independent-review/probes.py coherent_unrelated_same_host_producer
  exit 0; checker wrongly accepts the unrelated line-84 RecordOccurrences call
  in 6.596 s.
  The first harness run selected the valid line-160 builder for this case;
  that first observation is a positive control, not a failed rejection test.

timeout --kill-after=5s 360 python3 -B -m unittest \
  tests.test_determinism tests.test_l_p2_pure_slice \
  tests.test_named_pure_slices tests.test_required_source_slices \
  tests.test_no_oracle -v
  exit 0; 8 tests passed in 102.459 s, from the frozen candidate root.
  tests/generated.json was byte-identical to the frozen run-a.json.

timeout --kill-after=5s 120 python3 -B /tmp/pascard-r5-independent-review/audit_generate.py
  exit 0; fresh generation equals frozen SHA; no prohibited parent reads observed.
```

The probe runner calls the untouched frozen checker as follows:

```text
python3 -B /tmp/pascard-baseline-r4-work/src/check.py \
  --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r5-independent-review/probe-candidate.json
```

The complete 23-test suite, shared-schema dry integration and installed route
failure builds were not rerun. Focused source/AST, checker, construction and
determinism tests decide this review without unrelated builds. The smallest
useful next check is a source-derived producer/route checker against the
coordinated mutation table, followed by a fresh immutable review.

Reviewer evidence remains under `/tmp/pascard-r5-independent-review/`:

| File | SHA-256 |
|---|---|
| `replay_ast.py` | `5f255b0629c7df86924376214739f9e936894fc5b4e86633b497aef8fc86fe15` |
| `ast-results.json` | `519577a89c62995a149de88273fced28616981024409f5e68f27b58546dfea4b` |
| `probes.py` | `616984ec09ce123fdc2bb68327192f8f42425edc147936a5ff8fa9c76f17675a` |
| `results.json` | `12b95478c3fb34769087c469d89ba77b9992900581750dce5b474118233b1811` |
| `results-extra.json` | `23c6bec9946123ed389590832e74dbc5780097bce8fef51481bea4351ca69ad1` |
| `metrics.json` | `305da33772fb99b2b8fb861a7d052f16e413a7957e50a18745aa530f79dcb114` |
| `audit_generate.py` | `645bf876b11fc42ee15ddf68d312947a7404ff51251f3c4433d8a83a2f0ac097` |
| `audit-events.json` | `a911be42d160221c83c4345a9752a2858f878de53bf59fe42d86a3069d852a97` |
| `audit-results.json` | `8781c4701377b97c458e38adbf67607ed445fa2760999268f133251111a38718` |
| `focused-tests.log` | `b2418773f4770a4156e8ce91c5f4c1f1c2100d501c86fc633edd1ec184a62179` |
| `hashes.json` | `6dd2911e216858f66414e73c8e6d19691a275cf051d4ec4e57ed5800d3b92b6c` |

**Remaining Stage 0 obligations**

- Correct the false producer edges, scoped alias resolution and independent
  checker failures above. Resolve actual/formal arguments, closures, labelled
  and optional parameters, partial applications and callback invocation
  identities before claiming semantic call closure.
- Complete all finite source constructions, L-P2 alpha-renaming and derived
  products, formatter/reparser outputs and exact invocation bindings.
- Separate source input, source-origin text, parsed/checked/direct AST,
  lowering, artifact and runtime products with exact types and producers.
- Replace blanket `measured` and `supported-positive` classifications with
  exact assertion contracts, purposes, ABIs, source/lowering refusals, runtime
  outcomes, Unit success, skipped external tools and publication evidence.
- Complete Dune transformations, effective module/exception identities,
  generated lexer/parser action hosts, copied/installed clients, generated
  probes, exact file inputs and documentation/public ownership.
- Preserve every known consumer in a faithful checked projection with owned
  dependencies for unavailable evidence. No obligation may disappear into a
  generic row, summary count or blanket status.
- Complete the paired mutation/correction sequence, enforced input boundary,
  shared-schema projection and complete freeze; obtain fresh Astra acceptance.

The clean-break rule remains unchanged: one canonical PasCard surface and
route. Old v1/v2 source and retired probes are migration evidence. They do not
authorize compatibility aliases, fallback parsers, adapters or dual live
fixtures. This review changes no frontend, canonical syntax, fixture,
candidate, receipt or ledger. Only this report is committed. No push or
deployment is performed.

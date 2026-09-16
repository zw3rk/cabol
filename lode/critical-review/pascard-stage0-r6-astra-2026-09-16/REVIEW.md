**REJECT — PasCard Stage 0 R6 semantic producer, route and independent-checker closure.**

Independent review dated 2026-09-16 against the retained
`lode/critical-review/pascard-stage0-r5-astra-2026-09-16/REVIEW.md` rejection.
R6 fixes the frozen candidate's excessive producer links and improves lexical
alias handling. It still fails the R5 local-arithmetic-alias control, omits
other shadowing forms, and checks product values against the generator's own
source-independent recipes. These verified blockers suffice to reject closure.

**Scoped acceptance:** retain the pinned file/application inventory, honest
unresolved-call labels, structural callback arguments, fresh-process
determinism, and the narrowed 19 producer-span associations at this source pin.
The selected direct P3 span is the actual source construction. These findings
do not establish exact invocation/value ownership, public route availability,
full graph integrity, or overall Stage 0 acceptance.

**Frozen identity and review boundary**

| Input | SHA-256 / identity |
|---|---|
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| `/tmp/pascard-baseline-r4-work/run-a.json` | `5ba37b889edcb881d1a0d63442ab936bd8c4d444083a6ae4d329235c70a615bb` |
| `/tmp/pascard-baseline-r6-receipt.json` | `0a1b1b443b51a995b72e894c8ec9347a6d44ef3f32c339c482e25f58559714d2` |
| `artifacts/MILESTONE-3-R6-HANDOFF.json` in the candidate root | `8e26cfc66bfe8f04a4cc996e48207130c432891086947c26700f24575b4e8fb8` |
| Controller HEAD at review start | `0a70a6fd291f8dfc014eb18e7e8a3971d22965ff` |
| Controller ledger, already modified before review | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

All nine receipt tool hashes match the frozen files. Their identities are
preserved in the reviewer `identity.json`. The reviewer copied tools and tests
to `/tmp/pascard-r6-independent-review/work`, rebuilt the inspector there,
and generated into scratch files. The candidate, receipt, handoff and ledger
hashes remained unchanged. Tool line references below are relative to
`/tmp/pascard-baseline-r4-work`; repository source references mean the source
pin. No frontend, Dune, Lean, installed-client or corpus build ran.

The controller stopped further probes when host load reached 54.45, after an
earlier sample of 18.40. The current bounded checker call completed. The owned
probe runner then stopped with exit 143; no next checker child had started.
No unrelated process was signalled. Only two valid controls completed in that
runner. **All nine coordinated negative probes, the source-identity mutation,
and the additional graph probes were unrun and remain inconclusive in this
review.** The implementation handoff's earlier interrupted mutation-module run
and reported separate source-identity pass remain prior evidence, not a fresh
reviewer pass. No interrupted or unrun test is counted as a rejection success.

**Verified repairs and metric limits**

Fresh generation and audit generation both reproduce the frozen candidate
SHA-256 exactly. A separately rebuilt inspector parses all 143 pinned hosts;
its original syntactic callees, application spans and structural callback
arguments agree with the candidate.

| Metric | Verified value | Accepted meaning |
|---|---:|---|
| Rows / source files / consumers | 235 / 80 / 155 | Exact pinned file inventory |
| Parsed OCaml hosts / parse errors | 143 / 0 | Physical source parsing |
| Applications / binding-and-application occurrences | 29,273 / 48,959 | Syntactic occurrences |
| Unresolved / saturated application labels | 29,273 / 0 | No semantic call closure claimed |
| Calls containing lambda candidates / lambda records | 1,258 / 1,308 | Structural arguments, not callback invocations |
| Builder-operation records | 1,085 | Selected AST applications |
| Finite products / producer edges | 19 / 19 | 18 call edges and one direct-construction edge in the frozen candidate |
| Route entries / refusals / aliases | 260 / 6 / 343 | Inventory counts; route and declaration identity remain incomplete |
| L-P2 specimens / pure-slice groups | 16 / 5 | Retained bounded value evidence |

The generator's empty-string selection bug is repaired:
`census.py:411–412` requires nonempty exact literal witnesses. All 19 product
witness lists are nonempty. B05 now selects only the line-160 builder at bytes
8962–9299; E10 selects its distinct lines 81 and 98; threshold positive and
negative select lines 771 and 776. P3 original selects the real concatenation
at bytes 7762–8032, line 187; its replacement selects the line-206
`Str.global_replace`. The earlier 751 cross-wired edges are gone. The complete
19-expression source audit is in `producer-source-audit.json`.

Nested alias-to-alias shadowing now preserves outer calls before and after the
nested module. A transitive `P = Cabol_pascard.Pascard; Q = P` chain resolves
correctly. Both fresh-generation determinism controls pass: equality succeeds
and deliberate drift fails. These are substantive, bounded repairs.

**Findings requiring correction**

1. **P1 — Local module identities still become public compiler routes.**

   The exact R5 control still fails under the rebuilt inspector and R6 resolver:

   ```ocaml
   module Pascard = struct let compile_source x = x + 1 end
   module Alias = Pascard
   let local_shadow = Alias.compile_source 1
   ```

   It becomes `Pascard.compile_source`, with
   `resolution: scoped-module-alias` and role `public-compile`.
   The existing R6 unit test supplies a fabricated alias row
   `Pascard -> Arithmetic`; it does not parse this actual structure binding.

   Two further parsed controls fail. With an outer
   `P = Cabol_pascard.Pascard`, an inner
   `module P = struct let compile_source x = x + 1 end` is ignored, so the
   inner arithmetic call is reported as the outer public compiler call.
   `let module P = Arithmetic in P.compile_source 41` is also ignored.
   Matching outer calls remain valid positive controls. The passing nested
   alias and chain controls are preserved alongside these failures.

   `ocaml_inventory.ml:53–74` emits only `Pmod_ident` aliases; structure
   declarations do not create shadowing bindings, and the expression visitor
   does not register `Pexp_letmodule`. `census.py:338–357` resolves only the
   emitted alias rows, then `route_role` classifies the resulting spelling.
   Repair declaration identity and all relevant lexical binders before
   promoting an alias to a public route. Keep unproved identities unresolved.

2. **P1 — Product checking still reuses source-independent generator recipes.**

   `check.py:114` imports `finite_source_products` from the generator, and
   lines 160–170 compare candidate values and inputs against its output.
   `census.py:161–229` constructs those values from copied Python literals and
   recipes. Its `repo` and `pin` parameters do not drive the evaluation.

   The reviewer replaced the function's Git helper with one that raises on
   every read, then called it with `/nonexistent-review-source` and
   `not-a-source-pin`. It still returned all 19 products. Every recipe field
   equalled the corresponding frozen candidate field. Thus the checker does
   not independently derive these results or argument bindings from source.

   The frozen `ordered_arguments` are not exact call inputs. P3 replacement
   records source, needle, replacement at positions 0, 1, 2, while the actual
   call is `Str.global_replace regexp replacement source`. B05 records three
   entries for a two-argument `String.concat`, labels its 12-element list
   “ordered 11 line expressions”, and records the separator as the two
   characters backslash and `n`, although the actual separator is a newline. The separate
   `producer_argument_spans` preserve syntax spans; they do not resolve the
   nested expressions, formal arguments or invocation values.

   The current source-span associations are useful. They do not justify
   `resolved-call` as a semantic proof. Derive ordered values and dependencies
   from pinned construction expressions or independent extracted execution,
   preserve invocation identities, and compare independently obtained results.
   Do not obtain expected products from the same recipe that generated them.

3. **P1 — The checker still lacks complete graph and refusal agreement.**

   This finding is from source inspection. Its prepared negative probes were
   not run after the controller's resource stop.

   Fresh AST reconstruction at `check.py:110–134` now compares the complete
   call-ID set, callee, resolution, argument shapes and callbacks. This repairs
   reliance on candidate counters for application coverage. It does not
   reconstruct the complete graph:

   - Lines 229–240 require selected node IDs and compare producer-edge sets.
     They do not validate repeated product/call node content, require the
     source/occurrence ownership edges, or reject duplicate producer edges.
     Set conversion loses the “exactly 19 edges” multiplicity requirement.
   - Lines 184 and 205–206 do not compare builder literal records with pinned
     literal nodes. The old substring predicate still accepts an empty
     string in a supplied builder's `literal_arguments`. The generator's
     repaired selection and fresh expected producer ID do not validate that
     supplied witness record.
   - Direct-construction `producer_argument_spans` are not checked in the
     direct branch at lines 189–198.
   - Lines 247–261 do not independently derive the route/refusal set. They
     reject overlap between the two candidate lists, but do not require a
     known refusal to remain present. The R5 attack removes the refusal when
     promoting `retired_installed_symbols_probe.ml:384–461`; its pinned call
     still contains `~surface_version:P.V1`.

   Validate required nodes, typed contents, identities and edge multiplicity
   in both directions. Derive refusal ownership and availability evidence
   independently. Rerun the prepared coordinated attacks and their corrected
   controls when resources permit; their outcomes are not established here.

4. **P2 — The mutation claims and immutable proof boundary remain incomplete.**

   `tests/test_mutations.py:69–90` is not a faithful replay of the R5 nine
   coordinated forgeries. Its fabricated result uses an all-zero hash; its
   callback case supplies the disallowed shape `identifier`; its refusal
   promotion leaves the original refusal in place. Several cases omit the
   matching graph/result-occurrence updates. These can fail incidental
   consistency checks without deciding the stronger source-truth question.
   No valid correction is checked inside that test method.

   The reviewer prepared stronger mutations with reconciled graph records,
   valid hashes, updated result occurrences and removal of the promoted
   refusal. Only unchanged and correct-fold controls ran before scheduling
   stopped the queue. Their shared canonical serialization SHA-256 is
   `87f588f77fd05f8abc61b4d3ab08297d6996b43023871f2ce3bf963a4881ff69`;
   both exit 0. There is no fresh nine-forgery or source-identity acceptance.

   The no-oracle test now checks six forbidden strings in two Python files;
   it still does not enforce a permitted-input boundary. Reviewer audit
   generation records 1,623 Python audit events, including 714 subprocess
   launches, and observes no prohibited parent read. It is not a sandbox for
   arbitrary child reads. The E11/B05 and P3/threshold controls still use copied
   OCaml constructors; L-P2, script-record and E10 extract pinned source slices.

   The receipt adds the no-oracle test hash but still omits the three pure-slice
   test files, shared dry driver, complete toolchain and raw-command-log set.
   `freeze_milestone.py` still copies counts without invoking verification.
   Complete the independent controls, enforced input boundary and immutable
   proof package. A shared-schema pass cannot substitute for semantic review.

**Commands and outcomes**

Commands below ran from `/tmp/pascard-r6-independent-review/work` unless
otherwise stated. Every timeout uses `--kill-after=5s`. OCaml is 5.3.0 from
`/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/lib/ocaml`.

```text
timeout --kill-after=5s 60 make build
  exit 0; 2.979 s.
timeout --kill-after=5s 120 make generate OUT=/tmp/pascard-r6-independent-review/fresh.json
  exit 0; 42.547 s; exact frozen SHA-256.
timeout --kill-after=5s 120 make check CANDIDATE=/tmp/pascard-r6-independent-review/fresh.json
  exit 0; 60.089 s.
timeout --kill-after=5s 120 python3 -B -m unittest tests.test_inventory -v
  exit 0; 12 tests passed; 43.475 s wall time.
timeout --kill-after=5s 120 make replay-builders
  exit 0; 38.373 s; 1,085 operations and 19 product records.
timeout --kill-after=5s 180 python3 -B -m unittest tests.test_determinism tests.test_no_oracle -v
  exit 0; 3 tests passed; 138.621 s wall time.
timeout --kill-after=5s 120 python3 -B /tmp/pascard-r6-independent-review/replay_ast.py
  exit 0; exact application/callback inventory; alias controls above.
  Compiler and inspector children each bounded to 30 s.
timeout --kill-after=5s 120 python3 -B /tmp/pascard-r6-independent-review/audit_generate.py
  exit 0; 66.225 s; exact frozen SHA-256; no prohibited parent read observed.
timeout --kill-after=5s 90 python3 -B -m unittest tests.test_l_p2_pure_slice tests.test_named_pure_slices tests.test_required_source_slices -v
  exit 0; 5 tests passed; 7.909 s wall time.
timeout --kill-after=5s 1500 python3 -B /tmp/pascard-r6-independent-review/probes.py
  exit 143 on controller-directed stop after current call.
  Baseline exit 0 in 98.459 s; correct fold callback exit 0 in 55.015 s.
  Each checker call bounded to 120 s. All negative cases unrun/inconclusive.
```

The complete mutation module, shared-schema dry integration and installed
route refusal builds were not rerun. The resource stop prevents fresh negative
qualification; the already verified semantic blockers prevent acceptance.
The smallest next useful work is to fix declaration shadowing and replace the
shared product recipes with source-derived checking, then rerun the retained
coordinated mutation/correction suite under controller scheduling.

Reviewer evidence is retained under `/tmp/pascard-r6-independent-review/`.
The adjacent scratch `hashes.json` records SHA-256 values for the scripts,
source-expression audit, exact AST replay, command manifests, raw logs,
completed probe results and scheduling-stop record. These temporary reviewer
files supplement this report; they do not complete the candidate's immutable
proof package.

| Reviewer evidence | SHA-256 |
|---|---|
| `hashes.json` (full evidence manifest) | `3730cbf89927b693b70cb3d7ade8ef770e2c8616f3d5d282eb162e41695a0cbd` |
| `replay_ast.py` | `37b081cd2e4ada8ad598af1061a3a3a00d659c1c9ebaead91ab979c9f7580e0c` |
| `ast-results.json` | `fb999167131a3db3675882757b8e16c8538fe53b2b0e4d76a37576a363c5d0b6` |
| `producer-source-audit.json` | `aff3ea51dea29fea0688f825f0df2ecc80996d34f4d8dffbc56abe4004a81b5e` |
| `probes.py` | `16cc1f97eba28d7756db6e29c778c1a174ef7c92ac2e01024aa1dcbb9f3e2991` |
| `results.json` | `7d501963c5690d4b419e8f4c0ef4db1696e3b62e4866653b3bcafb37ef89b77c` |
| `scheduling-stop.json` | `7a89483d9caddb3f1cdc523ca144e85388db8fdbac7e9eaa0ad43cac836e78e5` |

**Remaining Stage 0 obligations**

- Close the verified shadowing and product-value blockers. Validate the full
  graph and refusal inventory, then complete all nine coordinated forgeries,
  source-identity mutation and same-fixture correction controls.
- Resolve declarations, actual/formal arguments, closures, labels, optional
  parameters, partial applications and callback invocation identities. All
  29,273 current applications remain semantically unresolved.
- Complete finite source constructions, L-P2 alpha-renaming and derived
  products, formatter/reparser outputs and exact invocation ownership.
- Separate source input, source-origin text, parsed/checked/direct AST,
  lowering, artifact and runtime products with exact types and producers.
- Replace blanket `measured`/`supported-positive` rows with exact assertion
  contracts, purpose/ABI evidence, refusals, runtime outcomes, Unit success,
  skipped-tool dependencies and publication evidence.
- Complete Dune transformations, effective module/exception identity,
  generated lexer/parser hosts, installed and copied clients, exact file
  inputs and documentation/public ownership. Preserve every known consumer
  in a faithful projection with owned dependencies for unavailable evidence.
- Complete the input boundary, independent extracted controls, shared-schema
  projection and full freeze; obtain fresh Astra acceptance.

The clean-break rule remains in force: one canonical PasCard surface and
route. Old v1/v2 syntax and retired probes are migration evidence, not
authorization for compatibility aliases, adapters, fallback parsers or dual
live fixtures. This review changes only this report. It does not accept the
lane, change the candidate or ledger, push, or deploy.

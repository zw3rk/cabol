verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1, experiment **pascard-fc01-context-once**. Author: **muse**, worker of
`scripts/cost/loop.py`, loop run 2b. Baseline: `6b4acb99d`.
Experiment commit: `0617fe221`; branch `family/cost-exp/pascard-fc01-context-once-2`.
Review checkout HEAD: `ff5396552d0aac4f0d5ac4cfb4d091fc088e2370`,
`family/cost-exp/r2b-review`, with E, F, G integrated in disjoint files.
Reviewed exactly `git diff 6b4acb99d 0617fe221 -- src/pascard/datum_bound.ml src/pascard/datum_bound_core.ml`,
plus the unchanged helpers/callers required to establish semantics.
The checkout began clean. This verdict is bounded to this experiment.

Evidence directory `P`:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes
```

**F1 — No dropped check under strict ruling 28.**

Locations: `src/pascard/datum_bound_core.ml:156`, `:198`, `:224`, `:237`,
`:242`; parallel installed/source-free route `src/pascard/datum_bound.ml:57`,
`:84`, `:110`, `:123`, `:128`. Unchanged helpers:
`src/backend/residual_sc_fragment.ml:704`, `:1342`, `:2509`, `:2826`, `:3194`.

Both changed programs are Spending validators with the same two-field path.
One unchecked datum prefix replaces two per-field prefixes, followed by one
context/TxInfo decoder replacing the signer and validity wrappers.
Indices below are zero-based positions in the `builtins` arrays of
`P/traces/CASE.vesting_claim.{old,new}.trace.json`. Claim and port, on both
accepting seeds, have the same predicate sequence. Every listed predicate
has its corresponding `ifThenElse` at index + 1.

| Predicate on equal value | Baseline indices | Retained candidate index | Predicate / branch calls removed |
|---|---|---:|---:|
| Maybe tag == Nothing (1), same ScriptInfo field 1 | 25, 44 | 25 | 1 / 1 |
| ScriptContext tag == 0, original immutable ctx | 55, 97 | 38 | 1 / 1 |
| nullList after 3 fields of that ScriptContext | 61, 103 | 46 | 1 / 1 |
| TxInfo tag == 0, original ctx field 0 | 66, 108 | 50 | 1 / 1 |
| nullList after 16 fields of that TxInfo | 86, 127 | 72 | 1 / 1 |

This accounts for every removed `equalsInteger` (3), `nullList` (2), and
`ifThenElse` (5). The surviving evaluation precedes every removed baseline
site on the same path. Equality is established by the immutable source
value and fixed field/suffix path, not merely by equal integer constants
or terminal-empty-list hashes. The earlier purpose tag/ScriptInfo arity
checks at 7/12 remain 7/12; signer-list null and all interval predicates
remain in their original cores.

The baseline does not test datum tag/exact arity or require Maybe Just tag/exact
arity on this route. The candidate deliberately preserves that contract.
`arity` bounds the compile-time projection handle; it is not an emitted check.
Datum scalar unwraps, signer byte comparison/list loop, validity constructor,
interval arity, lower Bound/Finite/Closure predicates and inclusive deadline
comparison are the same cores on equal inputs. Unread record/context payloads
receive no new kind checks. Purpose and ScriptInfo shape rejection remain.

**F2 — Baseline order and short-circuiting are preserved.**

Locations: `src/pascard/datum_bound_core.ml:218`, `:237`, `:242`, `:250`;
`src/backend/residual_sc_fragment.ml:1433`, `:1462`.
Actual baseline: purpose gate → beneficiary datum walk/unwrap → deadline
datum walk/unwrap → context/TxInfo validation → signer → repeated context/TxInfo
validation → validity. Candidate: purpose → shared datum walk → same ascending
field unwraps → one context/TxInfo validation → signer → validity.
This is this experiment's actual datum-first baseline, unlike the failed
context-first CardaLog precedent. Dual-invalid datum/TxInfo probes preserve
both outcome and rejection kind. Failed membership still prevents interval
decode. Wrong purposes stop before datum/TxInfo work.

The shared decoder adds raw redeemer/output/range head captures while
traversing outer lists the baseline already traversed fully for exact arity.
It neither unwraps nor traverses those payloads. Short outer lists still fault;
long outer lists still hit the explicit null test. Malformed unread payloads
and a failed signer plus malformed range retain baseline behavior. Single-leg
API plans already had a context wrapper for their nonempty leg. Public unchecked
canonical routes refuse before this lowering (`src/pascard/product_compile.ml:793`).

**F3 — Scope is confined to the requested programs.**

Location: `src/pascard/datum_bound_core.ml:118`.
Freshly compiled the complete 71-case manifest with the review binaries:
66 emitted artifacts, zero unexpected compiler failures, five declared gaps.
All 66 were compared byte-for-byte against baseline `measure.work`.
This experiment changes only `fc01-pascard-claim`, `fc01-pascard-port`.
The other integrated changes are exactly the other two experiments' listed
programs: in total two PasCard, four AdaBasic, two Karda artifacts change;
58 emitted artifacts are unchanged. In particular every refund outside F's
FC06 port, all rewarding programs, and all five locked fixtures are unchanged.
The five exclusions are the two documented CardaLog source gaps and three
AdaBasic unapplied factories; they are excluded coverage, not runtime proofs.
The freshly emitted changed artifacts exactly match this experiment's supplied
saved worker UPLC (SHA-256 and byte equality). Evidence: [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/scope.json),
[provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/provenance.json).

**F4 — One source occurrence loses its mappings; this is allowed by the stated precedent.**

Locations: `src/pascard/datum_bound_core.ml:18`, `:89`, `:214`, `:224`, `:242`.
Fresh baseline/candidate `fc01-pascard-claim` maps decode as follows (1-based):

| Source occurrence / mapping coordinate | Baseline entries | Changed entries |
|---|---:|---:|
| signer `Context` at line 8:11, mapping 8:12 | 24 | 24 |
| validity `Context` at line 9:11, mapping 9:12 | 24 | 0 |

The second context read becomes a use of the shared value; the deadline's
field/statement still has mappings. This is the exact source-occurrence loss
the user has accepted for shared decoding, and is reported without blocking
this experiment. The declaration had zero direct entries in both maps.
Evidence: `P/maps/{old,new}/fc01-pascard-claim.decoded.json`, `P/maps.json`.

**F5 — Saving is repeated decoding, guards and walks, not a weaker predicate.**

Locations: `src/pascard/datum_bound_core.ml:237`, `:242`.
Each accepting claim/port trace reproduces the controller's counts:
`tailList 59→30`, `unConstrData 18→12`, `sndPair 18→12`, `fstPair 11→8`,
`headList 18→16`, `equalsInteger 12→9`, `ifThenElse 23→18`, `nullList 8→6`.
Six `unConstrData` and six `sndPair` calls disappear: duplicate context/ScriptInfo/Maybe/datum
prefix (4), plus duplicate context/TxInfo wrapper (2). Three fst projections
are the repeated Maybe/context/TxInfo tags. The 29 tails are duplicate datum
prefix 3 + context exact-shape 3 + TxInfo exact-shape 16 + separate validity
field-index walk 7. Four redundant head projections disappear and two raw
shared captures are added, net −2. The five predicate branches are F1's table.
`reuse.py` reports repeated decode CPU 98,352→49,176, re-projection CPU
1,703,613→425,976, and established repeated walk CPU 571,641→0 for claim.
Residual purpose/envelope re-decoding remains; this is not a claim that the
entire validator decodes ctx once. CEK overhead also falls, so total savings
exceed just the summed repeated-builtin bound. All costs below are fresh,
exact trace/evaluator results; the supplied −4.79% language fee score is not
independently recomputed here.

| Program / accepting context | CPU baseline → changed | Memory baseline → changed |
|---|---:|---:|
| `fc01-pascard-claim` / `vesting_at_deadline` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-pascard-claim` / `vesting_claim` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-pascard-port` / `vesting_at_deadline` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-pascard-port` / `vesting_claim` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |

**Probe table.** A/C/E means accept / reject-check / reject-evaluator.
No verdict, kind or evaluator-error differences were observed in 632 pairs.

| Program | Paired rows | Baseline A/C/E | Changed A/C/E | Kind differences | Verdict flips |
|---|---:|---:|---:|---:|---:|
| `fc01-pascard-claim` | 316 | 132/76/108 | 132/76/108 | 0 | 0 |
| `fc01-pascard-port` | 316 | 132/76/108 | 132/76/108 | 0 | 0 |

The following detailed table applies independently to each of claim and port;
both JSON files were evaluated separately. It covers both accepting seeds.

| Probe group | Rows | Baseline A/C/E | Changed A/C/E | Differences |
|---|---:|---:|---:|---:|
| `purpose` | 6 | 1/5/0 | 1/5/0 | 0 |
| `accept` | 2 | 2/0/0 | 2/0/0 | 0 |
| `reject` | 2 | 0/2/0 | 0/2/0 | 0 |
| `mutate.vesting_claim` | 96 | 58/17/21 | 58/17/21 | 0 |
| `mutate.vesting_at_deadline` | 96 | 57/18/21 | 57/18/21 | 0 |
| `negative.vesting_claim` | 13 | 7/2/4 | 7/2/4 | 0 |
| `dual.vesting_claim` | 36 | 0/10/26 | 0/10/26 | 0 |
| `early.vesting_claim` | 8 | 0/5/3 | 0/5/3 | 0 |
| `negative.vesting_at_deadline` | 13 | 7/2/4 | 7/2/4 | 0 |
| `dual.vesting_at_deadline` | 36 | 0/10/26 | 0/10/26 | 0 |
| `early.vesting_at_deadline` | 8 | 0/5/3 | 0/5/3 | 0 |

Explicit malformed-envelope controls below were run on both seeds in both
programs; the same before/after outcomes hold in every run.

| Mutation of either accepting seed | Baseline | Changed |
|---|---|---|
| `maybe_nothing` | reject/check | reject/check |
| `maybe_nothing_extra` | reject/check | reject/check |
| `maybe_tag_2` | accept | accept |
| `maybe_just_extra` | accept | accept |
| `maybe_just_empty` | reject/evaluator | reject/evaluator |
| `maybe_integer` | reject/evaluator | reject/evaluator |
| `datum_tag_1` | accept | accept |
| `datum_extra_field` | accept | accept |
| `datum_missing_field` | reject/evaluator | reject/evaluator |
| `datum_integer` | reject/evaluator | reject/evaluator |
| `reference_tag_1` | accept | accept |
| `reference_extra_field` | accept | accept |
| `reference_integer` | accept | accept |

Both baseline and changed compilers refuse `--unchecked=ledger-context` for
every changed program: exit 1, `PASC-CHECK-ROUTE: route canonical refuses unchecked check
classes: ledger-context (command line)`, with no UPLC artifact. These are
compile refusals, not script rejections. The changed route is therefore
unreachable in that configuration. Exact argv/diagnostics: [unchecked-ledger-context/fc01-pascard-claim.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-pascard-claim.json), [unchecked-ledger-context/fc01-pascard-port.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-pascard-port.json).

All five **checked** locked-fixture matrices are still one: 175 identical
rows per language, 48 accept / 127 reject/check, zero builtin faults,
zero pair differences, equal context digests, names, verdicts and kinds.
This includes their standard 118-row guard matrix plus added order probes.
Their UPLC is also unchanged. On `--unchecked=ledger-context`, each language's
175-row matrix separately matches its own baseline, including kinds, with
zero errors. Cross-language equality is asserted for the checked matrices;
the existing unchecked policies differ. Evidence: [summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/summary.json) and
`P/{checked,unchecked-ledger-context}/locked-fc01-*.json`.

**What was checked.** All evaluations used only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
Accept means its actual unit result; explicit error is `check`, builtin fault
is `evaluator`. Every paired runtime row has two actual evaluator outcomes;
there were no parse/setup/timeout/tool errors. Every accepting seed of every
changed program was tested, with the six purpose controls and the original
rejecting seeds. `cost.guard.matrix_contexts(max_depth=8)` supplies the standard
matrix. The supplement applies all 13 malformed datum/Maybe/reference shapes
separately to **each** accepting seed, every node's bounded mutation, and the
cross product of wrong-tag/short/long/wrong-kind/individual wrong-kind datum
fields versus wrong-tag/short/long/wrong-kind TxInfo. Early rejecting contexts
also get malformed signatories, interval, outputs and redeemer. Full arguments,
context digests, rejection kinds and costs are in `P/checked/CASE.json`;
summary tables are derived without waivers. This is bounded mutation evidence,
supported by the source/dominance review, not a proof over arbitrary Data.

Reproduction commands actually run (replace `P` with the directory above):

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -u "$P/review.py" scope
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -u "$P/review.py" probes
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -u "$P/supplement.py" maps
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -u "$P/supplement.py" traces
python3 "$P/supplement.py" provenance
python3 "$P/summarize.py"
python3 "$P/predicates.py"
```

All commands completed successfully. `P/tools.json` records tool paths and
SHA-256 digests; all five baseline compiler digests match baseline measure.json.
`scope` records each public compile argv;
`probes` uses the supplied baseline and review installed compilers without
building either. `maps` compiles fresh maps on the same source path and asserts
UPLC equality with both saved baseline and fresh candidate. Its VLQ decoder
counts **all** mapping segments, including segments without names.
`traces` uses the supplied baseline `cost_trace_main.exe`, the pinned V3
cost model, `cost.regions.attribute_trace` from `attribute.py`, and the full-path
pluc cross-check: all 32 accepting traces across E/F/G have exact CPU and memory
agreement. `cost.reuse.main --trace ... --json-out ...` was also run on saved
baseline/candidate traces for each experiment's representative program;
`P/traces/*.reuse.json` records repeated decodes, projections and walks.

Direnv used its cached development environment; sandbox-denied attempts to
refresh the separate controller checkout's `.direnv` metadata did not prevent
execution. No dune, lake, build, commit, push, product-source edit, or test-source
edit was performed. Only these requested dossiers and scratch probe/evidence
files are retained; generated Python bytecode in the checkout was removed.

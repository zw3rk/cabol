verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1, experiment **karda-fc01-context-once-no-new-check**. Author: **muse**, worker of
`scripts/cost/loop.py`, loop run 2b. Baseline: `6b4acb99d`.
Experiment commit: `f471cd658`; branch `family/cost-exp/karda-fc01-context-once-no-new-check-rejudge`.
Review checkout HEAD: `ff5396552d0aac4f0d5ac4cfb4d091fc088e2370`,
`family/cost-exp/r2b-review`, with E, F, G integrated in disjoint files.
Reviewed exactly `git diff 6b4acb99d f471cd658 -- src/karda/surface.ml`,
plus the unchanged helpers/callers required to establish semantics.
The checkout began clean. This verdict is bounded to this experiment.

Evidence directory `P`:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes
```

**F1 — The earlier extra-field regression is absent; no new check was added.**

Locations: `src/karda/surface.ml:1662`, `:1682`, `:1702`, `:1746`;
`src/backend/residual_sc_fragment.ml:3194`.
The new prefix is `with_spending_datum_unchecked`. Like baseline
`with_datum_field`, it explicitly rejects Maybe Nothing, then projects the
needed datum fields, without datum tag/exact-arity or Just tag/exact-arity
tests. `arity` is a compile-time projection bound, not a runtime arity test.
In **both** claim and port, on **both** accepting contexts,
`mutate.SEED.root.2.1.0:extra_field` is accept → accept, including the previously
reported `vesting_at_deadline` case. Foreign datum tag, foreign non-Nothing
Maybe tag, extra Maybe fields and malformed unused reference/redeemer likewise
keep baseline acceptance. No test on unread payloads was added.

**F2 — Every removed explicit predicate has an equal dominating evaluation.**

Locations: `src/karda/surface.ml:1698`, `:1708`, `:1734`, `:1746`, `:1751`;
unchanged `src/backend/residual_sc_fragment.ml:704`, `:1342`, `:2509`, `:3194`.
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

The purpose Spending tag/ScriptInfo arity, datum scalar unwraps, signer list and
membership check, interval/Bound/Finite/Closure checks and inclusive comparison
remain. The enrolled signer wrapper ignores bounds in both versions; no bound
check is newly added or removed (`src/backend/enrolled_sc_fragment.ml:31`).

**F3 — Actual baseline order is retained, with no new payload decode.**

Locations: `src/karda/surface.ml:1698`, `:1708`, `:1734`, `:1746`, `:1751`.
Baseline: purpose → beneficiary datum walk/unwrap → deadline datum walk/unwrap
→ context/TxInfo validation → signer → repeated context/TxInfo validation →
validity. Candidate: same purpose → shared datum prefix → same field unwraps
in ascending index order → one context/TxInfo validation → signer → validity.
This follows Karda's own baseline, not a generic order asserted by an order file.

Extra raw redeemer/output/range captures in the shared decoder do not unwrap
or traverse those payloads; their containing lists were already fully walked
by baseline exact-shape checks. They cannot replace an explicit shape rejection
with a head fault. Failed signer paths still do not decode range payloads;
wrong-purpose paths stop outside datum/context work. The public recognizer
requires a signer for this route (`src/karda/surface.ml:2691`); the private
empty-leg construction is not a newly reachable manifest path. Canonical
unchecked routes are refused by `src/karda/surface.ml:3196` before lowering.

**F4 — Scope is exactly FC01 claim and port.**

Location: `src/karda/surface.ml:1626` (datum-vesting lowering).
Freshly compiled the complete 71-case manifest with the review binaries:
66 emitted artifacts, zero unexpected compiler failures, five declared gaps.
All 66 were compared byte-for-byte against baseline `measure.work`.
This experiment changes only `fc01-karda-claim`, `fc01-karda-port`.
The other integrated changes are exactly the other two experiments' listed
programs: in total two PasCard, four AdaBasic, two Karda artifacts change;
58 emitted artifacts are unchanged. In particular every refund outside F's
FC06 port, all rewarding programs, and all five locked fixtures are unchanged.
The five exclusions are the two documented CardaLog source gaps and three
AdaBasic unapplied factories; they are excluded coverage, not runtime proofs.
The freshly emitted changed artifacts exactly match this experiment's supplied
saved worker UPLC (SHA-256 and byte equality). Evidence: [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/scope.json),
[provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/provenance.json).

**F5 — No formerly mapped source occurrence loses all entries in the sampled program.**

Location: `src/karda/surface.ml:1675` (shared legacy site).
Fresh baseline/candidate `fc01-karda-claim` decoded maps contain only source
coordinate **1:1**, with **679→551** entries. No source coordinate becomes
unmapped. The two `tx` occurrences at source lines 16/17 had **0→0** direct
entries; Karda's baseline map is already coarse, so this establishes no new
loss, not precise occurrence ownership. Both maps have the same source.
Evidence: `P/maps/{old,new}/fc01-karda-claim.decoded.json`, `P/maps.json`.

**F6 — Saving matches decode reuse and all removed calls are accounted for.**

Locations: `src/karda/surface.ml:1746`, `:1751`.
Every accepting claim/port trace has `tailList 59→30`, `unConstrData 18→12`,
`sndPair 18→12`, `fstPair 11→8`, `headList 18→16`, `equalsInteger 12→9`,
`ifThenElse 23→18`, `nullList 8→6`, exactly the controller attribution.
Six removed decodes/projections are four repeated datum-prefix levels
(context/ScriptInfo/Maybe/datum) plus two repeated context/TxInfo levels;
three fst projections are Maybe/context/TxInfo tags. The 29 tails are 3
repeated datum-prefix tails + 3 ScriptContext-shape tails + 16 TxInfo-shape
tails + 7 separate range-index tails now fused into the shared walk.
Four old head projections disappear and two raw captures are added, net −2.
F2's table covers all removed predicates and their branches.
`reuse.py` confirms repeated decode CPU 98,352→49,176, re-projection CPU
1,703,613→425,976 and established repeated-walk CPU 571,641→0. Residual
purpose/envelope re-decoding remains. CEK overhead also falls; a repeated
builtin subtotal is not the complete saving. The supplied −3.71% language
fee score is not independently recomputed here.

| Program / accepting context | CPU baseline → changed | Memory baseline → changed |
|---|---:|---:|
| `fc01-karda-claim` / `vesting_at_deadline` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-karda-claim` / `vesting_claim` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-karda-port` / `vesting_at_deadline` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |
| `fc01-karda-port` / `vesting_claim` | 24,535,051 → 17,665,249 | 69,354 → 53,910 |

**Probe table.** A/C/E means accept / reject-check / reject-evaluator.
632 pairs, zero verdict flips, zero rejection-kind changes, zero tool errors.

| Program | Paired rows | Baseline A/C/E | Changed A/C/E | Kind differences | Verdict flips |
|---|---:|---:|---:|---:|---:|
| `fc01-karda-claim` | 316 | 132/76/108 | 132/76/108 | 0 | 0 |
| `fc01-karda-port` | 316 | 132/76/108 | 132/76/108 | 0 | 0 |

This breakdown applies independently to claim and port; both were evaluated
separately and include every accepting seed.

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

Malformed envelope/reference controls were also run on both seeds in both
programs. The extra datum field remains accepted in every row.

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
every changed program: exit 1, `KARD-E2840: route canonical refuses unchecked check
classes: ledger-context (command line)`, with no UPLC artifact. These are
compile refusals, not script rejections. The changed route is therefore
unreachable in that configuration. Exact argv/diagnostics: [unchecked-ledger-context/fc01-karda-claim.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-karda-claim.json), [unchecked-ledger-context/fc01-karda-port.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-karda-port.json).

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

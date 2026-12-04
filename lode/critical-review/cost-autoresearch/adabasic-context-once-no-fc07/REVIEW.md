verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1, experiment **adabasic-context-once-no-fc07**. Author: **muse**, worker of
`scripts/cost/loop.py`, loop run 2b. Baseline: `6b4acb99d`.
Experiment commit: `031011a1f`; branch `family/cost-exp/adabasic-context-once-no-fc07-rejudge`.
Review checkout HEAD: `ff5396552d0aac4f0d5ac4cfb4d091fc088e2370`,
`family/cost-exp/r2b-review`, with E, F, G integrated in disjoint files.
Reviewed exactly `git diff 6b4acb99d 031011a1f -- src/adabasic/basic_context_residual.ml`,
plus the unchanged helpers/callers required to establish semantics.
The checkout began clean. This verdict is bounded to this experiment.

Evidence directory `P`:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes
```

**F1 — Blocking: context validation moves ahead of datum scalar unwraps.**

Locations: `src/adabasic/basic_context_residual.ml:887`, `:893`;
unchanged helper `src/backend/residual_sc_fragment.ml:3156`, `:3162`;
baseline composition still visible at `src/adabasic/basic_context_residual.ml:818`.
`nest_datum_fields_in_context` keeps the checked envelope first, but the chosen
helper executes ScriptContext/TxInfo validation **before** the callback's datum
field projections. Baseline `nest_datum_fields` unwraps every declared field
before its first context decoder. Keeping only envelope-before-context is
insufficient to preserve the actual baseline order.

Starting from `vesting_claim`, set `root.2.1.0.0` (beneficiary) to `I 0`,
and change `root.0` (TxInfo) constructor tag from 0 to 1. The baseline's
`unBData` faults first (`reject/evaluator`); the candidate reaches the TxInfo
tag guard first (`reject/check`). Every wrong-kind datum field crossed with
wrong TxInfo tag **or extra TxInfo field** produces the same change: four
rows per FC01 seed and eight per FC05/FC06 seed. Total: **48** kind differences
across claim/port, Vault Claim/Cancel and HTLC Claim/Refund.
Full arguments and outcomes are in `P/checked/fc*-adabasic-*.json`, rows
`dual.SEED.datum_fieldN_kind.txinfo_{tag,long}`. The independent smaller
`P/f/order_probes.json` also reproduces this with `I 5` and TxInfo tag 99.

The defect includes fields not read by the selected arm: baseline still
unwrapped all of them. Both versions retain those operations but execute them
on different sides of a potentially rejecting context check.

**F2 — Blocking: FC06 Claim reorders hashlock and signer, adding a read on an early-reject path.**

Locations: `src/adabasic/basic_context_residual.ml:486`, `:494`, `:495`;
baseline source-order lowering `:254`; public source
`examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas:17`.
The `List.partition` separates context-owned legs from standalone hashlocks,
then wraps **all** context legs outside the hashlock. The source explicitly
requires hashlock before signer. Candidate runtime order is signer → hashlock.
With `htlc_family_bad_preimage` and `root.0.8 = I 0` (signatories), baseline
stops at the explicit hashlock error, while candidate faults in `unListData`:
**reject/check → reject/evaluator**. Replacing the list with `List [I 0]`
also faults before hashlock. This is new signatory decoding on a path where
baseline never decoded signatories. The hashlock instruction remains elsewhere
in the successful path, but that does not preserve this rejecting path.

The expanded set contains four named rows for these two context shapes
(the signatories-kind shape is deliberately also exercised from each seed's
early-reject controls). They are not four distinct root causes. The separate
12-pair `P/f/order_probes.json` has one further independently generated instance.

**F3 — The successful-path predicate reductions are duplicate wrappers, not missing envelope checks.**

Locations: `src/adabasic/basic_context_residual.ml:313`, `:447`, `:586`, `:701`,
`:887`; unchanged `src/backend/residual_sc_fragment.ml:704`, `:1342`.
Each eliminated full context wrapper removes exactly ScriptContext tag 0 /
exact 3 and TxInfo tag 0 / exact 16: two `equalsInteger`, two `nullList`, four
associated `ifThenElse`. One shared decoder retains the same four predicates
on the original immutable ctx and field-0 TxInfo and their equal fixed suffixes.
Its retained predicates dominate all removed wrapper sites, but F1/F2 show
that operations between those sites have been reordered improperly.

| Program and selected path | Full wrappers baseline → changed | Removed equalsInteger / ifThenElse / nullList |
|---|---:|---:|
| FC01 claim and port, either accepting seed | 2 → 1 | 2 / 4 / 2 |
| FC05 Claim | 4 → 1 | 6 / 12 / 6 |
| FC05 Cancel | 2 → 1 | 2 / 4 / 2 |
| FC06 Claim | 2 → 1 | 2 / 4 / 2 |
| FC06 Refund | 3 → 1 | 4 / 8 / 4 |

For example, in FC05 Claim's trace, baseline ScriptContext tag tests
93/138/180/261 map to candidate 79, TxInfo tags 105/149/191/272 to 91,
ScriptContext arity 101/144/186/267 to 87, TxInfo arity 127/169/210/291 to 113.
Each has its branch at index + 1. Baseline and candidate retain envelope
predicates at the same indices: Just tag 57, Nothing tag 59, Just arity 63,
datum tag 68, datum exact arity 75. Claim dispatch tag/arity stay 132/134.
Indices are zero-based `builtins` positions; see `P/traces/*.predicates.json`.
No redundant-but-different predicate is used as a substitute.

The same checked datum envelope retains **both** explicit Maybe Just/Nothing
tests, Just exact 1, datum tag 0 and its declared exact arity. Every declared
scalar unwrap remains, including fields unused by an arm. All outer purpose/
ScriptInfo guards (including the canonical wrapper), redeemer tags/selected
exact arity/default rejection, partial positional field-binding behavior,
signer membership, interval/Bound/Finite/Closure predicates, inclusive/strict
deadline comparisons, output/address/credential/value/threshold predicates,
and SHA2 comparison remain in the same cores. Wrong purposes stop before
datum/TxInfo work. Unknown redeemers still reject after one context decode;
no new payload kind check is added there. F1/F2 prevent acceptance despite
this successful-path inventory.

| Path after unchanged purpose and datum envelope | Baseline execution | Candidate execution |
|---|---|---|
| FC01 claim/port | all datum scalar unwraps; context; signer; context; validity | context; all datum scalars; signer; validity |
| FC05 Claim | all 4 scalars; dispatch context; Claim exact0; signer context; validity context; paid context | context; all 4 scalars; same dispatch; signer; validity; paid |
| FC05 Cancel | all 4 scalars; dispatch context; Cancel exact0; signer context | context; all 4 scalars; same dispatch; signer |
| FC06 Claim | all 4 scalars; dispatch context; Claim exact1; preimage unwrap; hashlock; signer context | context; all 4 scalars; same dispatch/preimage; signer; hashlock |
| FC06 Refund | all 4 scalars; dispatch context; Refund exact0; strict validity context; signer context | context; all 4 scalars; same dispatch; strict validity; signer |

**F4 — Scope and the explicit FC07 exclusion pass.**

Location: `src/adabasic/basic_context_residual.ml:1044`.
The name-based Gift exclusion selects the original lowering. Fresh
`fc07-adabasic-port.uplc` is byte-identical to baseline. FC01 refund is also
unchanged; the three unapplied factory cases remain excluded.
Freshly compiled the complete 71-case manifest with the review binaries:
66 emitted artifacts, zero unexpected compiler failures, five declared gaps.
All 66 were compared byte-for-byte against baseline `measure.work`.
This experiment changes only `fc01-adabasic-claim`, `fc01-adabasic-port`, `fc05-adabasic-port`, `fc06-adabasic-port`.
The other integrated changes are exactly the other two experiments' listed
programs: in total two PasCard, four AdaBasic, two Karda artifacts change;
58 emitted artifacts are unchanged. In particular every refund outside F's
FC06 port, all rewarding programs, and all five locked fixtures are unchanged.
The five exclusions are the two documented CardaLog source gaps and three
AdaBasic unapplied factories; they are excluded coverage, not runtime proofs.
The freshly emitted changed artifacts exactly match this experiment's supplied
saved worker UPLC (SHA-256 and byte equality). Evidence: [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/scope.json),
[provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/provenance.json).

**F5 — No source position loses all map entries in the sampled changed program.**

Locations: `src/adabasic/basic_context_residual.ml:1070`, `:1072`;
source `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas:15`.
Fresh decoded `fc05-adabasic-port` maps retain all **17** baseline source
coordinates with positive entry counts. The mapped `Ctx` occurrence in
`MATCH Ctx.REDEEMER` (token 15:11, mapping 15:12) has **206→221** entries.
Declaration `Ctx` and `WITH Ctx.SCRIPT` have **0→0** direct entries. Signer,
validity and paid REQUIRE sites retain mappings although counts shrink.
No formerly mapped occurrence becomes wholly unmapped in this sample.
Evidence: `P/maps/{old,new}/fc05-adabasic-port.decoded.json`, `P/maps.json`.

**F6 — The cost saving is real, but does not justify changed failure order.**

Locations: `src/adabasic/basic_context_residual.ml:313`, `:586`, `:701`, `:887`.
The measured FC05 Claim counts exactly reproduce the controller:
`tailList 114→48`, `unConstrData 25→19`, `sndPair 27→21`, `fstPair 23→17`,
`headList 35→29`, `equalsInteger 23→17`, `ifThenElse 59→47`, `nullList 25→19`.
Three removed wrappers each eliminate two constructor decodes, pair fields
and pair tags. Their 57 tails (3 × (3+16)), plus separate range-index 7 and
output-index 2 walks, account for all 66 removed tails. Three duplicate TxInfo
heads plus three signer/range/output heads account for six removed heads.
F3 accounts for all six removed integer predicates, six nulls and twelve branches.
`reuse.py` reports repeated decode CPU 147,528→73,764, re-projection CPU
2,555,177→851,855 and established repeated-walk CPU 1,224,945→489,978.

FC01 eliminates one 19-tail wrapper plus its 7-tail range projection; it adds
one net raw head capture (19→20). FC05 Cancel removes one 19-tail wrapper.
FC06 Claim removes one wrapper plus the raw context walk of its redeemer field
projection (no predicate was attached to that raw walk); tailList falls 62→42.
FC06 Refund removes two wrappers plus a 7-tail range projection (89→44).
All unchanged builtin counts, including scalar/domain checks on accepting
paths, are recorded in `P/traces.json`. CEK overhead also falls. All CPU and
memory costs below cross-check exactly; the supplied −15.29% language fee
score is not independently recomputed here.

| Program / accepting context | CPU baseline → changed | Memory baseline → changed |
|---|---:|---:|
| `fc01-adabasic-claim` / `vesting_at_deadline` | 29,782,891 → 25,016,125 | 88,984 → 78,222 |
| `fc01-adabasic-claim` / `vesting_claim` | 29,782,891 → 25,016,125 | 88,984 → 78,222 |
| `fc01-adabasic-port` / `vesting_at_deadline` | 29,782,891 → 25,016,125 | 88,984 → 78,222 |
| `fc01-adabasic-port` / `vesting_claim` | 29,782,891 → 25,016,125 | 88,984 → 78,222 |
| `fc05-adabasic-port` / `vault_family_cancel` | 26,404,541 → 21,703,966 | 79,589 → 67,355 |
| `fc05-adabasic-port` / `vault_family_claim` | 53,785,616 → 38,756,924 | 164,704 → 126,514 |
| `fc06-adabasic-port` / `htlc_family_claim` | 27,635,417 → 22,523,449 | 81,481 → 68,619 |
| `fc06-adabasic-port` / `htlc_family_refund` | 37,940,315 → 27,791,524 | 112,499 → 86,707 |

**Exact changes required before acceptance.**

1. Restore declaration-order datum scalar projections/unwraps **before** the
   first shared ScriptContext/TxInfo decoder on FC01, FC05 and FC06, including
   fields unused by the selected arm. Keep the same checked envelope and
   purpose guards; use the legacy datum nesting around the shared decode,
   or an equivalent composition with that exact runtime order.
2. Preserve written REQUIRE order. Remove the `List.partition` reordering.
   In FC06 Claim, emit hashlock before signer. If fragment ownership prevents
   that composition, keep mixed hashlock/context arms on the existing legacy
   lowering until an order-preserving helper is available.
3. Keep FC07 byte-identical and retain every check inventoried in F3, including
   redundant Nothing and unused-field checks. Correct the comments at :439
   and :823 that claim preserved ordering despite these two counterexamples.
4. Re-run the paired single-invalid controls, all datum-field/TxInfo dual-invalid
   combinations and bad-preimage/malformed-signatories probes. Require zero
   verdict/kind differences, then recheck scope, maps and five-fixture equality
   on the repaired candidate. No semantic requirement may be weakened.

**Probe table.** A/C/E means accept / reject-check / reject-evaluator.
Across 1,368 paired rows: **zero verdict flips, 52 rejection-kind differences**
(48 evaluator→check; 4 check→evaluator), zero evaluator/tool errors. Single-node
mutation matrices alone pass, which is why the extra order probes matter.

| Program | Paired rows | Baseline A/C/E | Changed A/C/E | Kind differences | Verdict flips |
|---|---:|---:|---:|---:|---:|
| `fc01-adabasic-claim` | 316 | 100/120/96 | 100/128/88 | 8 | 0 |
| `fc01-adabasic-port` | 316 | 100/120/96 | 100/128/88 | 8 | 0 |
| `fc05-adabasic-port` | 385 | 126/122/137 | 126/138/121 | 16 | 0 |
| `fc06-adabasic-port` | 351 | 113/123/115 | 113/135/103 | 20 | 0 |

Representative discriminating rows (full arguments retained in the case JSON):

| Program/path and corruption | Baseline | Changed | Finding |
|---|---|---|---|
| FC01 claim/port, either seed; beneficiary or deadline wrong kind + TxInfo wrong tag/extra field | reject/evaluator | reject/check | F1; 8 rows per program |
| FC05 Claim/Cancel; any of 4 datum scalars wrong kind + TxInfo wrong tag/extra field | reject/evaluator | reject/check | F1; 16 rows |
| FC06 Claim/Refund; any of 4 datum scalars wrong kind + TxInfo wrong tag/extra field | reject/evaluator | reject/check | F1; 16 rows |
| FC06 bad preimage + signatories `I 0` or `List [I 0]` | reject/check | reject/evaluator | F2; 4 named rows, 2 distinct corruptions |
| Wrong datum scalar alone | reject/evaluator | reject/evaluator | control |
| Wrong TxInfo tag/extra field alone | reject/check | reject/check | control |
| Bad preimage alone | reject/check | reject/check | control |
| Signatories wrong kind/element with correct preimage | reject/evaluator | reject/evaluator | control |

FC01 claim/port have the following identical breakdown, independently run:

| Probe group | Rows | Baseline A/C/E | Changed A/C/E | Differences |
|---|---:|---:|---:|---:|
| `purpose` | 6 | 1/5/0 | 1/5/0 | 0 |
| `accept` | 2 | 2/0/0 | 2/0/0 | 0 |
| `reject` | 2 | 0/2/0 | 0/2/0 | 0 |
| `mutate.vesting_claim` | 96 | 49/26/21 | 49/26/21 | 0 |
| `mutate.vesting_at_deadline` | 96 | 48/27/21 | 48/27/21 | 0 |
| `negative.vesting_claim` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.vesting_claim` | 36 | 0/16/20 | 0/20/16 | 4 |
| `early.vesting_claim` | 8 | 0/5/3 | 0/5/3 | 0 |
| `negative.vesting_at_deadline` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.vesting_at_deadline` | 36 | 0/16/20 | 0/20/16 | 4 |
| `early.vesting_at_deadline` | 8 | 0/5/3 | 0/5/3 | 0 |

FC05 port:

| Probe group | Rows | Baseline A/C/E | Changed A/C/E | Differences |
|---|---:|---:|---:|---:|
| `purpose` | 6 | 1/5/0 | 1/5/0 | 0 |
| `accept` | 2 | 2/0/0 | 2/0/0 | 0 |
| `reject` | 3 | 0/3/0 | 0/3/0 | 0 |
| `mutate.vault_family_claim` | 135 | 60/37/38 | 60/37/38 | 0 |
| `mutate.vault_family_cancel` | 101 | 63/21/17 | 63/21/17 | 0 |
| `negative.vault_family_claim` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.vault_family_claim` | 44 | 0/16/28 | 0/24/20 | 8 |
| `early.vault_family_claim` | 12 | 0/3/9 | 0/3/9 | 0 |
| `negative.vault_family_cancel` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.vault_family_cancel` | 44 | 0/16/28 | 0/24/20 | 8 |
| `early.vault_family_cancel` | 12 | 0/3/9 | 0/3/9 | 0 |

FC06 port:

| Probe group | Rows | Baseline A/C/E | Changed A/C/E | Differences |
|---|---:|---:|---:|---:|
| `purpose` | 6 | 1/5/0 | 1/5/0 | 0 |
| `accept` | 2 | 2/0/0 | 2/0/0 | 0 |
| `reject` | 2 | 0/2/0 | 0/2/0 | 0 |
| `mutate.htlc_family_claim` | 104 | 62/23/19 | 62/23/19 | 0 |
| `mutate.htlc_family_refund` | 101 | 48/29/24 | 48/29/24 | 0 |
| `negative.htlc_family_claim` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.htlc_family_claim` | 44 | 0/16/28 | 0/24/20 | 8 |
| `order.htlc_family_claim` | 6 | 0/4/2 | 0/2/4 | 2 |
| `early.htlc_family_claim` | 8 | 0/5/3 | 0/4/4 | 1 |
| `negative.htlc_family_refund` | 13 | 0/9/4 | 0/9/4 | 0 |
| `dual.htlc_family_refund` | 44 | 0/16/28 | 0/24/20 | 8 |
| `early.htlc_family_refund` | 8 | 0/5/3 | 0/4/4 | 1 |

Both baseline and changed compilers refuse `--unchecked=ledger-context` for
every changed program: exit 1, `ABAS-LOWER / ABAS-CHECK-ROUTE: route context refuses unchecked check
classes: ledger-context (command line)`, with no UPLC artifact. These are
compile refusals, not script rejections. The changed route is therefore
unreachable in that configuration. Exact argv/diagnostics: [unchecked-ledger-context/fc01-adabasic-claim.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-adabasic-claim.json), [unchecked-ledger-context/fc01-adabasic-port.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc01-adabasic-port.json), [unchecked-ledger-context/fc05-adabasic-port.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc05-adabasic-port.json), [unchecked-ledger-context/fc06-adabasic-port.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2b-probes/unchecked-ledger-context/fc06-adabasic-port.json).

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

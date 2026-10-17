verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1 independent dropped-check and soundness review, 2026-10-18.
Author: muse, worker of `scripts/cost/loop.py` run 1.
Scope: exactly `git diff b8c0dec22..379961b32`, comprising
`src/adabasic/basic_ctx_decode.ml` and `src/adabasic/basic_general_cps.ml`.
Reviewed HEAD: `379961b329fdf2de17d7b39a72a62789288081ce`, branch
`family/cost-exp/adabasic-vesting-redescent`. The locked fixture sources are
unchanged. Ruling 29 and rejudge-log line 6 supply the economic keep decision;
this review applies the strict check-preservation restriction, including ruling 28.

**F1 — No dropped check found.** `src/adabasic/basic_ctx_decode.ml:169`
(`exact_tracked`), compared with baseline `exact` at line 144, emits the same
`nullList` and branch before each of n tail steps, then the same terminal
`nullList` and branch. Reject messages are passed through unchanged. Tracking
only retains an existing CPS tail variable; it emits no runtime operation.
On successful completion all n cells have been tested nonempty and position n
has been tested empty. A retained variable is the very suffix the old `nth`
would produce: induction over the unchanged tail steps establishes this for
all list lengths and values. No Data head is inspected by either arity walk.
Baseline `nth` (line 124) emits tail projections followed by a head projection;
it contains no explicit emptiness, kind, tag, length, equality or membership test.
The changed callers retain that final head projection and all following tests.

Every removed accepting-path `tailList` is accounted for below. Positions are
zero-based list offsets; trace indices are zero-based entries in baseline
`builtins`. The complete calls, suffix hashes and spine links are preserved in
`claim-removed-tails.json` in the probe directory.

| Changed source location | Baseline trace indices | List and positions walked by the removed calls | Calls removed | Tests retained at those positions |
| --- | --- | --- | ---: | --- |
| `src/adabasic/basic_ctx_decode.ml:328` | 76 | ScriptContext fields 0 → 1, redeemer | 1 | Exact-3 tests at offsets 0, 1, 2 and terminal 3; redeemer head remains. This fixture never tests the redeemer's Data shape. |
| `src/adabasic/basic_ctx_decode.ml:331` | 78–79 | ScriptContext fields 0 → 1 → 2, ScriptInfo | 2 | Same exact-3 tests; ScriptInfo head, kind test, unwrap, purpose tag and exact arity remain. |
| `src/adabasic/basic_ctx_decode.ml:1202` | 118 | ScriptInfo fields 0 → 1, Maybe datum | 1 | Exact-2 tests at 0, 1, terminal 2; spent-reference head/kind/tag/arity and both field-kind checks remain; Maybe head/kind/unwrap/tag comparisons and Just field-count check remain. |
| `src/adabasic/basic_ctx_decode.ml:1297` | 157 | Datum fields 0 → 1, Deadline | 1 | Exact-2 tests at 0, 1, terminal 2; both field heads, beneficiary bytes unwrap/28-byte check and deadline integer kind/unwrap remain. |
| `src/adabasic/basic_ctx_decode.ml:414` | 162–169 | TxInfo fields 0 → 1 → … → 8, signatories | 8 | Exact-16 tests at every offset 0–15 and terminal 16; signatories head, list-kind test/unwrap, every element's bytes-kind/unwrap/28-byte checks and terminal emptiness test remain. |
| `src/adabasic/basic_ctx_decode.ml:860` | 186–192 | TxInfo fields 0 → 1 → … → 7, validity range | 7 | Same exact-16 tests, including trailing unread cells 9–15; range head/kind/unwrap/tag/arity and all lower-bound checks remain. |
| `src/adabasic/basic_ctx_decode.ml:483` | 226 | Lower Bound fields 0 → 1, Closure | 1 | Exact-2 tests at 0, 1, terminal 2; Extended and Closure heads remain, as do Closure kind/unwrap/empty fields, finite Extended tag/payload checks, both open/closed comparisons and deadline comparison. |
| Total | | | 21 | No test at an intermediate or destination position disappears. |

This also preserves checks of data that business logic does not read. The full
TxInfo envelope walk remains, the spent-reference id/index kinds remain even
though those fields are not unwrapped or used, every declared datum field is
still decoded, and the complete signatory list is validated before membership.
No previously redundant explicit test was removed.

**F2 — No replacement by a builtin fault, rejection-kind change, or added
path work found.** `src/adabasic/basic_ctx_decode.ml:322`, `:362`, `:480`,
`:1237` keep the full arity guards dominating the substituted heads. The
Data-kind guards in the existing unwrap helpers (line 62) remain. The whole
signer-validation loop at line 438 remains before the membership operation;
`basic_general_cps.ml:363` still sequences context → datum → signers → lower
bound → upper bound → redeemer → body. Both Maybe tag comparisons and both
closure tag comparisons still execute where the baseline executes them,
including when the first comparison determines the later dispatch.

For all 109 targeted contexts, ordered traces match after deleting only
`tailList` calls: each non-tail call has the same builtin name, argument
structural hashes and sizes (including exact integer operands). There are no
insertions, replacements, reordered non-tail operations, or increases in any
CEK step category. Verdicts and rejection kinds also match independently in the
fixed evaluator: 17 accept, 92 reject/check, zero evaluator faults and zero
experiment errors. This supports the source argument on both accepting and
rejecting paths; it does not treat two setup failures as equal rejections.

Strict-rule probes include non-bytes and wrong-length signers *after* an already
matching beneficiary, malformed datum deadline with an empty signer list,
all short TxInfo prefixes (including missing unread trailing fields), and wrong
spent-reference shapes. They still reject/check. Malformed redeemers, unused
upper bounds and an altered unused TxInfo field that the baseline does not
validate still have the same accepting behavior and trace. These accepts record
baseline behavior; they are not claims that such data is ledger-valid.

For general source paths, `exact_tracked` adds no dynamic tests or traversal;
all policy branches remain. With ledger-context off, context/signers/range/Maybe
projection retains the old unchecked `nth` path, and the new empty-string tail
sentinels are not referenced. Datum arity validation still runs under that
policy and can reuse its own proven tails. With purpose off, purpose arity and
spent-reference checks still run as before. Fault-guard behavior is unchanged.
Those policy observations and upper-bound consumers are source-reviewed, not
newly compiled runtime qualifications.

**F3 — The CPU saving is traversal reuse, with checks retained.**
`src/adabasic/basic_ctx_decode.ml:247`, `:322`, `:362`, `:480`, `:1237` expose
tails already computed by shape checks; `basic_general_cps.ml:328`, `:336`,
`:344`, `:352` pass them to the consumers. Independent `attribute.py` runs agree
exactly with fixed pluc: residual CPU = 0 and residual memory = 0 on both sides.

| vesting_claim metric | Baseline | Changed | Change |
| --- | ---: | ---: | ---: |
| CPU | 44,746,157 | 42,359,234 | −2,386,923 (−5.334364%) |
| Memory | 156,688 | 151,816 | −4,872 |
| tailList calls | 53 | 32 | −21 |
| Non-tail builtin calls | 209 | 209 | Same ordered operands |
| nullList / headList | 44 / 18 | 44 / 18 | 0 / 0 |
| chooseData / equalsInteger | 17 / 13 | 17 / 13 | 0 / 0 |
| unConstrData / fstPair / sndPair | 10 / 10 / 10 | 10 / 10 / 10 | 0 / 0 / 0 |
| Variable / application CEK steps | 385 / 621 | 364 / 600 | −21 / −21 |
| Flat bytes (controller) | 1,451 | 1,409 | −42 |

All other builtin counts and every other CEK step category are unchanged on
this path. Each tailList costs 81,663 CPU: 21 × 81,663 = 1,714,923 builtin CPU.
The 42 removed variable/application steps cost 42 × 16,000 = 672,000 CPU.
Their sum is exactly 2,386,923. Memory falls by 21 × 32 builtin units plus
42 × 100 step units = 4,872. The original roughly 1.9M figure measured walk
builtins; total evaluator saving also includes these CEK steps.

`reuse.py` independently reports 10 decoded objects before and after, zero
repeated-decode CPU and zero re-projection CPU on both sides. Its
`repeat_walk_cpu` is 1,872,506 → 157,583. The remaining 157,583 is the
membership `nullList` (74,433) plus `headList` (83,150) on the validated signer
list. They remain deliberately; this experiment does not eliminate those
checks. Exact repeated-decode zero must not be read as zero repeated list work.

**F4 — The implementation is general; measured artifact impact is one
program.** `src/adabasic/basic_general_cps.ml:290`, `:318`, `:363` and
`basic_ctx_decode.ml:312`, `:398`, `:477`, `:851`, `:960`, `:1195` apply to
validators owned by this general lowering, without a fixture-name match.
Source constructs whose generated output can change are:

- `ANY CONTEXT Ctx` and named-purpose `... CONTEXT Ctx` validators, including
  otherwise empty `ACCEPT` bodies routed here: ScriptContext field projections
  reuse the exact-3 walk. Named SPENDING, MINTING, CERTIFYING, REWARDING, VOTING
  and PROPOSING keep their existing purpose-specific tags and arities.
- Typed `Ctx.Datum` reads (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`, or the
  corresponding typed datum block): reuse ScriptInfo offset 1 and datum record
  offsets 1 through arity−1. Every supported declared field is still decoded,
  including unused fields; supported types are Integer, PosixTime, Lovelace,
  PaymentKeyHash, ByteString and TxId.
- `Ctx.Signers` reads and membership expressions over them: reuse TxInfo offset
  8. Whole-list validation and membership behavior are unchanged.
- `Ctx.ValidityStart` reads/comparisons: reuse TxInfo offset 7 and the lower
  Bound's closure tail. `Ctx.ValidityEnd < bound` / `<= bound` fences can reuse
  the same range tail and upper Bound closure tail. Infinity, open/closed and
  malformed-data rules are unchanged in the source.
- Combinations with redeemer-tag dispatch and other statements accepted by the
  pure CPS body driver can inherit these context projection changes. The
  redeemer decoder itself is unchanged, and this fixture does not invoke it.

Pure validators without a purpose, structural validators without CONTEXT,
parameterized validators and bodies declined by this route retain their owners
and refusals. Other enrolled compilation routes are not edited. Byte comparison
of both complete sets of 66 measured `.uplc` files finds exactly one difference:
`locked-fc01-adabasic.uplc`. The other 65 are byte-identical. This is verified
artifact scope, not a promise that other general-lowered source programs would
be unchanged.

**Probe table.** These 109 contexts are constructed from `vesting_claim` in
`review_probes.py`; every evaluation uses the full fixed pluc path. `check`
means an explicit error term, while a builtin fault would be `evaluator`.
The final column compares the complete ordered non-tail builtin trace, not
just verdicts or aggregate call counts. Raw arguments, context digests,
outcomes, trace differences and CEK deltas are in `probes.json`; full traces
are `trace.{baseline,changed}.<probe>.json`.

| Probe | Baseline | Changed | Same checks in trace |
| --- | --- | --- | --- |
| `vesting_claim` | accept | accept | yes |
| `signers.empty` | reject/check | reject/check | yes |
| `signers.missing_beneficiary` | reject/check | reject/check | yes |
| `signers.beneficiary_last` | accept | accept | yes |
| `signers.beneficiary_last_33` | accept | accept | yes |
| `signers.beneficiary_first` | accept | accept | yes |
| `signers.integer_before_beneficiary` | reject/check | reject/check | yes |
| `signers.integer_after_beneficiary` | reject/check | reject/check | yes |
| `signers.field_integer` | reject/check | reject/check | yes |
| `signers.constr_before_beneficiary` | reject/check | reject/check | yes |
| `signers.constr_after_beneficiary` | reject/check | reject/check | yes |
| `signers.field_constr` | reject/check | reject/check | yes |
| `signers.list_before_beneficiary` | reject/check | reject/check | yes |
| `signers.list_after_beneficiary` | reject/check | reject/check | yes |
| `signers.field_list` | reject/check | reject/check | yes |
| `signers.map_before_beneficiary` | reject/check | reject/check | yes |
| `signers.map_after_beneficiary` | reject/check | reject/check | yes |
| `signers.field_map` | reject/check | reject/check | yes |
| `signers.bytes0_after_beneficiary` | reject/check | reject/check | yes |
| `signers.bytes27_after_beneficiary` | reject/check | reject/check | yes |
| `signers.bytes29_after_beneficiary` | reject/check | reject/check | yes |
| `validity.closed_998` | reject/check | reject/check | yes |
| `validity.closed_999` | reject/check | reject/check | yes |
| `validity.closed_1000` | accept | accept | yes |
| `validity.closed_1001` | accept | accept | yes |
| `validity.closed_2000` | accept | accept | yes |
| `validity.open_998` | reject/check | reject/check | yes |
| `validity.open_999` | accept | accept | yes |
| `validity.open_1000` | accept | accept | yes |
| `validity.lower_extended_tag0` | reject/check | reject/check | yes |
| `validity.lower_extended_tag2` | reject/check | reject/check | yes |
| `validity.lower_extended_tag3` | reject/check | reject/check | yes |
| `validity.interval_kind` | reject/check | reject/check | yes |
| `validity.interval_tag` | reject/check | reject/check | yes |
| `validity.interval_empty` | reject/check | reject/check | yes |
| `validity.interval_short` | reject/check | reject/check | yes |
| `validity.interval_long` | reject/check | reject/check | yes |
| `validity.lower_bound_kind` | reject/check | reject/check | yes |
| `validity.lower_bound_tag` | reject/check | reject/check | yes |
| `validity.lower_bound_empty` | reject/check | reject/check | yes |
| `validity.lower_bound_short` | reject/check | reject/check | yes |
| `validity.lower_bound_long` | reject/check | reject/check | yes |
| `validity.closure_kind` | reject/check | reject/check | yes |
| `validity.closure_tag2` | reject/check | reject/check | yes |
| `validity.closure_extra` | reject/check | reject/check | yes |
| `validity.finite_kind` | reject/check | reject/check | yes |
| `validity.finite_empty` | reject/check | reject/check | yes |
| `validity.finite_extra` | reject/check | reject/check | yes |
| `validity.finite_integer_kind` | reject/check | reject/check | yes |
| `unread.upper_integer` | accept | accept | yes |
| `unread.upper_bad_closure` | accept | accept | yes |
| `unread.redeemer_constr_empty` | accept | accept | yes |
| `unread.redeemer_constr_extra` | accept | accept | yes |
| `unread.redeemer_list` | accept | accept | yes |
| `unread.redeemer_map` | accept | accept | yes |
| `unread.redeemer_bytes` | accept | accept | yes |
| `unread.txinfo_field15_kind` | accept | accept | yes |
| `shape.maybe_nothing` | reject/check | reject/check | yes |
| `shape.maybe_nothing_extra` | reject/check | reject/check | yes |
| `shape.maybe_tag_2` | reject/check | reject/check | yes |
| `shape.maybe_just_extra` | reject/check | reject/check | yes |
| `shape.maybe_just_empty` | reject/check | reject/check | yes |
| `shape.maybe_integer` | reject/check | reject/check | yes |
| `shape.datum_tag_1` | reject/check | reject/check | yes |
| `shape.datum_extra_field` | reject/check | reject/check | yes |
| `shape.datum_missing_field` | reject/check | reject/check | yes |
| `shape.datum_integer` | reject/check | reject/check | yes |
| `shape.reference_tag_1` | reject/check | reject/check | yes |
| `shape.reference_extra_field` | reject/check | reject/check | yes |
| `shape.reference_integer` | reject/check | reject/check | yes |
| `datum.beneficiary_kind` | reject/check | reject/check | yes |
| `datum.beneficiary_length27` | reject/check | reject/check | yes |
| `datum.deadline_kind` | reject/check | reject/check | yes |
| `datum.empty` | reject/check | reject/check | yes |
| `datum.bad_deadline_unsigned` | reject/check | reject/check | yes |
| `purpose.minting` | reject/check | reject/check | yes |
| `purpose.certifying` | reject/check | reject/check | yes |
| `purpose.rewarding` | reject/check | reject/check | yes |
| `purpose.voting` | reject/check | reject/check | yes |
| `purpose.proposing` | reject/check | reject/check | yes |
| `shape.scriptinfo_prefix0` | reject/check | reject/check | yes |
| `shape.scriptinfo_prefix1` | reject/check | reject/check | yes |
| `shape.scriptinfo_extra` | reject/check | reject/check | yes |
| `shape.scriptinfo_kind` | reject/check | reject/check | yes |
| `shape.context_prefix0` | reject/check | reject/check | yes |
| `shape.context_prefix1` | reject/check | reject/check | yes |
| `shape.context_prefix2` | reject/check | reject/check | yes |
| `shape.context_extra` | reject/check | reject/check | yes |
| `shape.context_tag` | reject/check | reject/check | yes |
| `shape.context_kind` | reject/check | reject/check | yes |
| `shape.txinfo_prefix0` | reject/check | reject/check | yes |
| `shape.txinfo_prefix1` | reject/check | reject/check | yes |
| `shape.txinfo_prefix2` | reject/check | reject/check | yes |
| `shape.txinfo_prefix3` | reject/check | reject/check | yes |
| `shape.txinfo_prefix4` | reject/check | reject/check | yes |
| `shape.txinfo_prefix5` | reject/check | reject/check | yes |
| `shape.txinfo_prefix6` | reject/check | reject/check | yes |
| `shape.txinfo_prefix7` | reject/check | reject/check | yes |
| `shape.txinfo_prefix8` | reject/check | reject/check | yes |
| `shape.txinfo_prefix9` | reject/check | reject/check | yes |
| `shape.txinfo_prefix10` | reject/check | reject/check | yes |
| `shape.txinfo_prefix11` | reject/check | reject/check | yes |
| `shape.txinfo_prefix12` | reject/check | reject/check | yes |
| `shape.txinfo_prefix13` | reject/check | reject/check | yes |
| `shape.txinfo_prefix14` | reject/check | reject/check | yes |
| `shape.txinfo_prefix15` | reject/check | reject/check | yes |
| `shape.txinfo_extra` | reject/check | reject/check | yes |
| `shape.txinfo_tag` | reject/check | reject/check | yes |
| `shape.txinfo_kind` | reject/check | reject/check | yes |

The five locked matrices were also freshly evaluated from the supplied UPLC,
without compiling: 118 rows × 5 fixtures × 2 versions = 1,180 evaluations.
Each regenerated context digest matched its saved row. Each artifact digest
matched matrix metadata; every fresh verdict/kind matched the saved verdict/kind.

| Locked fixture | Baseline accept / reject(check) | Changed accept / reject(check) | Changed rows differing from PasCard |
| --- | ---: | ---: | ---: |
| locked-fc01-adabasic | 48 / 70 | 48 / 70 | 0 |
| locked-fc01-cabol | 48 / 70 | 48 / 70 | 0 |
| locked-fc01-cardalog | 48 / 70 | 48 / 70 | 0 |
| locked-fc01-karda | 48 / 70 | 48 / 70 | 0 |
| locked-fc01-pascard | 48 / 70 | 48 / 70 | Reference |

`guard.py equal` exits 0 for both the supplied changed matrix and the fresh
changed matrix, using all five cases and PasCard as reference. `guard.py compare`
exits 0 with `[]` for both complete supplied matrices and for the fresh five-case
matrices. The five fixtures therefore remain one matrix, verdict and kind
included. These guard comparisons do not replace the stricter source/trace
review above.

**What I checked and how to reproduce it.** All runtime work used
`direnv exec /Users/angerman/Projects/zw3rk/cabol`; no compiler build was run.
Only the dossier and the designated probe directory were written. No commit
was made. Runtime evidence uses the supplied frozen artifacts; broader general
source behavior is established by code review rather than newly built examples.
The live rejudge slot's compiler is not pinned to this candidate anymore, so it
was not used to manufacture additional candidate artifacts.

Paths used below (run from the review checkout):

```sh
TAKEOVER=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
PROBES="$TAKEOVER/codex/eq/costexp-adabasic-vesting-probes"
RUN="$TAKEOVER/cost-run"
STEM=adabasic-vesting-redescent.5c1c3d012341
BASE_UPLC="$RUN/baseline/measure.work/locked-fc01-adabasic.uplc"
CHANGED_UPLC="$RUN/rejudge-work/$STEM.measure.work/locked-fc01-adabasic.uplc"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
TRACER=/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe
```

- Read the exact two-file diff, relevant decoder consumers and CPS sequencing,
  the order, rejudge-log line 6 and controller attribution/reuse evidence.
  Confirmed HEAD and clean initial worktree. Ran
  `git diff b8c0dec22..379961b32 -- test/family/locked_fc01`: empty.
- Ran `direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$PROBES/review_probes.py"`:
  exit 0; 109 targeted comparisons, zero trace/verdict/kind mismatches, zero added
  CEK steps; 1,180 matrix evaluations. An initial probe-harness run stopped on a
  missing minting-builder argument; fixed the local probe helper and reran the
  complete script successfully. No failed setup result enters the tables.
- For each of `$BASE_UPLC` and `$CHANGED_UPLC`, ran
  `direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B scripts/cost/attribute.py --uplc "$UPLC" --context vesting_claim --tracer "$TRACER" --pluc "$PLUC" --json-out "$PROBES/attribute.$SIDE.json"`
  and
  `direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B scripts/cost/reuse.py --uplc "$UPLC" --context vesting_claim --tracer "$TRACER" --json-out "$PROBES/reuse.$SIDE.json"`:
  all four exit 0. Attribution cross-checks have zero residuals.
- Ran `guard.py equal MATRIX --case locked-fc01-adabasic --case locked-fc01-cabol --case locked-fc01-cardalog --case locked-fc01-karda --case locked-fc01-pascard --reference locked-fc01-pascard --json OUT`
  under the same direnv/Python invocation for the supplied changed matrix and
  `$PROBES/matrix.fresh.changed.json`: both exit 0. Exact expanded argv are
  recorded in `guard.commands.json`.
- Ran `guard.py compare "$RUN/baseline/matrix.json" "$RUN/rejudge-work/$STEM.matrix.json" --out "$PROBES/guard.compare.saved.json"`
  and `guard.py compare "$PROBES/matrix.fresh.baseline.json" "$PROBES/matrix.fresh.changed.json" --out "$PROBES/guard.compare.fresh.json"`
  under the same direnv/Python invocation: both exit 0, no differences.
- Compared all 66 baseline and changed measured artifacts, recording both
  SHA-256 values in `artifact-comparison.json`. Checked that the baseline and
  changed AdaBasic measure artifacts each equal their respective matrix artifact.

Artifact pins:

| Artifact | SHA-256 |
| --- | --- |
| Baseline AdaBasic UPLC | `b139298bfd29ce72ac19e6510cc71239939ec398bbc8e9f429fe78889ed89e9d` |
| Changed AdaBasic UPLC | `539a8e2ea11e0049a5eebf499fbf85f49a80acca8d44b89ad33098ae089ebf96` |
| Frozen AdaBasic fixture source (matrix metadata) | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| Protocol parameters (both matrices) | `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7` |

Fixed executable path is as above; its reported version in matrix metadata is
`pluc version 0.2.0` despite the Nix store package label `pluc-0.1.0`.

Evidence: [probe driver](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/review_probes.py),
[targeted results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/probes.json),
[summary](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/summary.json),
[removed-tail audit](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/claim-removed-tails.json),
[matrix reruns](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/matrix-reruns.json),
[guard command records](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/guard.commands.json),
[artifact comparison](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/artifact-comparison.json),
[baseline attribution](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/attribute.baseline.json),
[changed attribution](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/attribute.changed.json),
[baseline reuse](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/reuse.baseline.json),
[changed reuse](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-adabasic-vesting-probes/reuse.changed.json).

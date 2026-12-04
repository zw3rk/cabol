verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1 independent dropped-check/soundness review. Author: muse, worker of
`scripts/cost/loop.py`. Scope: exactly `git diff b8c0dec22..51938e5fc`, comprising
`src/cps/transform.ml`, `transform_context.ml`, `transform_context.mli`,
`transform_expr.ml`, and `transform_v3_helpers.ml`. Reviewed HEAD:
`51938e5fcc97b39f50b60f73f3758b6d8c5bfc76`.

The FC03 artifacts pass the requested differential probes. Part A is sound.
Parts B/C require changes before keeping this shared compiler transformation:
procedure-entry binding changes evaluation paths, some datum projections change
values, and caches survive rebinding of their source records.

Evidence paths below use these abbreviations:

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/costexp-fc03-probes"
B="$T/cost-run/baseline/measure.work"
C="$T/cost-run/work/fc03-cabol-walk-reuse.393a76ac945e.measure.work"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

**F1 (high): both caches execute partial decodes before paths that previously
never read that data.** `src/cps/transform.ml:1180`, `:1196`, `:1207`, and `:5450`.
`decode_once_spec` scans every paragraph (`:1116`) for syntactic mentions inside
loops. It proves neither reachability nor execution of a decode. Both strict
`TLet` RHSs then run before the entire procedure, including branches and the
loop-entry test. The signatories binding runs before the datum binding.

The preamble does not establish totality of these RHSs. For untagged spending
records, `src/cps/transform.ml:6098` validates the Just wrapper and its one field,
then binds the enclosed datum without testing its kind. The new `UnConstrData`
can therefore fault on an otherwise unread datum. A PIC/OCCURS signatory
declaration, as in FC03, does not establish the typed PAYMENT-KEY-HASH boundary
validation; its new `UnListData` can similarly fault on an unread field.
Preamble placement preserves its existing checks but does not justify hoisting
these additional decodes.

Concrete baseline executions, all with the provided existing baseline compiler
and fixed evaluator, are saved under P:

- `zero_loop_datum.cabol`: the redeemer is 0, so a loop starting at 1 executes
  zero times. With datum `I 0`, baseline **accepts**. The changed CPS places
  `UnConstrData(I 0)` before the loop test, predicting an evaluator rejection.
- `branch_skips_signatories.cabol`: redeemer 0 selects ACCEPT; only the other
  branch walks signatories in a loop. With signatories `I 0`, baseline
  **accepts**. The changed CPS unlists that field before the branch, predicting
  an evaluator rejection.
- `early_reject_datum.cabol`: redeemer 0 explicitly rejects before a later
  datum-reading loop. With datum `I 0`, baseline rejects as **check**. The changed
  CPS predicts **evaluator**, preempting the explicit rejection.

Even well-formed skipped data acquires decode/projection cost. Uncalled
paragraphs and mentions in writes can also fire the syntactic spec; neither
requires a reachable read. An entry-point distinction within a procedure is
not preserved by this all-paragraph scan. These broader changed-compiler
executions are predictions from the reviewed CPS, not measured verdicts: no
changed compiler was available and none was built.

Required change: bind on a baseline-equivalent first decode path, then reuse
only in the dominated region. For a loop-body-only read, retain the loop-entry
test and intervening guards before decoding; do not hoist from an optional
branch or uncalled paragraph. Sharing outside that region requires evidence
that the same decode already executes on every affected path. Preserve the
baseline rejection kind and order, as well as the explicit checks. Do not
solve this by adding blanket validation of previously unread data.

**F2 (high): dropping the datum prefix can select a different value.**
`src/cps/transform_expr.ml:95`, `:112`, and `:119`. The integer drop count is
arithmetically correct for a path through a datum *if that prefix produces the
preamble-bound datum*. That equality is not true for all paths the resolver
accepts. Matching a datum name inside `field_path` does not prove it.

`qualified_prefix.cabol` is accepted by the baseline compiler and evaluator.
It reads THRESHOLD in a loop, then tests
`THRESHOLD OF MULTISIG-DATUM OF SCRIPT-INFO = 0`. The exact qualified resolution
is root SCRIPT-INFO, path `[MULTISIG-DATUM; THRESHOLD]`, positions `[0; 1]`.
The legacy untagged Spending ScriptInfo is
`Constr 1 [TxOutRef; Just(datum)]`, so baseline navigation selects field 1 of
TxOutRef: its output index, `I 0` in the supplied accepting context. The new
code drops position 0 and reads position 1 from the separately unwrapped
datum: `I 2`. Baseline **accepts**; the changed CPS predicts an explicit
**rejection**. This is an existing public projection inconsistency, but this
cost experiment is not authorized to change it. For a qualified reference to
the datum group itself, the empty-suffix case likewise substitutes the whole
preamble-bound datum for the baseline ancestor projection.

Required change: restrict this cache route to resolutions rooted at the actual
preamble datum binder (`same_ident result.param_name datum_name`). Preserve
the historical route for an ancestor-rooted path unless the exact prefix is
proved to yield that same Data value, with the same required decodes/checks.
Treat any intended repair of legacy qualified projection semantics separately.

**F3 (high): caches remain stale when source bindings are shadowed/reassigned.**
`src/cps/transform.ml:1178`, `:1194`, and
`src/cps/transform_expr.ml:124`; `src/cps/transform_v3_helpers.ml:1138`.
The caches remember entry values, while baseline field access navigates the
current source record binding. The spec has no write/shadowing exclusion.
Ordinary context copies, including loop contexts at
`src/cps/transform_perform.ml:424`, retain both cache options. PERFORM marker
substitution does not invalidate them. The source language accepts MOVE to
these record names (`src/cps/transform.ml:2280`, `:2311`).

Two additional baseline probes compile and run through the public CLI:

- `rebind_datum_root.cabol` constructs a Constr from TX-SIGNATORY and moves it
  to MULTISIG-DATUM before its loop. The new field 1 is bytes; baseline's
  THRESHOLD comparison rejects with an `unIData` evaluator fault. The changed
  cache still contains original threshold `I 2`, predicting **acceptance**.
- `rebind_txinfo_root.cabol` moves SCRIPT-INFO to TX-INFO before the loop.
  Baseline signatory navigation rejects with `tailList: empty list`. The new
  list cache reads the original `v3_txinfo_fields`, and the original datum
  cache supplies SIGNATORY(1); membership succeeds, predicting **acceptance**.

These two changed outcomes are also code-derived predictions, pending an exact
changed compiler. The saved baseline diagnostics establish that these are
supported source programs and actual baseline rejections, not setup failures.

Required change: invalidate/rebind the cache when its source record changes,
including shadowing through loop accumulators, pattern bindings, and PERFORM
bodies. A conservative bounded repair is to disable each new cache for a
procedure that can write/shadow its root (and any ancestor used to derive it).
Restrict reuse to the same binding identity. Do not introduce a new prohibition
on currently accepted source writes as part of this optimization.

Required verification after those changes: run the six saved source probes
with the exact revised compiler and compare verdict **and rejection kind** to
`P/source_results.baseline.json`; add focused regressions for these paths,
including nested loops/paragraph calls and an uncalled paragraph. Repeat the
FC03 probes and the existing guard comparison. Keeping only A and reverting B/C
is also a valid bounded resolution of all three findings.

Probe table: supplied FC03 UPLC, executed on both sides with the fixed pluc.
`check` means an explicit error term; `evaluator` means a builtin fault.

| Probe | Baseline | Changed | Equal verdict/kind |
|---|---|---|---|
| accepting | accept | accept | yes |
| datum_wrong_tag_7 | accept | accept | yes |
| datum_short_zero | reject (evaluator) | reject (evaluator) | yes |
| datum_short_one | reject (evaluator) | reject (evaluator) | yes |
| datum_long_extra_integer | accept | accept | yes |
| datum_long_extra_map | accept | accept | yes |
| datum_not_constr | reject (evaluator) | reject (evaluator) | yes |
| datum_authorized_not_list | reject (evaluator) | reject (evaluator) | yes |
| datum_threshold_not_integer | reject (evaluator) | reject (evaluator) | yes |
| signatories_empty | reject (check) | reject (check) | yes |
| signatories_nonbytes_head | accept | accept | yes |
| signatories_nonbytes_tail | accept | accept | yes |
| signatories_duplicate_A_only | reject (check) | reject (check) | yes |
| signatories_duplicate_A_and_B | accept | accept | yes |
| signatories_missing_field | reject (check) | reject (check) | yes |
| signatories_not_list_integer | reject (evaluator) | reject (evaluator) | yes |
| signatories_not_list_constr | reject (evaluator) | reject (evaluator) | yes |
| wrong_purpose_minting | reject (check) | reject (check) | yes |
| wrong_purpose_rewarding | reject (check) | reject (check) | yes |
| wrong_purpose_certifying | reject (check) | reject (check) | yes |
| wrong_purpose_voting | reject (check) | reject (check) | yes |
| wrong_purpose_proposing | reject (check) | reject (check) | yes |

The wrong-tag, surplus-field, and non-bytes acceptances already occur in the
baseline; this change did not remove corresponding checks. Duplicating A alone
does not supply signer B; retaining A/B plus a duplicate still accepts. The
missing-field probe removes TxInfo position 8, making its arity 15. Wrong-purpose
probes replace ScriptInfo while retaining the accepting TxInfo and redeemer.

Supplemental source probes, with the baseline executed and the changed behavior
explicitly **unexecuted**:

| Source in P | Context argument in P | Baseline executed | Changed CPS predicts |
|---|---|---|---|
| zero_loop_datum.cabol | datum_not_constr.arg | accept | reject (evaluator) |
| branch_skips_signatories.cabol | signatories_not_list_integer.arg | accept | reject (evaluator) |
| early_reject_datum.cabol | datum_not_constr.arg | reject (check) | reject (evaluator) |
| qualified_prefix.cabol | accepting.arg | accept | reject (check) |
| rebind_datum_root.cabol | accepting.arg | reject (evaluator) | accept |
| rebind_txinfo_root.cabol | accepting.arg | reject (evaluator) | accept |

What I checked:

- **A — emptiness and element checks.** At
  `src/cps/transform_expr.ml:2436`, `PNullList` tests the same predicate as
  `PListLength == 0` for every finite UPLC list. `UnListData`, list constants,
  and list-building builtins supply proper strict lists; there is no improper
  tail on which length could discover an additional element-kind failure.
  A non-list faults at the first null test in either lowering. The nonempty
  branch alone reaches HeadList; TailList remains inside that branch after a
  failed EqualsData. `src/uplc/list_helpers.ml:99` counts using null/tail/add
  and never examines an element. The Data equality test and membership
  short-circuit remain unchanged. No element test or explicit empty-list
  guard is lost.
- **B — positions and preserved checks.** For a datum-rooted resolution,
  index -1 means drop 0; `[p; q]` selects datum field p, decodes that nested
  Constr, then selects q. The position resolver and baseline field analysis
  both count DataDescription siblings, skip ConditionName entries, and honor
  FIELD-INDEX. Nested record and OCCURS-group suffix projections preserve
  their list indexing, element Constr navigation, and scalar unwraps. Bare
  numeric REDEFINES reads still go through the existing base-field extraction
  before this route; this patch does not repair or change their storage layout.
  No new arithmetic error was found for datum-rooted static chains. The
  ancestor-rooted case fails the needed value-identity premise (F2).
  Existing preamble kind/tag/arity checks, including checks of declared typed
  but unread TxInfo children, remain outside the procedure wrapper. The legacy
  untagged datum record itself had no blanket tag/exact-field-count/type walk;
  baseline TSelect codegen at `src/uplc/codegen_textual.ml:442` uses partial
  UnConstrData/SndPair/tail/head navigation. Its observed wrong-tag and long-list
  behavior is preserved on FC03, and intermediate suffix decodes/leaf unwraps
  remain. The problem is changed paths/values, not a removed fixture tag check.
- **C — ledger rejection, index, and list identity.**
  `find_txinfo_var` still runs at `src/cps/transform_v3_helpers.ml:1131` before
  testing the cache; its R1 diagnostic at `:544` is preserved. The firing spec
  also excludes R1. The cache guard compares exactly against TxInfo.signatories
  (8); the new RHS uses that same constant and applies one UnListData. For the
  unchanged ledger TxInfo binding, eight tails then head selects exactly the
  Data that the old with_txinfo_list_field selected; there is no sort, filter,
  deduplication, or element unwrap. This identity fails after rebinding (F3),
  and eager execution fails path preservation (F1).
- **Dominance and scope.** The wrappers dominate all transformed paragraph,
  loop, and substituted PERFORM uses. They are inside the preamble, so datum
  and `v3_txinfo_fields` are bound. Existing named-purpose rejection precedes
  these wrappers; wrong-purpose FC03 contexts reject explicitly on both sides.
  Datum caching is limited to Named Spending with untagged ScriptInfo;
  signatories caching can fire for any non-R1 purpose, including ANY. Fresh
  variable/continuation generation is shared and reset per compilation. Both
  options start at None in empty_context, so there is no cross-program cache
  leak. Nested statement contexts retain the bindings and paragraphs share
  them as intended. No new generated-name collision was found. Their excessive
  lifetime across source binding changes is F3; dominance alone is insufficient.

The saving is real on FC03 and consistent with the three code changes. The
independently executed accepting row reproduces **85,789,327 -> 60,914,453 CPU**
and **281,863 -> 191,781 memory**. I read the controller's attribution/reuse JSON
and recomputed the deltas in `P/trace_comparison.json`. Both trace totals have
zero residual and exact fixed-pluc cross-checks. Builtin CPU is
41,901,227 -> 30,978,353, a saving of **10,922,874**; CEK steps save
**13,952,000**. Total saving: **24,874,874 CPU**.

| Builtin | Count delta (changed - baseline) | Saved CPU |
|---|---:|---:|
| addInteger | -14 | 1,416,912 |
| equalsInteger | -12 | 627,996 |
| headList | -4 | 332,600 |
| ifThenElse | -26 | 1,977,274 |
| nullList | -14 | 1,042,062 |
| sndPair | -10 | 1,419,920 |
| tailList | -46 | 3,756,498 |
| unConstrData | -10 | 245,880 |
| unListData | -4 | 103,732 |
| equalsData | 0 (9 -> 9) | 0 |

Five authorized datum keys each search the two-element transaction signatory
list. A matches at its head; B at its second element; the other three miss.
Baseline therefore makes 12 per-level length/zero probes and traverses 14 list
cells solely inside length walks. Their removal accounts for -14 addInteger,
-12 equalsInteger, -14 nullList, -26 ifThenElse, and 14 of the 46 removed tails:
**6,207,526 builtin CPU**. This is the removal of a quadratic worst-case
membership implementation, not removal of the nine Data comparisons.

Signatory reuse saves four of five field-8 navigations (32 tails, four heads,
four UnListData); reusing preamble TxInfo fields also avoids five TxInfo
decodes/projections. Datum decoding falls from six to one, saving five more
UnConstrData/SndPair calls. Together B/C account for **4,715,348 builtin CPU**.
The five structural decode hashes are all retained; the two six-decode objects
become one decode each. Exact decode-repeat plus reproject CPU is
**1,665,800 -> 0**. That does not mean all repeated list work disappeared:
the reuse tool's repeat-walk metric is **1,196,025 -> 2,497,300**, with different
list-sharing identities; the five legitimate membership searches remain.

The order's “at most 2.9M CPU” prediction is refuted as an upper bound on total
gain. Its 2,861,825 narrow repeated-operation charges omit the full removed
navigation/control/step costs. The observed larger saving is accounted for by
the code and trace; it is not, by itself, evidence of preserved semantics.

CABOL constructs whose generated output can change, for the controller's
corpus comparison:

1. Every condition lowering through cond_contains_walker: CONTAINS (identifier
   or general operand), its negation, and item IN array, in IF/EVALUATE/ASSERT
   or other condition positions. No loop is needed for A. All list origins and
   purposes using this walker are affected.
2. Untagged Named Spending procedures with a datum-member name mentioned in
   PERFORM VARYING/UNTIL conditions or bodies, or map-loop bodies. Nested
   branches, EVALUATE/MATCHING arms, size-error handlers, SEARCH arms and every
   declared paragraph can contribute. Once fired, the new route applies to
   datum projections throughout the procedure, including outside the loop,
   qualified ancestor paths, nested groups and OCCURS reads. Syntactic mentions
   can include destinations/qualifiers, not just executed reads.
3. Any non-R1 procedure with a similarly mentioned name carrying FIELD-INDEX
   SIGNATORIES (8). Once fired, all with_iter_list consumers of that field can
   change: CONTAINS/IN, LENGTH OF, and INSPECT TALLYING FOR ALL or ALL OF a value.
   This includes consumers in other paragraphs/outside loops. A plain PERFORM
   paragraph call is opaque to the detector, but a loop in a declared paragraph
   is scanned even if the paragraph is uncalled. Tagged datum declarations do
   not disable the independent signatories optimization.
4. The same procedures with early exit/rejection, a zero-iteration loop,
   optional branches, or root writes/shadowing: those are the discriminating
   cases that a fixture-only byte diff can miss (F1/F3).

I compared the supplied measure.work bytes: exactly **1 of 66** UPLC files
differs, `fc03-cabol-ref.uplc`. I also compared the existing matrix documents:
71 cases (66 measured, five excluded), with **8,963 stored rows**; their raw
row lists are identical. The real guard compare returned exit 0, `no flips`.
The changed matrix's five locked-FC01 language fixtures each have 118 rows;
the real guard equal returned exit 0, all equal to locked-fc01-pascard. These
are checks of supplied stored evidence, not a rebuilt or re-evaluated campaign.
They do not cover the new source counterexamples.

Commands and reproducibility:

```sh
# Executed: 22 contexts, both supplied FC03 artifacts, fixed evaluator only.
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/probe_fc03.py"
# exit 0; 44 evaluations; every verdict and rejection kind agrees.

# Executed: six public-source compilations with the existing baseline binary.
python3 -B "$P/source_probes.py" \
  --compiler "$T/cost-run/baseline-wt/_build/install/default/bin/cabol" \
  --label baseline
# exit 0; all six compile and evaluate; results in source_results.baseline.json.

python3 -B scripts/cost/guard.py compare \
  "$T/cost-run/baseline/matrix.json" \
  "$T/cost-run/work/fc03-cabol-walk-reuse.393a76ac945e.matrix.json" \
  --out "$P/matrix-compare.json"
# exit 0; no flips; []

python3 -B scripts/cost/guard.py equal \
  "$T/cost-run/work/fc03-cabol-walk-reuse.393a76ac945e.matrix.json" \
  --case locked-fc01-cabol --case locked-fc01-pascard \
  --case locked-fc01-adabasic --case locked-fc01-karda \
  --case locked-fc01-cardalog --reference locked-fc01-pascard \
  --json "$P/locked-equal.json"
# exit 0; all equal.
```

`P/results.json` records artifact/context hashes, verdicts, rejection kinds and
costs; each `.arg` and each evaluator stdout/stderr is preserved. Artifact SHA256:
baseline `dec7c8156113ad3a170ddf4d4e9e1eed065f2995828f4eae3c7c9bb1c65adb10`;
changed `5302d549ba44f046b4fb3ed672f834bf0894daf71c312bb483f8c86128e50ddd`.
The baseline compiler SHA256 matches the loop row:
`c7488e4471aa99a0ddb5c9032ed0e257a8e711c3ac3b820c9456473506937748`.
The fixed evaluator reports pluc version 0.2.0 despite its store basename.
Direnv reported denied cache-maintenance writes in the other checkout, then
used its cached shell and completed the probe command successfully.

For the controller: run `source_probes.py --compiler <exact-changed-cabol>
--label changed`, then compare `source_results.changed.json` against the saved
baseline. No changed-compiler source result is claimed here. The controller's
examples/test corpus recompilation remains separate and was not awaited or
repeated. No compiler/toolchain build, dune/lake build job, commit, or product
source edit was made for this review. Writes are limited to this dossier and P.

verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse, worker of scripts/cost/loop.py. Reviewed exactly
`b8c0dec22..dee12eea4` on `family/cost-exp/adabasic-decode-reuse`.
The measured saving is real and all differential probes agree. Three changes
are required before merging. F1 concerns the order's stricter test-retention
contract; it is not a discovered verdict flip. F2 and F3 concern the public
backend helpers beyond these fixtures.

**F1 — Retain the explicit Nothing predicate, once per shared wrapper.**

Location: `src/backend/residual_sc_fragment.ml:2998`, especially `:3007`;
caller `src/adabasic/basic_context_residual.ml:450`.
The old field walker explicitly compares the Maybe tag with `nothing_tag`
and branches to rejection (`src/backend/residual_sc_fragment.ml:2591`,
`:2626`). The new checked helper keeps the outer comparison with `just_tag`
but removes every occurrence of the Nothing comparison. These constants are
different: Just=0 and Nothing=1 (`src/common/plutus_v3.ml:137`).

The retained `tag == 0` check logically subsumes rejecting `tag == 1` on this
immutable wrapper. This explains equal verdicts and is not a substitution of a
builtin fault for a check. Nevertheless, it does not retain the same equality
test on the same or an equal value as required by the order. Deduplicating
identical Nothing tests is allowed by that rule; deleting all of them relies
on a different predicate.

Direct emitted-code evidence, from the supplied `measure.work/*.uplc`:

| Program | Baseline Maybe comparisons, UPLC lines | Changed |
|---|---|---|
| fc01-adabasic-claim | tag 0: 33; tag 1: 36, 38 | tag 0: 33 only |
| fc01-adabasic-port | tag 0: 33; tag 1: 36, 38 | tag 0: 33 only |
| fc05-adabasic-port | tag 0: 35; tag 1: 38, 40, 42, 44 | tag 0: 35 only |
| fc06-adabasic-port | tag 0: 34; tag 1: 37, 39, 41, 43 | tag 0: 34 only |
| fc07-adabasic-port | tag 0: 33; tag 1: 36 | tag 0: 33 only |

Required change: retain one explicit `tag == Nothing` rejection using the
shared wrapper/tag on paths that previously projected datum fields, alongside
the existing Just and shape checks. Share it across fields. Keep the old
zero-projection behavior: do not add this predicate to an empty-field path.
Make projection intent explicit in the helper interface if needed. Verify the
predicate in emitted UPLC, then remeasure; the current saving includes its
complete removal.

**F2 — Reserve callback term names before allocating helper temporaries.**

Locations: `src/backend/residual_sc_fragment.ml:2913`, `:2963`, `:3086`,
`:3133`. Both helpers allocate their outer names against an empty dummy
fragment. The later collision check examines only `callback.evidence`, not
the names in `callback.body`. Ordinary composition reserves all downstream
term names at `src/backend/residual_sc_fragment.ml:433`.

This is a general variable-capture defect. `leaf_term` is a supported callback
building block and records its site, but none of the term's internal or free
names (`src/backend/residual_sc_fragment.ml:818`). For scope `S`, wrapper site
`D`, and distinct leaf site `L`, let a callback leaf refer to an enclosing
parameter named:

```text
a4g_x53_x44_x64x61x74x75x6dx5fx73x63x6fx70x65x5fx63x74x78x5fx70x61x69x72_0
```

Both helpers introduce that exact name as their `ctx_pair`. Neither callback
metadata check sees the leaf reference, so it becomes a reference to the
decoded context pair. This follows from `binder_name`/`fresh` at `:351` and
`:359` and the emitted lexical nesting; this counterexample was reviewed at
source level, not executed. No fixture collision was observed.

Required change for both helpers: compute the deliberately exposed
`raw_fields` binder name first, obtain the callback, and construct the real
builder with that callback as downstream and the matching expected owner.
Reserve the exposed binding with `bind_downstream_name`; allocate all other
names with `fresh` against the callback term, including exact-list validator
names. Reject unintended capture with the normal duplicate-name diagnostic.
Keep ownership validation and the standalone Spending gate. Add focused
regressions for both helpers with free and shadowed leaf names matching outer
temporaries, plus a successful intended field-binding case. Appending callback
metadata alone does not repair this defect.

**F3 — Preserve callback evidence and generated-name inventories.**

Locations: `src/backend/residual_sc_fragment.ml:3044`, `:3207`.
Both calls to `finish` still use a builder whose downstream is the empty dummy
(`:2903`, `:3077`). `finish` copies evidence and generated names only from
builder-local metadata and that downstream (`:447`, `:448`). The callback's
executable body survives; its metadata does not.

Consequently the field projections and enclosed business/redeemer legs lose
their explicit evidence/use-name entries through this API. `to_source_map_locs`
uses these inventories directly (`:7246`). The existing decoded-context datum
wrapper explicitly retains both lists (`:2817`). Compiler fallback locations
do not restore the fragment API's missing evidence inventory. No generated
AdaBasic `.uplc.map` artifact was supplied for a direct final-map comparison;
this finding concerns the demonstrable metadata loss in the changed helper.

Required change: return outer evidence followed by callback evidence, and
outer generated names followed by callback generated names, preserving order,
uniqueness and ownership rules. Using the real callback downstream as in F2
lets `finish` do this normally. Retain applicable callback context metadata
under the existing composition rules. Check `to_source_map_locs` for nested
field, redeemer and business-leg sites in both helpers and the public CONTEXT
route. Update comments/interface documentation to describe the corrected
hygiene and evidence behavior.

**Probe table**

339 rows, 678 fresh evaluations; zero verdict differences, zero rejection-kind
differences, zero evaluator/setup errors. Each table cell is **baseline =
changed**. `A` = accept; `C` = explicit error-term rejection; `E` = builtin
evaluation/type fault rejection; `—` = inapplicable.

`V1` and `V2` are fc01 claim and port respectively; each column includes both
`vesting_claim` and `vesting_at_deadline`, which gave identical results for
every listed mutation. `VC`/`VV` are fc05 Cancel/Claim; `HC`/`HR` are fc06
Claim/Refund; `G` is fc07 gift. A combined row means every named variant gave
the displayed result. The full individual table and arguments are in
`results.tsv` and `results.json` in the probe directory below.

| Mutation of accepting context | V1 (2) | V2 (2) | VC | VV | HC | HR | G |
|---|---|---|---|---|---|---|---|
| Unchanged control | A | A | A | A | A | A | A |
| Maybe Nothing, empty or with extra field | C | C | C | C | C | C | C |
| Maybe tag 2, same fields | C | C | C | C | C | C | C |
| Maybe Just with extra field | C | C | C | C | C | C | C |
| Maybe Just empty | E | E | E | E | E | E | E |
| Maybe integer | E | E | E | E | E | E | E |
| Datum constructor tag 1 | C | C | C | C | C | C | C |
| Datum field list one short | E | E | E | E | E | E | E |
| Datum field list one long | C | C | C | C | C | C | C |
| Datum integer, bytes, list, or map | E | E | E | E | E | E | E |
| Datum field 0 wrong Data kind | E | E | E | E | E | E | E |
| Datum field 1 wrong Data kind | E | E | E | E | E | E | — |
| Datum field 2 wrong Data kind | — | — | E | E | E | E | — |
| Datum field 3 wrong Data kind | — | — | E | E | E | E | — |
| Redeemer integer, bytes, list, or map | A | A | E | E | E | E | A |
| Redeemer Constr 0 [] | A | A | C | A | E | E | A |
| Redeemer Constr 0 [I 0] | A | A | C | C | E | E | A |
| Redeemer Constr 99 [] | A | A | C | C | C | C | A |
| Same redeemer tag, field list one short | — | — | A | A | E | A | — |
| Same redeemer tag, field list one long | — | — | C | C | C | C | — |
| Each of the five non-Spending purposes | C | C | C | C | C | C | C |
| ScriptContext wrong tag | C | C | C | C | C | C | C |
| ScriptContext field list one short | E | E | E | E | E | E | E |
| ScriptContext field list one long | C | C | C | C | C | C | C |
| ScriptInfo field list one short | E | E | E | E | E | E | E |
| ScriptInfo field list one long | C | C | C | C | C | C | C |
| Spent reference wrong tag, extra field, or integer | C | C | C | C | C | C | C |

Row totals: V1 72, V2 72, VC 40, VV 40, HC 40, HR 40, G 35.
Empty redeemers have no field to remove, so their one-short probe repeats the
control. Some other replacements are valid controls for a branch or are
ignored by that program; their accepts are recorded honestly. Unread datum
fields were mutated independently: fc05 Cancel still faults for malformed
beneficiary/deadline/minimum, and fc06 Refund still faults for malformed
buyer/hashlock.

The short-list `E` results are pre-existing: `validate_exact_list` at
`src/backend/residual_sc_fragment.ml:574` walks the required tails before its
final null test. It can fault on a short list. The changed helper uses the
same function for Maybe and datum shapes. These results are not new
explicit-test-to-fault replacements.

**What was checked**

Scope and provenance: read the experiment order and line 1 of the loop log,
the complete five-file diff, relevant frontend callers, backend composition
and shape helpers, purpose/Maybe constants, contexts, evaluator classifier,
guard logic, stored matrices, and controller measurements. No compiler source,
fixture or existing evidence was modified. No dune, lake, build or commit was
run. Only this dossier and the authorized probe files were written.

Path review:

| Program and entry/action | Datum unwraps retained before body/dispatch |
|---|---|
| fc01 claim; fc01 port | beneficiary B, deadline I |
| fc05 Claim and Cancel | beneficiary B, custodian B, deadline I, minimum I |
| fc06 Claim and Refund | seller B, buyer B, hashlock B, deadline I |
| fc07 gift | beneficiary B |

The CONTEXT route still collects **all declared fields** and nests their
projections in declaration order (`basic_context_residual.ml:412`, `:437`).
The shared Spending/Maybe/datum walk dominates every use. Both fc05 actions
and both fc06 actions retain unwraps for fields their bodies do not read.
Maybe Just tag, Maybe exact arity, datum tag and datum exact arity remain in
the checked prefix. The only distinct removed predicate found is F1.
Purpose and spent-reference gates remain. Non-Spending paths reject before
datum decoding; no new purpose or entry begins decoding the datum.

For each of the five programs, parsed the emitted UPLC and compared the
entire subtree after its last datum-field binding. All five match after
decoding generated names and removing their final numeric identifier suffix.
This supports unchanged downstream redeemer dispatch, payload shape checks,
chooseData kind tests, unwraps, equality tests and business legs on every
branch, rather than relying solely on count equality. It is a structural
comparison of those subtrees, not a formal whole-program equivalence proof.
The changed envelope prefix was reviewed separately, including the actual
Maybe comparison sites listed in F1.

The other changed frontend call sites are legacy routes, not the five
differing fixture routes. `residual_sc_legs.ml:1133` still selects only the
same used keyhash/time fields and `:1238` emits no datum walk when none is
bound. `residual_sc_record.ml:917` still binds all declared fields and keeps
the no-field path untouched; its redeemer binding remains outside the datum
walk (`:946`). The new unchecked prefix retains the old explicit Nothing
rejection and deliberately adds no datum-tag/arity check. Its arity argument
only bounds projection indexes during compilation. No new data-kind check
or runtime envelope restriction was introduced there.

Other languages and stored guard evidence: byte-compared all 66 supplied UPLC
artifacts. Exactly the named five AdaBasic files differ; the other 61,
including every CABOL/Cardalog/Karda/Pascard artifact, are identical. Measure
and matrix UPLC also match byte-for-byte on both sides. Existing backend
functions are unchanged; the two new helpers have callers only in AdaBasic.
This establishes unchanged output for the supplied corpus, not every possible
program in those languages. The general helper defects are F2/F3.

Re-ran the existing guard **comparison**, without compilation or matrix
generation: exit 0, `[]`. Both stored matrices contain 71 cases: 66 measured,
5 excluded, and 8,963 verdict rows. Changed-program row counts are 202, 202,
247, 215 and 102 respectively. The comparator checked coverage and identity
metadata as well as verdict and rejection kind. These stored rows supplement
the fresh probes; they do not excuse F1 or establish helper hygiene.
Also re-ran `guard.py equal` for all five `locked-fc01-*` cases against
`locked-fc01-pascard`: exit 0, zero differing rows for each language. The five
locked fixture matrices remain one, as required by `loop.py:1798`.

Saving attribution, fc06 `htlc_family_claim`:

| CPU component | Baseline | Changed | Saving |
|---|---:|---:|---:|
| Total | 35,823,179 | 27,267,035 | 8,556,144 |
| Builtins | 20,975,079 | 15,250,935 | 5,724,144 |
| CEK steps | 14,848,100 | 12,016,100 | 2,832,000 |
| Exact repeated unConstrData | 221,292 | 122,940 | 98,352 |
| Repeated pair projections | 4,543,065 | 1,703,613 | 2,839,452 |
| Decode + projection repeat metric | 4,764,357 | 1,826,553 | 2,937,804 |

The total split is confirmed. The order's 4,764,357 bound is the baseline
decode/projection repeat metric, not an upper bound on all eliminated work.
The controller defines that metric explicitly in `ctl-verify-keep1/rows.sh:50`.
The separate `repeat_walk_cpu` becomes 489,978 from zero because reuse exposes
the same physical datum list across projections. Including that counter gives
a net repeat reduction of 2,447,826, rather than 2,937,804. It does not alter
the actual total CPU saving.

| Builtin | Calls removed | CPU saved |
|---|---:|---:|
| unConstrData | 16 | 393,408 |
| sndPair | 16 | 2,271,872 |
| tailList | 12 | 979,956 |
| headList | 12 | 997,800 |
| fstPair | 4 | 567,580 |
| equalsInteger | 4 | 209,332 |
| ifThenElse | 4 | 304,196 |
| Total | | 5,724,144 |

The remaining 2,786,340 builtin saving beyond the decode/projection repeat
reduction is exactly twelve fresh-object, equal-value unConstrData calls
(295,056), their twelve tails and twelve heads (1,977,756), and four Maybe
comparisons/branches (513,528). Thus the controller's explanation is confirmed
when "value-equal re-decodes" includes the surrounding extraction/check work,
not only the unConstrData builtin itself. `reuse.py:390` groups decodes by oid,
which excludes those twelve fresh-object decodes from its exact-repeat count.

Fresh runs of the existing tracer reproduce these decoded-value groups:

| Structural hash | Value | Baseline decodes | Changed |
|---|---|---:|---:|
| 48597a357902fa54bbba92fadb76a121 | ScriptContext (oid 0) | 10 | 6 |
| effdeaa6681cab9be49d126c1b20e77e | ScriptInfo | 7 | 3 |
| c82e49060788002a47765b0d6b421d91 | Maybe Datum | 5 | 1 |
| 950e93542534ef110b051d26eb90b02a | Datum | 5 | 1 |
| 8afa47e4b9e87b57309b8d0f56589934 | Other decoded value | 1 | 1 |
| 9efa0e6038af0921d6cfe7eeaf6f84c2 | Other decoded value | 2 | 2 |
| 9549ac564ecf7da7405b795893ec581b | Other decoded value | 2 | 2 |

The ScriptInfo/Maybe/datum occurrences have distinct oids for each extraction.
All seven hashes remain decoded. All nine changed accepting rows retain every
decoded hash, with no new hashes. Their stored attribution/pluc cross-checks
report matching outcomes and zero attribution residuals. Fresh fixed-pluc
controls in this review reproduce accepting CPU/memory values.

The four removed fstPair/equalsInteger/ifThenElse triples are indeed the four
per-field Maybe-wrapper repeats. Their pair hash is
`a5427b69728fae0bbd2938ee673412c0`; five fst projections become one. However,
the four removed comparisons are `== Nothing`, while the remaining one is
`== Just`: this confirms the operational explanation and also establishes F1.
Other builtin counts are unchanged, including chooseData 3, nullList 12,
unBData 5 and unIData 1. Hash coverage alone would not establish preservation
of all tests; the code-path comparison and F1 distinction are necessary.

Reproduction and artifacts:

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/costexp-adabasic-probes"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/probe.py"
python3 -B "$P/artifact_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/trace_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B scripts/cost/guard.py compare \
  "$T/cost-run/baseline/matrix.json" \
  "$T/cost-run/work/adabasic-decode-reuse.b6c20d6d0747.matrix.json" \
  --out "$P/guard-compare.json"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B scripts/cost/guard.py equal \
  "$T/cost-run/work/adabasic-decode-reuse.b6c20d6d0747.matrix.json" \
  --case locked-fc01-cabol --case locked-fc01-pascard --case locked-fc01-adabasic \
  --case locked-fc01-karda --case locked-fc01-cardalog \
  --reference locked-fc01-pascard --json "$P/locked-equal.json"
```

Commands ran from this worktree and exited 0. `probe.py` uses only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, with a
20-second timeout per evaluation. It records artifact SHA256 values, every
rendered argument, raw evaluator output and classifications in `results.json`,
and the expanded table in `results.tsv`. `artifact-audit.json` records byte
comparisons, predicate locations and downstream subtree results.
`trace_audit.py` reads all nine controller attribution/reuse pairs and runs
the supplied tracer with a 60-second timeout on each fc06 side; raw fresh
traces are `fc06-baseline.trace.json` and `fc06-changed.trace.json`.
`trace-audit.json` records the measurement audit. `guard-compare.json` is `[]`;
`locked-equal.json` records zero differences across the five locked fixtures.
The direnv hook attempted cache maintenance outside the writable roots; those
attempts were denied, and the cached environment and all requested tools ran
successfully. No build was invoked.

Limits: no rebuilding, full-suite rerun or final-map rendering was performed,
as instructed. F2/F3 are source-level helper findings; the supplied artifacts
do not exercise the adversarial callback names. Acceptance requires the
specific F1–F3 repairs and focused verification of the revised candidate.

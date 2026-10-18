verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: **muse**, worker of `scripts/cost/loop.py` run 2.
Baseline: `a50423328`; merged review HEAD:
`9d8d913dfae4cd9d612cf8603875b9ad460de2f1`, branch
`family/cost-exp/cardalog-r2-review`. The checkout began clean.

Evidence directory P:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes
```


Experiment: **cardalog-fc05-context-once**, commit `f47f7f0f0`.
No blocking finding remains for this exact diff under ruling 28.

**F1 — Every removed check has an earlier identical/equal-value evaluation.**
Locations: `src/cardalog/fc05_dispatch_family.ml:1120`, `:1211`, `:1220`,
`:1291`; `src/backend/residual_sc_fragment.ml:2509`, `:2826`, `:2942`, `:3156`.

The baseline at `a50423328:src/cardalog/fc05_dispatch_family.ml:1312` already
wraps its context decoder in the checked datum guard. The candidate preserves:

```text
purpose -> Maybe/datum envelope -> ScriptContext/TxInfo decode -> redeemer dispatch -> selected datum fields -> signer -> validity -> paid
```

Cancel ends after signer. The same purpose gate retains Spending tag 1 and
exact two ScriptInfo fields (`src/backend/purpose_gate.ml:48`). The envelope
still checks Just tag 0, Maybe exact1, datum tag 0 and exact declared arity 4,
including positions the selected arm never reads. It now also evaluates the
old per-field **Nothing tag 1** predicate once, immediately after Just, before
every possible old use. This compares the same immutable Maybe tag; it is
not inferred away from Just. It is always false after Just succeeds, so
moving it earlier adds neither a rejection nor a builtin fault, including
when later context validation or dispatch fails. The datum envelope already
decoded those values in the baseline; no new Data decode is hoisted there.

Claim's three datum reads each used one Nothing comparison. Three become
one: net **two equalities and two branches** removed. Signer, validity and
paid each had a standalone context wrapper. Each wrapper retested
ScriptContext tag0/exact3 and TxInfo tag0/exact16: **two equalities, two
nullList and four branches**. The retained outer context decoder runs these
identical tests on equal values before dispatch and all selected-arm uses.

| Claim reduction | equalsInteger | ifThenElse | nullList |
|---|---:|---:|---:|
| Signer wrapper | 2 | 4 | 2 |
| Validity wrapper | 2 | 4 | 2 |
| Paid wrapper | 2 | 4 | 2 |
| Three Nothing tests shared as one | 2 | 2 | 0 |
| **Total** | **8 (23 -> 15)** | **14 (53 -> 39)** | **6 (22 -> 16)** |
| **Cancel total: one signer wrapper** | **2 (10 -> 8)** | **4 (20 -> 16)** | **2 (9 -> 7)** |

Cancel's single Nothing test is moved, not removed. Complete zero-based
predicate index accounting from the accepting traces follows; every listed
predicate has its corresponding `ifThenElse` at **index + 1**. Argument
sizes/structural hashes and the branch keys agree in `check-accounting.json`.

| Predicate | Claim baseline indices | Cancel baseline indices | Changed retained index |
|---|---|---|---|
| Maybe tag == Nothing | 99, 118, 139 | 101 | 27 |
| ScriptContext tag == 0 | 152, 194, 275 | 112 | 47 |
| TxInfo tag == 0 | 163, 205, 286 | 123 | 59 |
| ScriptContext exact3 emptiness | 158, 200, 281 | 118 | 55 |
| TxInfo exact16 emptiness | 183, 224, 305 | 143 | 81 |

The retained initial checks are also visible: purpose eq/null at 7/12,
Just at 25, Maybe exact1 at 31, datum tag at 36, datum exact4 at 43. Dispatch
is still tag eq / exact0 at claim 86/88; cancel tries tag0 at 86 then tag1 at
88 and exact0 at 90. No dispatch equality is among the removals. This accounts
for **every** removed equalsInteger, ifThenElse and nullList call.

**F2 — Nested tests, unused data and rejection kinds are preserved.**
Locations: `src/cardalog/fc05_dispatch_family.ml:1220`, `:1264`, `:1280`,
`:1291`, `:1303`; `src/backend/residual_sc_fragment.ml:969`, `:5737`,
`:5844`, `:7235`, `:7274`, `:7384`.

Claim unwraps only beneficiary, deadline and minimum; cancel unwraps only
custodian. Other arm fields receive no new kind checks. The exact datum
record shape remains checked for both. The same signer, validity and paid
cores retain list membership, selected scalar unwraps, Closure `chooseData`
kind selection, tag<2/closed-tag checks, Closure exact0, interval tag/exact2,
Bound/Finite tags and finite integer unwrap, time comparison, payout fold,
output/address/credential/value operations and nonnegative minimum test.
The same open-bound adjustment and inclusive deadline behavior remain.

The existing outer context decoder already captures raw outputs, validity
and signatories; in-context helpers do not introduce a payload decode for an
unused leg. All five non-Spending purposes stop at the same gate. Unknown,
short, long and non-constructor redeemers retain their original explicit
checks or builtin faults. Exact source branch tags and ascending dispatch
order remain at `src/cardalog/fc05_dispatch_family.ml:1303`. Optional claim
legs remain optional (`:936`, `:952`); field reads stay inside the selected
arm, with signer before validity before payout.

For a completed claim with `m = 1 + validity_leg + payout_leg`, removals are
`3m-1` equalities, `5m-1` branches and `2m` null tests; the shipped m=3 trace
matches the table. Each removed wrapper is dominated by the retained outer
decoder, and each old Nothing use by the new explicit Nothing evaluation.
No explicit baseline test is replaced by a fault, and no additional field
kind predicate is introduced. Both checked and public unchecked behavior
were examined; unchecked is refused with CLOG-E2840 before this code runs.

**F3 — The entire saving is explained by equal-value walks and CEK work.**
Locations: `src/backend/residual_sc_fragment.ml:577`, `:674`, `:704`,
`src/cardalog/fc05_dispatch_family.ml:1211`, `:1230`, `:1265`, `:1280`.

| Removed work | Claim | Cancel |
|---|---:|---:|
| unConstrData / sndPair / fstPair | 18 / 18 / 9 | 6 / 6 / 3 |
| tailList / headList | 75 / 15 | 22 / 5 |
| equalsInteger / nullList / ifThenElse | 8 / 6 / 14 | 2 / 2 / 4 |
| Builtin CPU removed | 13,577,418 | 4,195,229 |
| CEK steps removed / CPU | 468 / 7,488,000 | 140 / 2,240,000 |
| Total CPU removed | **21,065,418** | **6,435,229** |

Claim's three datum reads each remove four constructor decodes and four
sndPair projections (context, ScriptInfo, Maybe, datum), one Maybe fstPair,
three heads and three tails. Each of three context-leg wrappers removes two
decodes/two pair projections, two tag projections, two heads and 19 shape
tails. Validity also removes its field7 traversal; payout removes field2.
Thus tails are `3*3 + 3*(3+16) + 7 + 2 = 75`, heads are `3*3 + 3*2 = 15`.
Cancel removes one datum-access walk plus one signer wrapper: 22 tails and
five heads. Datum-field index tails/heads and scalar unwraps remain.

The eliminated walks re-read equal lists from immutable ctx. Fresh
unConstrData list spines cause identity-based reuse.py to count many of
those old walks as first visits. That explains why the legitimate saving
exceeds the order's decode-repeat bound. All scalar/domain builtin counts
and arguments remain equal; the full builtin CPU totals plus CEK deltas
sum exactly to fixed pluc:

| Context | Baseline CPU / memory | Changed CPU / memory |
|---|---:|---:|
| vault_family_claim | 54,063,123 / 158,838 | 32,997,705 / 107,504 |
| vault_family_cancel | 21,493,536 / 61,303 | 15,058,307 / 45,889 |

Literal FC05 claim and cancel do not change. The supplied -8.56% CardaLog
fee result is the loop's score; this review independently reproduces these
execution units, not a new whole-language fee calculation.

**Probe table**

A = accept; C = reject / explicit check; E = reject / evaluator builtin fault.
**462 pairs, 924 fresh evaluations; zero verdict or rejection-kind
differences, zero tool errors.** Accepted unread malformed data is recorded
as acceptance and preserved.

| Program / accepting seed | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| fc05-cardalog-dispatch / vault_family_claim | 248 | 74 / 76 / 98 | 74 / 76 / 98 | 0 |
| fc05-cardalog-dispatch / vault_family_cancel | 214 | 80 / 59 / 75 | 80 / 59 / 75 | 0 |

| Probe family | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| Original accepting contexts | 2 | 2 / 0 / 0 | 2 / 0 / 0 | 0 |
| Manifest declared rejecting contexts | 6 | 0 / 6 / 0 | 0 / 6 / 0 | 0 |
| All five other purposes | 10 | 0 / 10 / 0 | 0 / 10 / 0 | 0 |
| ScriptContext record | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| TxInfo record | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Other unread TxInfo payloads | 56 | 56 / 0 / 0 | 56 / 0 / 0 | 0 |
| Outputs / address / credential / value | 38 | 17 / 7 / 14 | 17 / 7 / 14 | 0 |
| Validity range, bound, endpoint, closure and unread upper bound | 54 | 40 / 7 / 7 | 40 / 7 / 7 | 0 |
| Signatories | 10 | 2 / 4 / 4 | 2 / 4 / 4 | 0 |
| Redeemer | 6 | 0 / 4 / 2 | 0 / 4 / 2 | 0 |
| ScriptInfo | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Unread spending output reference | 16 | 16 / 0 / 0 | 16 / 0 / 0 | 0 |
| Maybe wrapper | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Datum / every datum field | 24 | 8 / 8 / 8 | 8 / 8 / 8 | 0 |
| Dual-invalid datum / TxInfo | 32 | 0 / 16 / 16 | 0 / 16 / 16 | 0 |
| Dual-invalid datum / ScriptContext | 16 | 0 / 8 / 8 | 0 / 8 / 8 | 0 |
| Dual-invalid Maybe / TxInfo | 40 | 0 / 24 / 16 | 0 / 24 / 16 | 0 |
| All five other purposes plus invalid TxInfo | 10 | 0 / 10 / 0 | 0 / 10 / 0 | 0 |
| Wrong purpose plus invalid TxInfo | 2 | 0 / 2 / 0 | 0 / 2 / 0 | 0 |
| Every short record length | 50 | 0 / 0 / 50 | 0 / 0 / 50 | 0 |
| All four non-constructor kinds: datum / Maybe / redeemer | 24 | 0 / 0 / 24 | 0 / 0 / 24 | 0 |
| Nothing [], Maybe tag 2 and tag 99 | 6 | 0 / 6 / 0 | 0 / 6 / 0 | 0 |
| Unknown redeemer constructor | 2 | 0 / 2 / 0 | 0 / 2 / 0 | 0 |
| Signatory kinds / trailing element / long-list controls | 14 | 2 / 4 / 8 | 2 / 4 / 8 | 0 |
| Closed/open lower bound around deadline | 12 | 11 / 1 / 0 | 11 / 1 / 0 | 0 |

Datum / TxInfo cross product: both accepting arms give the same outcomes
below. `short` removes the last field; `long` adds `I 0`; wrong tags are 99.

| First invalid form / second invalid form | Baseline / changed |
|---|---|
| integer / integer | E / E |
| integer / wrong_tag | E / E |
| integer / short | E / E |
| integer / long | E / E |
| wrong_tag / integer | C / C |
| wrong_tag / wrong_tag | C / C |
| wrong_tag / short | C / C |
| wrong_tag / long | C / C |
| short / integer | E / E |
| short / wrong_tag | E / E |
| short / short | E / E |
| short / long | E / E |
| long / integer | C / C |
| long / wrong_tag | C / C |
| long / short | C / C |
| long / long | C / C |

| Wrong-kind datum field | Claim baseline / changed | Cancel baseline / changed |
|---|---|---|
| 0 beneficiary | E / E | A / A |
| 1 custodian | A / A | E / E |
| 2 deadline | E / E | A / A |
| 3 minimum | E / E | A / A |

The context/datum and Maybe/TxInfo dual probes also match. Full coverage,
including every nested range mutation, purpose and redeemer case, is in
[the complete B table](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes/probe_table_B.md) and
[results with argument hashes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes/probes.json).

**What I checked**

- Reviewed the exact experiment diff against `a50423328`, the merged source,
  the affected source programs, contexts and orders, and the called backend
  constructors. The PasCard dossier informed method only. Read-only static
  subreviews were combined with this review's fresh public compiler/evaluator
  probes. No outside reviewer/provider was substituted.
- Regenerated **every one of the 17 CardaLog manifest programs** with both
  prebuilt compiler directories, using the manifest's public route/profile and
  default O3. Fifteen compile successfully; FC04 port and FC06 port retain
  their declared `CLOG-E2001` compile gaps. Those failures are not runtime
  rejections or evidence of conformance. Every successful baseline output is
  byte-identical to its supplied baseline measure.work artifact. The 15
  successful artifacts also agree between measure.work and matrix.work in
  each of baseline, A and B.
- Compared fresh merged output against baseline and both experiment artifact
  directories. Exactly these four programs differ: FC01 claim, FC01 port and
  FC07 port match **A** byte for byte; FC05 dispatch matches **B** byte for byte.
  The other eleven successful programs, including FC01 refund, literal FC05
  claim/cancel, FC06 dispatch, locked CardaLog and REWARDING, are unchanged.
  The merged source diff contains only the two requested files. `compile.json`
  records exact argv, diagnostics, SHA-256 and saved-artifact equality;
  `inventory.json` independently inventories the saved CardaLog UPLC.
- Probed every accepting seed of all four changed programs. For each seed:
  depth-8 bounded-preorder mutations of every reachable node; all shorter
  ScriptContext/TxInfo/ScriptInfo/datum record lengths; all four non-Constr
  kinds for datum, Maybe and redeemer; wrong tags, short/long field lists;
  Nothing and malformed Just; all five non-Spending purposes; malformed
  signatories, range and nested closure; unread fields; declared negative
  contexts; live deadline/open-bound controls; and dual-invalid cross products.
  Setup, parse and timeout failures are never counted as rejection.
- Fresh paired probe total across A/B: **1,488 pairs / 2,976 fixed-pluc
  evaluations**, zero acceptance flips and zero tool/setup errors. A has 110
  rejection-kind differences; B has none. Raw arguments and both stdout/stderr
  files are retained under `P/raw/`; `probes.json` records hashes and results.
- Replayed B's **462 pairs** through the supplied tracer. After accounting
  separately for the moved Nothing comparison **and its immediate branch**,
  every candidate call is an ordered subsequence of baseline calls matched
  by builtin, argument sizes and structural hashes. Removed calls are confined
  to `unConstrData`, `fstPair`, `sndPair`, `tailList`, `headList`,
  `equalsInteger`, `nullList`, `ifThenElse`. `trace-audit.json` and compressed
  `trace-cache/` retain results. This corroborates, but does not replace, the
  source dominance proof: equal empty-list hashes alone do not identify which
  record's arity was checked. A's observable order failure remains a failure;
  this audit makes no full-path equivalence claim for A.
- Fresh accepting traces for all seven program/seed rows have totals exactly
  equal to fixed pluc, for both baseline and changed UPLC. Their nonstructural
  calls match in order, sizes and hashes. `check-accounting.json` maps each
  removed control predicate to its retained equal-value test and associated
  branch on the accepting path. Full traces, attribution and reuse data are
  `trace.*.json`, `attr.*.json`, `reuse.*.json`, and `traces.json`.
- Both supplied baseline-vs-experiment `guard.py compare` commands exit **0**.
  `guard.py equal` exits **0** for all five locked fixtures on the baseline,
  A and B saved matrices. A **fresh merged-build matrix** evaluates 118 rows
  for each of all five locked fixtures (590 evaluations); all five have
  identical verdict/rejection-kind rows (48 accept / 70 reject each), and
  `guard.py equal` exits **0**. All five fresh locked UPLC hashes also equal
  their saved baseline hashes. These single-mutation matrices do not test the
  dual-invalid cross products that expose A. See `extra-checks.json`,
  `fixture-matrix.json` and `guard-{compare,equal}-*.json`.
- All four changed programs refuse `--unchecked=ledger-context` under both
  compilers with **CLOG-E2840**, before emitting UPLC. Narrowing-profile exits
  are 2; FC05 dispatch exits 1. This is a compile refusal, not a runtime
  rejection. The changed paths are therefore unreachable with that flag.
  Source policy confirmation: `src/cardalog/cardalog_tooling.ml:2183`,
  `src/common/check_policy.ml:244`; public documentation `USAGE.md:124`.

Commands (P is the evidence directory above; T is the takeover directory):

```sh
git diff a50423328 8c8b76104 -- src/cardalog/residual_sc_narrowing.ml
git diff a50423328 f47f7f0f0 -- src/cardalog/fc05_dispatch_family.ml
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/review.py" compile_all
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/review.py" probes
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/review.py" traces
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/trace_audit.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/check_accounting.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/extra_checks.py"
```

Final harness commands exit 0. `probes` reports A's failures in its summary;
its zero process exit is not a semantic pass. `extra-checks.json` records
full guard argv, outputs and exits. `review.py` was adapted from the prior
PasCard review harness for CardaLog and expanded with context/Maybe dual
failures. No expected product behavior or fixture assertion was relaxed.

Only evaluator, invoked by absolute path:
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
Tracer:
`$T/cost-run/baseline-r2-wt/_build/default/src/tools/cost_trace/cost_trace_main.exe`.
All subprocesses have explicit timeouts. `provenance.json` records HEAD,
compiler/evaluator/tracer and supplied matrix hashes. Direnv attempted cache
maintenance outside the allowed roots; those writes were sandbox-denied and
its cached shell successfully ran the commands.

No dune, lake, build, product/source/test edit, commit, push or publication
was performed. Writes are limited to the two requested dossiers and P.
Finite probes do not prove behavior for arbitrary Data; the source/check
accounting establishes the reason for B's accepted deduplication and A's
required revision. This is a verdict on the exact experiments, not whole
compiler qualification.


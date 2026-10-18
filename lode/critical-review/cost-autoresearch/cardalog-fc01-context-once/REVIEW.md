verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: **muse**, worker of `scripts/cost/loop.py` run 2.
Baseline: `a50423328`; merged review HEAD:
`9d8d913dfae4cd9d612cf8603875b9ad460de2f1`, branch
`family/cost-exp/cardalog-r2-review`. The checkout began clean.

Evidence directory P:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes
```


Experiment: **cardalog-fc01-context-once**, commit `8c8b76104`.

**F1 — Blocking: the datum envelope moved ahead of checks that the baseline
runs first.** Location: `src/cardalog/residual_sc_narrowing.ml:1941`.

The actual baseline at
`a50423328:src/cardalog/residual_sc_narrowing.ml:1779` nests the checked datum
inside `with_decoded_context`; current `:1916` preserves that old construction.
The new helper expands at `src/backend/residual_sc_fragment.ml:3159` to the
opposite nesting. The emitted orders are:

```text
baseline: purpose -> ScriptContext/TxInfo tags and shapes -> datum envelope -> fields -> signer -> validity
changed:  purpose -> datum envelope -> ScriptContext/TxInfo tags and shapes -> fields -> signer -> validity
```

FC07 omits validity. The purpose gate at `src/backend/purpose_gate.ml:100`
traverses ScriptContext to ScriptInfo; it does not establish ScriptContext's
own tag/exact-three shape or TxInfo's tag/exact-sixteen shape. A malformed
datum can now stop those baseline checks, and an invalid TxInfo can now cause
a datum decode that the baseline never reached. This violates the actual
baseline order and strict ruling 28. The order template's datum-first wording
is not the order of the supplied A baseline.

Fresh fixed-pluc probes find **110 rejection-kind changes**, 22 for each of
the five accepting program/seed rows. There are **no acceptance flips**.
Examples, FC01 claim / vesting_claim:

| Input | Baseline | Changed | Raw probe id |
|---|---|---|---|
| Datum tag 99; TxInfo `I 0` | evaluator fault: `Type mismatch: unConstrData() failed: empty Data` | explicit error term | `59f284dd34ac503cb84f` |
| Datum missing its last field; TxInfo tag 99 | explicit error term | evaluator fault: `Evaluation error: tailList: empty list` | `066557bb9a71aed808d9` |

The second case is specifically a baseline explicit-check rejection replaced
by a builtin fault through reordering. Context-tag/long-list and Maybe/TxInfo
cross products confirm the same defect, including paths where a baseline
context predicate never runs in the candidate. Raw arguments, hashes and
stderr are in P; all three changed programs reproduce it. The saved loop
matrix passes because its individual mutations never combine these failures.

**Exact revision list:**

1. In `src/cardalog/residual_sc_narrowing.ml:1936`, route **every
   `Some datum_envelope`**, including projected fields, to
   `fragment_baseline ()`. The `None` shared path can remain. This is the
   bounded source-only correction with the existing API.
2. Correct the claim at `src/cardalog/residual_sc_narrowing.ml:1929` that the
   projected-datum shared path preserves read order.
3. Rerun the affected paired probes, locked-fixture equality and cost
   measurements. This safe fallback forfeits the reported FC01/FC07 gains;
   do not retain the old savings claim for that revised implementation.

To retain the gains instead, provide a construction-confined backend helper
that checks the context **before** creating a checked datum handle owned by
that context, then uses the shared legs. Preserve Just, the explicit Nothing
predicate, exact Maybe arity, datum tag and exact datum arity. Preserve the
outer context guard's site/reject as well. The existing
`with_spending_datum_in_context` is not sufficient by itself: it lacks the
explicit Nothing predicate that `with_spending_datum_checked` retains at
`src/backend/residual_sc_fragment.ml:3085`. This alternative needs a fresh
review of its ownership and order; no product fix was made here.

**F2 — Accepting-path check deduplication is fully accounted for; it does not
cure F1.** Locations: `src/cardalog/residual_sc_narrowing.ml:1597`, `:1855`,
`:1947`; `src/backend/residual_sc_fragment.ml:704`, `:1342`, `:2826`.

For each removed standalone context prefix, the two `equalsInteger` calls
checked ScriptContext tag 0 and TxInfo tag 0; two `nullList` calls checked
exact 3 and 16 fields. Each predicate had one branch. The retained shared
decoder tests equal immutable values before the respective signer/validity
use on a datum-valid path. It remains **after** datum validation in the
candidate, which is why this is not equivalence on all paths.

| Changed program / removed prefix | equalsInteger removed | ifThenElse removed | nullList removed |
|---|---:|---:|---:|
| FC01 claim and port: signer | 2 | 4 | 2 |
| FC01 claim and port: validity | 2 | 4 | 2 |
| FC01 each total | **4 (15 -> 11)** | **8 (30 -> 22)** | **4 (12 -> 8)** |
| FC07 port: signer only | **2 (8 -> 6)** | **4 (17 -> 13)** | **2 (8 -> 6)** |

Exact zero-based builtin indices from `trace.PROGRAM.SEED.SIDE.json` follow.
Each listed predicate has its branch at **index + 1**; all sizes/values and
branch keys were verified by `check_accounting.py`.

| Seed / original test | Baseline indices | Retained changed indices |
|---|---|---|
| FC01 claim/port SC tag, TxInfo tag | 88, 130 / 99, 141 | 45 / 57 |
| FC01 claim/port SC exact3, TxInfo exact16 | 94, 136 / 119, 160 | 53 / 79 |
| Gift SC tag, TxInfo tag | 84 / 95 | 44 / 56 |
| Gift SC exact3, TxInfo exact16 | 90 / 115 | 52 / 78 |

No Maybe Just/Nothing, datum tag/arity, membership, closure-kind or range
predicate is removed on accepting paths. The same validity core preserves
`chooseData`, closure exact0/tag checks, lower Bound/Finite checks, open-bound
adjustment and inclusive deadline comparison
(`src/backend/residual_sc_fragment.ml:5737`, `:5844`, `:6158`, `:6219`).
The same signer core and scalar unwraps remain. Datum fields still use
`with_datum_field_in_decoded`; skipped/unread fields receive no new kind test.
Redeemer shape is not newly checked on these programs: their unused integer
redeemer remains unread, including malformed variants.

**F3 — The trace savings come from equal-value context walks, plus CEK work.**
Locations: `src/backend/residual_sc_fragment.ml:577`, `:674`, `:704`;
`src/cardalog/residual_sc_narrowing.ml:1608`, `:1637`, `:1649`.

| Removed work | FC01 claim/port | FC07 port |
|---|---:|---:|
| unConstrData / sndPair / fstPair | 4 / 4 / 4 | 2 / 2 / 2 |
| tailList / headList | 45 / 4 | 19 / 2 |
| equalsInteger / nullList / ifThenElse | 4 / 4 / 8 | 2 / 2 / 4 |
| Builtin CPU removed | 6,356,791 | 2,892,575 |
| CEK steps removed / CPU | 237 / 3,792,000 | 113 / 1,808,000 |
| Total CPU removed | **10,148,791** | **4,700,575** |

Signer removes `3 + 16 = 19` tails; validity removes `3 + 16 + 7 = 26`.
Each removes two heads (TxInfo and the selected field). The shared decoder
already captures raw signatories/range while validating the same field list.
No selected payload unwrap or business comparison disappears. Fresh traces
match fixed pluc exactly:

| Program / contexts | Baseline CPU / memory | Changed CPU / memory |
|---|---:|---:|
| FC01 claim, both accepting seeds | 29,734,652 / 86,000 | 19,585,861 / 60,208 |
| FC01 port, both accepting seeds | 29,734,652 / 86,000 | 19,585,861 / 60,208 |
| FC07 port / gift_locked | 17,692,509 / 51,462 | 12,991,934 / 39,228 |

The larger-than-order savings are explained by equal-value list rewalks:
new unConstrData pairs have fresh list-spine identities, so reuse.py labels
many old walks first visits. That does not bound structural equality reuse.
The walk optimization is legitimate on successful paths, but these measured
gains do not override F1. The supplied -6.83% fee result is the loop's metric,
not a newly measured whole-language fee score or an acceptance criterion here.

**F4 — Scope and frontier.** Locations:
`src/cardalog/residual_sc_narrowing.ml:1938`, `:1953`, `:1965`,
`src/backend/residual_sc_fragment.ml:3911`.

Only FC01 claim/port and FC07 port change in the manifest (byte attribution
below); FC01 refund is unchanged. Bare redeemers, mint/authority wrappers and
zero projected datum fields use the baseline builder. No-datum sharing keeps
the original outer context decoder and purpose. Record-redeemer sharing
removes only a repeated context extraction; the same redeemer constructor
unwrap, field traversal and scalar unwrap remain, with no baseline tag/arity
predicate removed. The changed public route refuses suppressed check classes;
there is no reachable unchecked ledger-context variant to qualify.

**Probe table**

A = accept; C = reject / explicit check; E = reject / evaluator builtin fault.
**1,026 pairs, 2,052 fresh evaluations; 110 kind differences; zero acceptance
flips, zero tool errors.** An A for unread malformed data is preserved
acceptance, not a missed test invented by this review.

| Program / accepting seed | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| fc01-cardalog-claim / vesting_claim | 206 | 67 / 65 / 74 | 67 / 63 / 76 | 22 |
| fc01-cardalog-claim / vesting_at_deadline | 206 | 66 / 66 / 74 | 66 / 64 / 76 | 22 |
| fc01-cardalog-port / vesting_claim | 206 | 67 / 65 / 74 | 67 / 63 / 76 | 22 |
| fc01-cardalog-port / vesting_at_deadline | 206 | 66 / 66 / 74 | 66 / 64 / 76 | 22 |
| fc07-cardalog-port / gift_locked | 202 | 81 / 56 / 65 | 81 / 54 / 67 | 22 |

| Probe family | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| Original accepting contexts | 5 | 5 / 0 / 0 | 5 / 0 / 0 | 0 |
| Manifest declared rejecting contexts | 9 | 0 / 9 / 0 | 0 / 9 / 0 | 0 |
| All five other purposes | 25 | 0 / 25 / 0 | 0 / 25 / 0 | 0 |
| ScriptContext record | 20 | 0 / 10 / 10 | 0 / 10 / 10 | 0 |
| TxInfo record | 20 | 0 / 10 / 10 | 0 / 10 / 10 | 0 |
| Other unread TxInfo payloads | 140 | 140 / 0 / 0 | 140 / 0 / 0 | 0 |
| Outputs / address / credential / value | 10 | 10 / 0 / 0 | 10 / 0 / 0 | 0 |
| Validity range, bound, endpoint, closure and unread upper bound | 135 | 79 / 28 / 28 | 79 / 28 / 28 | 0 |
| Signatories | 25 | 5 / 10 / 10 | 5 / 10 / 10 | 0 |
| Redeemer | 10 | 10 / 0 / 0 | 10 / 0 / 0 | 0 |
| ScriptInfo | 20 | 0 / 10 / 10 | 0 / 10 / 10 | 0 |
| Unread spending output reference | 40 | 40 / 0 / 0 | 40 / 0 / 0 | 0 |
| Maybe wrapper | 20 | 0 / 10 / 10 | 0 / 10 / 10 | 0 |
| Datum / every datum field | 38 | 2 / 17 / 19 | 2 / 17 / 19 | 0 |
| Dual-invalid datum / TxInfo | 80 | 0 / 40 / 40 | 0 / 40 / 40 | 40 |
| Dual-invalid datum / ScriptContext | 40 | 0 / 40 / 0 | 0 / 20 / 20 | 20 |
| Dual-invalid Maybe / TxInfo | 100 | 0 / 50 / 50 | 0 / 60 / 40 | 50 |
| All five other purposes plus invalid TxInfo | 25 | 0 / 25 / 0 | 0 / 25 / 0 | 0 |
| Wrong purpose plus invalid TxInfo | 5 | 0 / 5 / 0 | 0 / 5 / 0 | 0 |
| Every short record length | 114 | 0 / 0 / 114 | 0 / 0 / 114 | 0 |
| All four non-constructor kinds: datum / Maybe / redeemer | 60 | 20 / 0 / 40 | 20 / 0 / 40 | 0 |
| Nothing [], Maybe tag 2 and tag 99 | 15 | 0 / 15 / 0 | 0 / 15 / 0 | 0 |
| Unknown redeemer constructor | 5 | 5 / 0 / 0 | 5 / 0 / 0 | 0 |
| Signatory kinds / trailing element / long-list controls | 35 | 5 / 10 / 20 | 5 / 10 / 20 | 0 |
| Closed/open lower bound around deadline | 30 | 26 / 4 / 0 | 26 / 4 / 0 | 0 |

Datum / TxInfo cross product: all five accepting program/seed rows give the
same outcomes below. `short` removes the last field; `long` adds `I 0`.
Wrong tags are 99, and `integer` is `I 0`.

| First invalid form / second invalid form | Baseline / changed |
|---|---|
| integer / integer | E / E |
| integer / wrong_tag | C / E |
| integer / short | E / E |
| integer / long | C / E |
| wrong_tag / integer | E / C |
| wrong_tag / wrong_tag | C / C |
| wrong_tag / short | E / C |
| wrong_tag / long | C / C |
| short / integer | E / E |
| short / wrong_tag | C / E |
| short / short | E / E |
| short / long | C / E |
| long / integer | E / C |
| long / wrong_tag | C / C |
| long / short | E / C |
| long / long | C / C |

Additional phase-order probes give **4 context/datum** and **10 Maybe/TxInfo**
kind differences per seed, in addition to the **8 datum/TxInfo** differences
above. Their complete rows and every single mutation are in
[the complete A table](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes/probe_table_A.md);
[raw results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-probes/probes.json) retain all input hashes and diagnostics.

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


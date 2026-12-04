verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
author: muse (worker of scripts/cost/loop.py run 2)
experiment: D — cabol-context-once, round 1
comparison: a50423328 -> b3494b466; integrated review HEAD 6efc544cc
review date: 2026-10-18

F1 — Blocking soundness regression: a rebound TxInfo name reuses the entry value.
Locations: `src/cps/transform_v3_helpers.ml:654`, `:669`;
`src/cps/transform_validate.ml:432`; `src/cps/transform.ml:824`, `:2068`.

`preamble_shares_txinfo` proves a matching name, a V3 preamble and absence from
`local_overrides`. It does not prove the current binding still equals the preamble
binding. A legal sequential `MOVE` rebinds that name with `TLet` (the raw-Data/group
MOVE path), without adding a `local_overrides` entry. The later shared read therefore
uses the entry TxInfo's field list instead of decoding the newly assigned value.
The same predicate is also used by the new linkage-record alias path.

The public-source reproducer [rebound-txinfo.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/rebound-txinfo.cabol) contains:

```cobol
           MOVE REDEEMER TO TX-INFO.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
```

Its raw-Data TxInfo and redeemer are legal LINKAGE items; EXPIRY is 3000.
For a valid entry TxInfo with half-open range [1000,2000) and redeemer `I 0`,
baseline rejects with an evaluator fault; D accepts. With a second valid TxInfo in
the redeemer, the bug also removes an explicit rejection or introduces one:

| Entry upper bound | Assigned/redeemer TxInfo | Baseline | Review | Scope of reproduction |
|---:|---|---|---|---|
| 2000 | Integer 0 | reject/evaluator | accept | Checked + unchecked; O0 + O3 |
| 2000 | Valid range [1000,4000) | reject/check | accept | Checked + unchecked; O0 + O3 |
| 4000 | Valid range [1000,2000) | accept | reject/check | Checked + unchecked; O0 + O3 |

These are 12 paired executions with 12 verdict differences, no experiment errors.
Both valid-record cases use tag-0, 16-field TxInfo values. This is not a test-fixture
or evaluator-classification issue. Reusing a different value violates ruling 28
and the experiment's no-dropped-check restriction: in the second row the baseline's
expiry predicate is no longer applied to the value the source assigned.
The malformed case additionally eliminates the baseline unwrap fault.
The loop's fixed corpus has no such rebinding, so its passing guard cannot find it.

Evidence: [rebound-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/rebound-results.json), full per-mode/O-level emitted UPLC and
`rebound-trace.*.json`; [rebound_probe.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/rebound_probe.py) reproduces the result with both
provided compilers and the pinned pluc. The O0 result confirms the error is already
in CPS lowering rather than being introduced only by O3 optimization.

Exact required change list:

1. Make sharing conditional on the *current binding* being the preamble TxInfo
   value. Track rebinding/version identity through statements and control flow, or
   conservatively disable sharing for a program whose TxInfo root can be assigned.
   Merely checking `local_overrides` is insufficient. Preserve legal source MOVE
   behavior; do not reject these programs to qualify the optimization.
2. Apply that sound condition to both `extract_txinfo_field_shared` and
   `linkage_record_fields_term`. On an unproved/rebound root, emit the legacy decode
   at its original read location; do not hoist it across purpose, envelope or branch
   checks. Cover writes through the existing mutation paths, including sequential
   assignments, branch joins, CALL results and loop/paragraph continuations.
3. Require explicit evidence that the decoded-field binder actually exists in this
   caller's scope (see F3). Enable reuse from the CABOL preamble-producing path;
   default to the old decode for generic helper callers. `Any_purpose` and the
   default name `v3txInfo` do not prove that CABOL's preamble ran. Do not work around
   this by refusing Karda's existing public syntax or weakening CPS well-formedness.
4. Retain the three value-level rebinding regressions at checked/unchecked and
   O0/O3, plus the four Karda regressions and native-walker control in F3. Rerun the
   CABOL probes, cross-language scope controls and five locked matrices. Keep the
   immutable-root savings only where equal-value dominance and binding scope hold.

F2 — The measured manifest savings are genuine repeated-decode savings, but do not
establish global soundness.
Locations: `src/cps/transform_v3_helpers.ml:669`, `:717`, `:2974`, `:3005`;
`src/cps/transform_validate.ml:402`, `:432`, `:475`, `:587`, `:730`;
`src/cps/transform.ml:824`, `:6143`.

The unchanged preamble decodes TxInfo before the procedure body, including when
ledger-context checks are off. Within the CABOL front end the R1 guard avoids using
an absent preamble binding; it does not establish that guarantee for Karda's
synthetic context (F3). Non-root and locally overridden names retain the old helper. In the manifest's
immutable-root programs, the removed pairs are dominated by equal-value calls.
All 12 accepting traces retain every other builtin call in the same order with
the same sizes and structural argument hashes; no explicit predicate, branch,
field-list walk, payload unwrap, signer test or validity comparison is removed.
Source review confirms the preamble's existing ordering (context/TxInfo boundary,
then ScriptInfo/purpose/datum binding, then body) is unchanged. C's residual helper
order must not be imposed on this different baseline CPS front end.

For fc03, `unConstrData` and `sndPair` each fall 15 -> 10; every other builtin count
is unchanged. Builtin savings are 5 * (24,588 + 141,992) = 832,900 CPU. Twenty CEK
steps save another 320,000 CPU, exactly the measured 1,152,900 CPU reduction.
No performance hypothesis is inferred from call-site counts alone: every row below
was freshly traced and its total cross-checked exactly against fixed pluc.

| Program / accepting seed | Baseline CPU | Review CPU | Removed unConstrData / sndPair |
|---|---:|---:|---:|
| fc00-cabol-ref / fc00_byte | 19,006,574 | 19,006,574 | 0 / 0 |
| fc01-cabol-ref / vesting_claim | 27,852,158 | 27,390,998 | 2 / 2 |
| fc02-cabol-ref / hello_constr | 23,614,207 | 23,383,627 | 1 / 1 |
| fc03-cabol-ref / cabol_multisig | 67,453,801 | 66,300,901 | 5 / 5 |
| fc04-cabol-ref / mint_cabol_auth | 30,719,858 | 29,980,118 | 3 / 3 |
| fc05-cabol-ref / vesting_claim | 28,633,760 | 28,172,600 | 2 / 2 |
| fc05-cabol-ref / vesting_at_deadline | 28,633,760 | 28,172,600 | 2 / 2 |
| fc06-cabol-ref / htlc_cabol_claim | 25,422,880 | 25,192,300 | 1 / 1 |
| fc06-cabol-ref / htlc_cabol_refund | 29,516,986 | 29,055,826 | 2 / 2 |
| fc07-cabol-ref / gift_locked | 22,919,381 | 22,688,801 | 1 / 1 |
| locked-fc01-cabol / vesting_claim | 49,323,223 | 49,323,223 | 0 / 0 |
| rewarding-cabol / reward_cabol | 17,569,013 | 17,569,013 | 0 / 0 |

All rows have zero CPU/memory attribution residual. Complete memory, steps,
per-builtin totals and dominance checks are in [trace-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/trace-summary.json).
This confirms repeated decodes only for these accepting paths. F1 prevents the same
claim for all CABOL programs. The -0.88% fee total is the supplied loop aggregate;
this review independently measured the accepting runtime rows, not a new fee campaign.

F3 — Blocking scope regression: Karda helper callers do not bind the shared variable.
Locations: `src/cps/transform_v3_helpers.ml:654`, `:669`, `:717`, `:1668`;
`src/karda/value_view.ml:129`, `:1452`, `:1501`, `:1510`, `:1515`, `:1548`.

The fresh public compile covered all 71 manifest entries: 66 emitted programs and
five declared gaps (no verdict invented for a gap). Compared byte-for-byte with
`baseline-r2/measure.work` and both kept experiment artifact sets, within this
manifest C changes only `fc06-cardalog-dispatch`; D changes eight CABOL text artifacts. The review
build matches the kept C artifact for its target and all ten kept D CABOL artifacts.
The three additional review-versus-baseline differences are accepted staging work:
`fc05-cardalog-dispatch`, `fc05-pascard-vault`, `fc06-pascard-port`.
The review checkout differs from staging `744f3654c` only in the five source files
specified by the user. No other manifest effect is attributed to C or D.
Complete per-program SHA256 values and compiler argv are in [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/scope.json).

Seven CABOL programs (fc01 through fc07) have different flat UPLC. Locked CABOL
changes only textual binder names: its flat bytes, CPU, memory and full builtin
sequence are identical. fc00 CABOL and rewarding CABOL remain byte-identical.
Thus eight text artifacts change, seven programs improve, and three have identical
runtime/flat output. [flat-scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/flat-scope.json) records flat hashes. The manifest
does not exercise all consumers of these shared helpers, so it is insufficient to
establish language confinement.

Karda's value-view lowerer calls `value_paid_to_pubkey_lookup`,
`mint_asset_value_lookup`, `count_mint_assets_under_policy_lookup` and
`count_mint_assets_lookup`. They transitively use `extract_txinfo_field_cached`,
whose fallback now invokes `extract_txinfo_field_shared`. Karda creates a synthetic
`Any_purpose` transform context with no declared TxInfo name, and binds `v3txInfo`
itself. It does not run CABOL's `generate_v3_preamble` or bind `v3_txinfo_fields`.
Nevertheless, all three new sharing conditions succeed: not R1, matching default
name, no local override. D emits a free variable and breaks these public routes.

The probes below use the exact source shapes already exercised in
`test/karda/test_value_views.ml:219`, `:249`, `:803`, `:808`.
Each baseline compilation succeeds and its authentic accepting context returns unit.
Every affected review compilation fails at O0 and O3 with exit 1 and:

```text
KARD-E2706 ... error: [BE-CPS-WF] Free variable in CPS (compiler bug): v3_txinfo_fields
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.
```

This is a compiler error, not a rejection verdict. Review emits no UPLC to evaluate
for those cases. The native Karda walker control still compiles and accepts.

| Public Karda probe | Baseline O0 / O3 | Review O0 / O3 |
|---|---|---|
| mint asset quantity | compile 0; accept / accept | compile 1 / 1; no verdict |
| whole mint asset count | compile 0; accept / accept | compile 1 / 1; no verdict |
| mint count under one policy | compile 0; accept / accept | compile 1 / 1; no verdict |
| lovelace paid to fixed pubkey | compile 0; accept / accept | compile 1 / 1; no verdict |
| native outputs count walker control | compile 0; accept / accept | compile 0; accept / accept |

Evidence: [karda-scope-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/karda-scope-results.json), five `scope-*.karda` programs,
successful baseline UPLC and the control's review UPLC under [d-review](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review).
[karda-scope-probe.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/karda-scope-probe.py) records full compiler argv, diagnostics and
accepting evaluator arguments. The exact fix is item 3 in the change list: prove
that a caller supplied a decoded-field binding before sharing it. This is separate
from F1's requirement that the binding still denote the current root value.

F4 — Existing checked/rejection invariants pass on the manifest, including locked CABOL.
Locations: `test/family/locked_fc01/family_vesting_claim.cabol:46`;
`src/cps/transform.ml:6143`; `src/cps/transform_v3_helpers.ml:654`.

Fresh baseline-versus-review matrices have no verdict or rejection-kind differences:
1,304 CABOL rows plus 472 rows for the other four locked fixtures in each mode.
Every manifest-declared accepting and rejecting context keeps its baseline result.
Both `guard.py compare` runs exit 0 with no flips, using strict baseline/review
comparison even when both were compiled unchecked. No checked-versus-unchecked
kind change was silently allowed as a D regression.

The five checked fixtures remain exactly one 118-row matrix (48 accepts, 70
explicit rejections). Both `guard.py equal` runs against PasCard exit 0. Under
`--unchecked=ledger-context`, the existing `equal --profile unchecked` also exits 0
for baseline and review. Raw unchecked cross-language equality is already false
on baseline: the same 24 ledger-data differences are reported and not compared by
that profile. They are unchanged by D and are not represented as new full equality.

Probe tables

A = accept; C = reject/check; E = reject/evaluator fault. In the following tables
baseline and review have identical counts *and identical row-by-row outcomes*.
Every standard matrix includes all declared contexts, six purposes and depth-8
mutations of each accepting context, including tag/arity/kind changes to context,
TxInfo, Maybe/datum, redeemer, signatories and nested validity data. Locked matrices
also contain the named malformed vesting probes.

| Program | Rows per mode | Checked baseline = review A / C / E | Unchecked baseline = review A / C / E | Differences |
|---|---:|---|---|---:|
| fc00-cabol-ref | 95 | 73 / 22 / 0 | 78 / 11 / 6 | 0 |
| fc01-cabol-ref | 106 | 64 / 32 / 10 | 69 / 21 / 16 | 0 |
| fc02-cabol-ref | 106 | 72 / 28 / 6 | 77 / 17 / 12 | 0 |
| fc03-cabol-ref | 117 | 79 / 32 / 6 | 84 / 21 / 12 | 0 |
| fc04-cabol-ref | 140 | 98 / 36 / 6 | 103 / 24 / 13 | 0 |
| fc05-cabol-ref | 202 | 124 / 54 / 24 | 134 / 32 / 36 | 0 |
| fc06-cabol-ref | 223 | 147 / 57 / 19 | 157 / 35 / 31 | 0 |
| fc07-cabol-ref | 102 | 72 / 27 / 3 | 77 / 16 / 9 | 0 |
| locked-fc01-cabol | 118 | 48 / 70 / 0 | 68 / 33 / 17 | 0 |
| rewarding-cabol | 95 | 67 / 22 / 6 | 72 / 11 / 12 | 0 |

Additional probes cover every one of the 12 accepting CABOL seeds, every short
context/TxInfo/ScriptInfo field-list length, all six purpose replacements for each
seed, and Cartesian products of invalid datum/TxInfo and invalid Maybe/TxInfo.
The datum mutations include wrong tag, missing field, extra field and wrong kind;
Maybe variants include Nothing, wrong constructor, short/long and wrong kind.
Minting/rewarding seeds have no spending datum and use their own purpose payloads.

| Program / accepting seed | Pairs per mode | Checked baseline = review A / C / E | Unchecked baseline = review A / C / E | Differences |
|---|---:|---|---|---:|
| fc00-cabol-ref / fc00_byte | 58 | 1 / 57 / 0 | 3 / 16 / 39 | 0 |
| fc01-cabol-ref / vesting_claim | 70 | 1 / 69 / 0 | 5 / 16 / 49 | 0 |
| fc02-cabol-ref / hello_constr | 70 | 1 / 69 / 0 | 5 / 16 / 49 | 0 |
| fc03-cabol-ref / cabol_multisig | 70 | 1 / 69 / 0 | 5 / 16 / 49 | 0 |
| fc04-cabol-ref / mint_cabol_auth | 33 | 2 / 31 / 0 | 2 / 5 / 26 | 0 |
| fc05-cabol-ref / vesting_at_deadline | 70 | 1 / 69 / 0 | 3 / 18 / 49 | 0 |
| fc05-cabol-ref / vesting_claim | 70 | 1 / 69 / 0 | 3 / 18 / 49 | 0 |
| fc06-cabol-ref / htlc_cabol_claim | 70 | 1 / 69 / 0 | 7 / 16 / 47 | 0 |
| fc06-cabol-ref / htlc_cabol_refund | 70 | 1 / 69 / 0 | 5 / 16 / 49 | 0 |
| fc07-cabol-ref / gift_locked | 70 | 1 / 69 / 0 | 5 / 16 / 49 | 0 |
| locked-fc01-cabol / vesting_claim | 70 | 1 / 69 / 0 | 1 / 24 / 45 | 0 |
| rewarding-cabol / reward_cabol | 33 | 2 / 31 / 0 | 2 / 5 / 26 | 0 |

Additional probe family counts (each number is baseline = review):

| Family | Pairs per mode | Checked A / C / E | Unchecked A / C / E |
|---|---:|---|---|
| Original accepting seeds | 12 | 12 / 0 / 0 | 12 / 0 / 0 |
| Every short context/TxInfo/ScriptInfo length | 250 | 0 / 250 / 0 | 0 / 0 / 250 |
| Dual-invalid datum / TxInfo | 148 | 0 / 148 / 0 | 32 / 12 / 104 |
| Dual-invalid Maybe / TxInfo | 200 | 0 / 200 / 0 | 0 / 100 / 100 |
| Purpose replacement | 72 | 2 / 70 / 0 | 2 / 70 / 0 |
| Purpose replacement plus invalid TxInfo | 72 | 0 / 72 / 0 | 0 / 0 / 72 |
| Total | 754 | 14 / 740 / 0 | 46 / 182 / 526 |

Acceptances on malformed unread data retain baseline behavior rather than inventing
new checks. All 1,508 additional pairs agree; zero setup/evaluator-tool errors.

| Locked language | Rows | Checked baseline = review A / C / E | Unchecked baseline = review A / C / E |
|---|---:|---|---|
| locked-fc01-adabasic | 118 | 48 / 70 / 0 | 72 / 32 / 14 |
| locked-fc01-cabol | 118 | 48 / 70 / 0 | 68 / 33 / 17 |
| locked-fc01-cardalog | 118 | 48 / 70 / 0 | 68 / 37 / 13 |
| locked-fc01-karda | 118 | 48 / 70 / 0 | 72 / 34 / 12 |
| locked-fc01-pascard | 118 | 48 / 70 / 0 | 71 / 33 / 14 |

Standard comparisons total 1,776 pairs per mode; the extra probes add 754 per mode.
The 12 F1 source-program pairs are the separate failures. Full arguments and outcomes
are in [extra-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/extra-probes.json) and [rebound-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/rebound-results.json).
The F3 table separately records eight Karda compile regressions and two passing
control pairs; compiler failures are never counted as matching script rejections.

What was checked

- Exact requested diff:
  `git diff a50423328 b3494b466 -- src/cps/transform_v3_helpers.ml src/cps/transform_v3_helpers.mli src/cps/transform_validate.ml src/cps/transform.ml`.
  Read the actual preamble, field caches, first-use linkage cache, MOVE lowering and
  loop `local_overrides` paths. The backend strict helper is outside this D change.
- Fresh public compilation of every non-gap manifest program using the review build;
  byte comparisons with baseline and both kept artifact sets. Fresh baseline and
  review compilation for all unchecked fixtures/CABOL programs and the F1 source.
  [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/scope.json) and [unchecked-compile.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/unchecked-compile.json) record exact argv/hashes.
- Transitive helper callers outside CABOL, with public O0/O3 compiles of four affected
  Karda source shapes and one native-walker control. This found F3 after the limited
  manifest scope check passed; no manifest-only scope claim is used to override it.
- Fresh paired fixed-pluc execution of checked and unchecked matrices, custom
  accepting-seed/dual-invalid probes, and O0/O3 source-rebinding regressions.
  [matrix-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/matrix-summary.json) and [unchecked-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/unchecked-summary.json) preserve
  counts; full matrix JSON preserves every context digest, verdict and rejection kind.
- Independent accepting-trace attribution, identical-argument ordered-subsequence
  comparison and earlier equal-value decode checks. This supports F2 but does not
  override F1. `trace.*.json`, `attr.*.json` preserve full evidence.
- Actual strict `guard.py compare` and checked/profile-unchecked fixture equality
  commands, outputs and exit codes are in [guard-commands.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/guard-commands.json).

Reproduction (set `P` to the absolute probe root [costexp-r2-fc06-cabol-probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes)):

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" scope
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" matrices
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" extras
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" traces
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/rebound_probe.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/karda-scope-probe.py"
```

All scripts exit 0 because they preserve observed results, including the F1
differences and F3 compiler errors; that is not a passing compiler verdict. No pluc run returned an
experiment error. Only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` was used for verdicts and cost cross-checks.
The baseline tracer was the user-specified executable; subprocesses are bounded.
Direnv cache-maintenance writes outside permitted roots were sandbox-denied; its
cached shell ran successfully. No build, source edit, commit, push or publication
was performed. Only requested dossiers and permitted probe files were written.

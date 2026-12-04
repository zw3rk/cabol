verdict: REVISE
# Remaining validity-closure decoders

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff c57493fb8..6245db832614fe0d54373bc59bab06ef8b271d54` on `family/closure-rest`: `309f606a7`, `07f639811`, `cdc4e390b`, and `6245db832`. Read the work order, the author's final report, the supplied evidence, ruling 16, the relevant register entries, and the decoder/caller code. The changed decoders implement the full Bool shape correctly. Revision is required because the CardaLog exclusion does not satisfy ruling 16, and the changed closure-kind checks have a measured cheaper equivalent.

No Dune, Lake, compiler build, commit, or source/test edit was performed. Writes were confined to this dossier and the designated probe directory. `git diff --check c57493fb8..HEAD` passed.

Paths used below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-closure-rest
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
A=$S/grok/closure-rest
P=$S/codex/eq/closure-rest-probes
BASE=$S/bin-merged
NEW=$R/_build/install/default/bin
FIXED=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Every evaluator result below used **FIXED**, `pluc version 0.2.0`, SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`. Python checks pass its absolute path explicitly to `evaluate_arg`, `script_sizes`, or `guard.py --pluc`. The existing OUnit executables call `pluc` by name; their subprocess environment explicitly puts FIXED's directory first on PATH.

Freshness: all ten compiler hashes (five BASE, five NEW) match the author's respective guard matrices. All fourteen freshly compiled probe artifacts match the author's respective UPLC hashes. Thus the supplied compilers are not stale relative to that evidence. This is not an independent source-to-binary rebuild. Hashes and comparisons are in `$P/freshness.json`.

## Decoders

| Changed site | Review |
|---|---|
| `src/adabasic/basic_validity_end_residual.ml:validity_end_leg` | `chooseData` proves constructor kind before the single `unConstrData`; `sndPair`/`nullList` require zero fields; `fstPair` feeds equality with 1, then equality with 0. Every malformed closure branch is `Builder.error sp reject`. Closed keeps `t`; open subtracts 1. |
| `src/karda/value_view.ml:validity_endpoint` | `require_kind KConstr`, one unwrap, zero fields, then exact 1/0 dispatch. Malformed branches are `TError malformed_msg`. The finite lower branch adds 1 when open; the finite upper branch subtracts 1. Infinite-arm behavior is unchanged and does not read the closure. |
| `src/cps/transform_v3_helpers.ml:bound_closure_bool` / `bound_effective_endpoint` | Constructor-kind guard, one unwrap whose pair supplies tag and fields, `nullList`, exact 1/0 dispatch, and `TError reject` otherwise. `TX-VALID-FROM` passes `dir:1`; `TX-VALID-TO` passes `dir:(-1)`. The Bool is used for branching, never as an integer operand. |
| `src/cps/transform_validate.ml:bound_effective_endpoint`, `None` | Delegates to that same strict closure helper. AFTER uses the lower endpoint and `deadline < effective_start`; BEFORE uses the upper endpoint and `effective_end < deadline`. The inclusive fences and `VALIDITY-RANGE END IS AFTER` also use this helper. |
| Same helper, `Some tag_var` | Sound at both production call sites: AFTER and AT OR AFTER supply only `boundary_interval_vars.iv_clos_tag`, under `range_boundary ctx`. `txinfo_typed_children` identifies the non-FILLER field at position 7 with non-dynamic `POSIX-TIME-RANGE`. `with_txinfo_typed` in `transform.ml` wraps the procedure. Its `check_declared` calls `expect_interval_lower`, which proves constructor kind, tag exactly 0 or 1, and zero fields before allowing the body to run. Thus `tag = 0` means shift and its false branch can only mean closed. BEFORE has no pre-proved upper tag: this boundary checks the lower bound only. |

Each changed local closure decode unwraps once and reuses the pair. The pre-proved VALIDATE arm does not decode the closure again. Existing TX lookup navigation can revisit a lower bound already checked by a declared range boundary; that behavior predates this diff, and this review does not claim universal cross-statement decode sharing.

**Cheapest-form check:** the added kind discriminator computes an integer kind code and compares it with zero. A Bool-producing `chooseData` can feed the same branch directly. This form already exists in AdaBasic's `basic_ctx_decode.when_data_kind`. `$P/kind_cost_probe.py` changes only that discriminator in freshly emitted UPLC, then measures both artifacts with FIXED. All 98 outcomes (14 per program) agree, including open/closed, bad tags, fields, and all four non-constructor Data kinds. On every closed/open accepting row the variant saves **164,333 CPU units and 701 memory units**. Flat size falls by 12 bytes for Karda and CABOL lookups, and 13 bytes for AdaBasic and CABOL VALIDATE. For example:

| Program, closed accepting row | Current CPU / memory | Bool-kind variant CPU / memory | Evaluator |
|---|---:|---:|---|
| AdaBasic upper | 31,726,483 / 118,877 | 31,562,150 / 118,176 | FIXED |
| Karda lower | 10,977,322 / 41,396 | 10,812,989 / 40,695 | FIXED |
| CABOL AFTER | 29,260,601 / 112,481 | 29,096,268 / 111,780 | FIXED |

These are on-chain execution units, not compiler latency. The variant is a reviewer cost experiment, not production-compiler qualification or a claim of global optimality. Evidence: `$P/kind-cost.json`, `$P/kind-cost.log`. The current form is demonstrably not the cheapest of these two equivalent local forms.

## Coverage

Searched CPS, the five frontends, backend, and the named source libraries for closure fields/tags, bound indices, endpoint helpers, and constructor navigation; followed the relevant callers. Search inventory: `$P/closure-sites.txt`.

| Language / shared seam | Sites and disposition |
|---|---|
| AdaBasic | Changed enrolled upper `basic_validity_end_residual.validity_end_leg`. General context lower/upper `basic_ctx_decode.with_bound_parts` already kind-checks and requires zero fields; its finite endpoint callers admit only 1/0, otherwise error. Enrolled/family/record/narrowing lower routes use the strict shared backend walks. |
| Karda | Changed `value_view.validity_endpoint`. `locked_emit.validity_endpoint` / `with_closure` already prove full Bool shape with explicit errors. Other surface, family, narrowing, and script-argument lower routes reach the shared walks. `lib/PlutusV3.karda` declares validity views; it contains no separate closure decoder. |
| PasCard | `ep_decode.with_closure`, `validity_upper.decode_upper_value`, and `output_datum.closure_join` are already strict for the accepted CBOR context domain. They prove constructor kind and zero fields; the first two use the previously accepted unsigned-tag `< 2` check, and the third uses exact 1/0 equalities. Shared lower routes are covered by the backend walks. The nonnegative CBOR-tag premise from the earlier review was not reopened. |
| CABOL | Changed TX endpoint helpers and self-decoded VALIDATE arms. `transform_v3_helpers.expect_interval_lower` already proves exact 1/0 and zero fields at the declared boundary; the two pre-proved VALIDATE call sites reuse it soundly. |
| Shared backend | `residual_sc_fragment.validity_starts_core` and `residual_sc_pred.validity_lower_core` already guard kind, unwrap once, require zero fields, and admit only the accepted unsigned Bool tags before effective-lower arithmetic. Their callers cover the older frontend lower routes. |
| CardaLog | `lib/cardano_plutus_v3.clog:lower_endpoint` / `upper_endpoint`, called by `tx_validity_start` / `tx_validity_end`, are **not rightly excluded**. Positive ordinary calls reject malformed closures because `locked_lower.branch_zero_ctor` returns false and the entry eventually errors. A false goal is not a fatal malformed-closure check. Alternative entry clauses can accept; negation/fold lowering has another path and can fault on non-constructor closures. |
| Excluded non-decoders | `basic_pure_cps.ml` compares already decoded values/pairs. `kernel/script_context.ml` exposes `closure_idx` as layout metadata. Generic user Data destructuring is not itself a shipped validity endpoint reader. |

**CardaLog judgement: finding 1.** The following complete public program compiles via `$NEW/cardalog compile FILE -o OUT`:

```prolog
:- module(fallback_closure, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(raw_endpoint/2).
:- argument(raw_endpoint/2, 1, validity_range, in).
:- argument(raw_endpoint/2, 2, integer, out).
:- determinism(raw_endpoint/2, semidet).
raw_endpoint(interval(bound(finite(B), _), _), B).
go(script_context(Tx, _, spending_script(_, _))) :-
    tx_validity_start(Tx, 1000).
go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_range(Tx, Range), raw_endpoint(Range, 1000).
```

At finite lower 1000, the first clause reads the bound through the library. On malformed closure it merely fails; the second clause reads the raw finite value and accepts. FIXED returns unit for **tag 3, tag 127, `Constr 0 [I 5]`, and integer closure**. It also accepts fielded tag 1, map, list, and bytes closures. The mirrored upper program has the same malformed acceptance. Both BASE and NEW behave this way, so this is an unresolved coverage gap, not a loosening introduced by these four commits.

Independent positive-only lower and upper programs reject all four requested malformed shapes by check with FIXED. Independent `not(tx_validity_start(Tx, 1000))` and mirrored `tx_validity_end` programs instead accept tags 3/127 and fielded tag 0; their integer-closure result is reject/evaluator under FIXED. `locked_fold.lower_negation` counts solutions through `fold_imported` / `fold_clauses` / `lower_pattern`, not `branch_zero_ctor`. The exclusion therefore fails in both the ordinary disjunction case and the fold/negation case.

Sources, full arguments, compiler statuses, and FIXED outcomes: `$P/new/cardalog-{lower,upper}-{positive,negated,fallback}.clog`, `$P/additional-values.json`, and `$P/extra-values.json`. The final fallback sources/results are the ones generated by `review_extra.py`; the first attempted fallback syntax was refused and is not evidence of runtime correctness. Ordinary non-matches and non-finite bounds may retain CardaLog's semidet law. Malformed closure decoding must reach the explicit error term when that endpoint reader runs.

## Values

Ran the author's actual seven source programs with both compiler sets:

```sh
PYTHONDONTWRITEBYTECODE=1 PROBE_BIN="$NEW" PROBE_OUT="$P/new" python3 "$A/probe.py"   # exit 0
PYTHONDONTWRITEBYTECODE=1 PROBE_BIN="$BASE" PROBE_OUT="$P/base" python3 "$A/probe.py" # exit 1: 50 expected-new-law mismatches
PYTHONDONTWRITEBYTECODE=1 python3 "$P/review_probes.py" # exit 0
PYTHONDONTWRITEBYTECODE=1 python3 "$P/review_extra.py"  # exit 0
```

The author probe script passes FIXED explicitly to `evaluate_arg`; that classifier requires unit for acceptance and distinguishes the error term from evaluator faults. Each program has 11 rows: two accepting endpoint examples, one ordinary rejecting endpoint example, seven malformed shapes, and a fielded-open constructor at the open-accepting instant.

| Program | NEW accept rows | NEW malformed rows | BASE disagreements with NEW law | Evaluator |
|---|---|---|---:|---|
| AdaBasic upper lane | closed 4999; open 5000 | all eight reject/check | 3 accept; 1 evaluator fault | FIXED |
| Karda lower view | closed 1000; open 999 | all eight reject/check | 7 accept; 1 evaluator fault | FIXED |
| Karda upper view | closed 4999; open 5000 | all eight reject/check | 7 accept; 1 evaluator fault | FIXED |
| CABOL TX-VALID-FROM | closed 1000; open 999 | all eight reject/check | 6 accept; 1 evaluator fault | FIXED |
| CABOL TX-VALID-TO | closed 2000; open 2001 | all eight reject/check | 6 accept; 1 evaluator fault | FIXED |
| CABOL AFTER | closed 1000 / deadline 999; open 999 / deadline 999 | all eight reject/check | 7 accept; 1 evaluator fault | FIXED |
| CABOL BEFORE | closed 2000 / deadline 2001; open 2001 / deadline 2001 | all eight reject/check | 7 accept; 1 evaluator fault | FIXED |

NEW: 77 rows, zero mismatches. BASE: 43 malformed accepts and seven integer-closure evaluator faults; well-formed endpoint behavior agrees. Full results: `$P/{new,base}/probes.{json,txt}`. Fresh UPLC SHA-256 values match the author's table, including AdaBasic `be7f05b0…`, Karda lower `8ea88606…`, and CABOL BEFORE `f2654bb1…`.

Also independently checked map, list, and bytes closures at each changed decoder's accepting instant: all 21 reject/check with FIXED. A declared `POSIX-TIME-RANGE` CABOL AFTER program, derived from the actual locked fixture with the strict AFTER comparison, exercises the pre-proved arm: closed 1000 and open 999 with deadline 999 accept; closed 999 rejects; tags 3/127, fields on either Bool tag, and all four wrong Data kinds reject/check. These eleven rows agree on BASE and NEW under FIXED. Evidence: `$P/extra-values.json`.

## Never-looser

`$P/review_guards.py` ran the following using the real installed compilers, with FIXED explicitly selected. Exact argument arrays, statuses, and working directories are saved in `$P/commands.json`.

- `guard.py compare "$A/guard-base/matrix.json" "$A/guard-new/matrix.json" --out "$P/author-guard-flips.json"`: exit 1 for the expected 12 flips; its JSON is exactly equal to `$A/guard-flips.json`. The supplied matrices contain 71 cases, 66 measured and five declared exclusions, and 8,963 evaluated rows per side. All flips are CABOL at `root.0.7.0.1`: eight accept → reject/check (`extra_field`, `wrong_tag`) and four reject/evaluator → reject/check (`wrong_kind`), across fc01, fc05's two accepting contexts, and fc06 refund. No looser flip or off-closure flip.
- Fresh `guard.py matrix --pluc "$FIXED" --bindir "$BASE|$NEW" ... --case fc01-cabol-ref`, then compare: both matrix commands exit 0; compare exits 1 with exactly the same three fc01 closure flips. BASE has 66 accepts / 40 rejects; NEW has 64 / 42, over 106 rows. `$P/fc01-{base,new}.json`, `$P/fc01-flips.json`.
- Fresh matrix for all five `locked-fc01-*` cases, then `equal --reference locked-fc01-pascard`: both exit 0. Every language has 118 rows, 48 accepts / 70 rejects, zero differences. FIXED. `$P/fixture.json`, `$P/fixture-equal.log`.
- Fresh matrix for all five `rewarding-*` cases, then `expect`: both exit 0; all declared accepts and rejects hold. FIXED. `$P/rewarding.json`, `$P/rewarding-expect.log`.

These direct Python invocations reproduce the two Make checks without their temporary-directory recipe and without building. `$P/review-guards.log` retains the results. The author's sweep evidence has 775 HOLD, zero IMPROVE, zero REGRESS; it was inspected, not rerun. It does not cover the CardaLog counterexamples above.

## Tests

`6245db832` adds authentic value checks: AdaBasic uses `Canonical.compile_source`, Karda uses `Surface.compile_auto`, and CABOL parses source, runs `Transform.transform_program`, then the production `Compile.compile_from_cps` seam. They evaluate the resulting UPLC with `Pluc_process.run_contained`, require unit on successful execution, and require a nonzero exit plus `Encountered error term` for strict rejection. They do not accept an evaluator fault as a passing rejection. The Unix dependencies are appropriate.

The new kind-tested constructor values use only tags **0, 1, 3, 127**. No tag 2 or 7–126 occurs in the additions. The external probe script's tags 2 and 7 are separate FIXED-only evidence, not committed regression-test inputs.

Using the existing test executables, with FIXED selected on PATH, cwd/TMPDIR in `$P`, and `-runner sequential -only-test <full-name>`:

| Executable / added case | Result | Evaluator |
|---|---|---|
| `test_ta_validity_end.exe`, `ta_validity_end:24:strict closure bool` | exit 0; one ran, 24 skipped | FIXED |
| `test_karda_validity_upper.exe`, case 19 `strict closure bool` | exit 0; one ran, 19 skipped | FIXED |
| `test_backend.exe`, case 63 `strict closure bool: TX-VALID-FROM/TO` | exit 0; one ran, 70 skipped | FIXED |
| `test_backend.exe`, case 64 `strict closure bool: VALIDATE TIME-RANGE` | exit 0; one ran, 70 skipped | FIXED |

The BASE public-compiler reruns establish discrimination for every added case group: e.g. AdaBasic accepts fielded open at 5000, Karda accepts tag 3 at an otherwise accepting endpoint, and both CABOL groups accept tag 3/127. Integer closures fault on BASE. Those outcomes violate the actual new assertions. New tests were not relinked against BASE, per the no-build rule.

The author suite log records the complete relevant executables passing (25 AdaBasic, 20 Karda, 71 backend). Its larger suite run exits 1 with 33 signatures: 13 from its base-failure record and the 20 installed-api diagnostic failures discussed below. This review does not label the full suite green. No size, cost, or hash pin changed in this diff; no assertion or cap was loosened. Existing backend caps remain unchanged and the author's complete backend executable passed.

## Installed-api

The 20 signatures (`2`–`7`, `10`, `11`, `22`–`33`) all select negative module-import checks in the unchanged `test/adabasic/test_adabasic_installed_api.ml`. They compile tiny OCaml clients against the installed facade, require compilation failure, then search for exact plain-text `Error: Unbound module ...` or `Error: Internal path ... is dangling.` diagnostics. The author's suite log shows the intended compiler rejection with ANSI color sequences interrupting those substrings.

These tests do not execute validity closure decoding. Their module inventory, public AdaBasic interfaces, private-module declarations, expected strings, and installed-api test stanza are unchanged by the reviewed diff. The only added interface declaration is in CABOL CPS; the AdaBasic closure change is private implementation code. The reported failures therefore concern diagnostic matching, not this diff's validity semantics or a moved pin.

Evidence qualification: `$A/installed-api-one.log` proves case 33 passes with `OCAML_COLOR=never` (one run, 33 skips). `$A/installed-api-nocolor.log` is a refused Dune test selector, not evidence that all 20 passed. I confirm the static independence and visible color cause, not a separately rerun all-20 no-color result. No installed-package client build was performed by this reviewer.

## Register text

Read every sentence in `$A/register-proposal.md` against the source and current register ends. ABA-43, KRD-38, and CBL-50 are the next numbers after ABA-42, KRD-37, and CBL-49. The described finite decoder scope, exact Bool shape, error messages, endpoint shifts, Karda infinite-arm exclusion, and CABOL pre-proved lower-tag reuse are true for HEAD. The proposal does not claim that CardaLog is complete.

All worked rows were rerun through the named public source programs with FIXED: AdaBasic closed/open upper and closed-past; both Karda directions; CABOL TX-VALID-FROM, BEFORE, TX-VALID-TO, AFTER; and every listed malformed closure at the documented instant. Accepting rows and ordinary/shape rejection rows agree with the text. The fixed-evaluator selection and `probes/probes.txt` provenance are accurate. No register edit is needed for the three existing amendments; the completed CardaLog fix will need its own truthful amendment. Registers were not applied.

## Findings and exact change list

1. **P1 — CardaLog malformed-closure failures are recoverable, and the fold path can fault.** Ruling 16 remains incomplete. Make the owned library validity readers' malformed closure check fatal: constructor kind before unwrap, tag exactly 0 or 1, zero fields, explicit script error otherwise. Cover both ordinary clause lowering and fold/count/negation lowering; do not globally turn unrelated semidet pattern misses into errors. Keep ordinary valid non-matches, infinite-bound behavior, and lower `t + 1` / upper `t - 1` laws. Add value regressions through the real public compiler for both directions: positive-only calls, a failed endpoint call followed by an accepting alternative clause, and a negated endpoint call. Tags 3/127, fielded 0/1, and integer closures must reject/check in those exercised decoder paths, never accept or fault. The supplied positive, fallback, and negation probes provide the reproducer. Update the site list and add an accurate CardaLog register amendment; rerun the affected guard/fixture checks with FIXED.
2. **P2 — The changed closure-kind discriminator is not the cheapest checked local form.** For the three changed decoder implementations, use Bool-producing `chooseData` directly as the kind condition, preserving their existing explicit rejection term. Reuse the existing AdaBasic form or an appropriately scoped helper; avoid unrelated decoder changes. Preserve one unwrap, the zero-field test, exact 1/0 admission, endpoint arithmetic, and CABOL's sound pre-proved arm. Run the source compiler probes and affected tests after that source change, and measure real emitted execution units/sizes with FIXED. The reviewer UPLC experiment predicts 164,333 CPU / 701 memory saved per accepting closure read; do not treat its edited artifacts as final product evidence. Re-pin only an actually affected pin to its measured value if necessary.

The three amended language semantics are correct at HEAD. The verdict concerns the requested complete coverage and cheapest-form requirements, not a claim that these changes loosen existing acceptance.

## What I did not check

- No source-to-binary rebuild, Dune suite, Lake/Lean proof, or release qualification.
- No fresh all-case guard campaign: recomputed the supplied full comparison and reran fc01, all five locked fixtures, and all five rewarding cases.
- No full route sweep rerun, all-20 installed-api no-color run, or BASE relink of the new OUnit tests.
- No exhaustive proof over arbitrary programs, all optimization levels, or non-CBOR constructor domains. Existing per-language laws outside the requested closure read were not expanded.
- No proof of absolute minimal cost; the cost finding is a measured equivalent local improvement with all probed outcomes preserved, awaiting qualification through source compilers.

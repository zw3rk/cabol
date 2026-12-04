verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Independent round 1 of **adabasic-checked-core-context-once**. Author: **muse**, worker of `scripts/cost/loop.py`. Reviewed `git diff 587fdcaeb bd2a4d958`, its order `adabasic-checked-core-context-once.5f18850a.order.md`, the supplied experiment artifacts, and the installed H/I/J merged build. No blocking findings remain in the requested scope.

Probe root `P` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r3-probes`; this experiment's runnable probes and full arguments/results are under `P/I/`.

**F1 — FC02 removes only dominated duplicate context tests.** At `src/adabasic/basic_core_residual.ml:408`, sharing is restricted to a Spending body with the existing signer-bound prefix and only Signer/Redeemer_message legs. At :432 the first context decoder still precedes the complete signatory validation/counting walk (:447); each REQUIRE then runs in its original source order (:440). The retained decode establishes ScriptContext tag 0, exact three fields, TxInfo tag 0 and exact sixteen fields on the same immutable `ctx` and its field-0 TxInfo. These are the predicates previously repeated by the later standalone signer wrapper. Every removed terminal-list test is on the equal suffix obtained after exactly the same number of tails. The first retained evaluation dominates every removed evaluation on every path that reached it, satisfying strict ruling 28.

The baseline-to-I accepting trace inventory is:

| Program / seed | Full checked context wrappers | equalsInteger | nullList | ifThenElse | Removed tests accounted for |
|---|---:|---:|---:|---:|---|
| fc02-adabasic-port / hello_ok | 2 → 1 | 5 → 3 | 11 → 9 | 21 → 17 | ScriptContext tag and exact-3; TxInfo tag and exact-16; four associated branches |
| fc03-adabasic-port / multisig_two | 1 → 1 | 4 → 4 | 9 → 9 | 21 → 21 | None |

For FC02 an early failure in the retained decode, signer validation/count, or message check never reached the second wrapper in the baseline, and acquires no replacement test. Non-Spending purposes still reject at the unchanged purpose gate before either decoder/body. The new message leg at `src/backend/residual_sc_fragment.ml:2245` retains `unBData` then exact `equalsByteString` at the same REQUIRE position; it merely consumes the previously captured raw redeemer. The signer leg at `basic_core_residual.ml:378` retains the original `signer_present_core` (`residual_sc_fragment.ml:969`), including its null/membership tests. The authorized signer bound retains the same `bounded_authorized_signer_count_at_least_core` (:4788), including the full live-signer validation, authorized-axis membership/count and threshold-0 comparison. Its live-signer byte self-equality is not dropped as redundant. `Enrolled_sc_fragment` passes the same unbounded walk on both paths; the apparent MAX-8 diagnostic does not introduce a maximum.

FC02 has no declared CONTEXT and did not validate a spending datum, Maybe wrapper or spent reference on this route at baseline (`basic_core_residual.ml:79`); I adds none. The malformed unused datum/Maybe/reference probes remain accepted. It also keeps all baseline checks of the unused structural parts of ScriptContext/TxInfo; raw captures of outputs/validity introduce no kind checks. Wrong kinds in all fifteen unused TxInfo payload fields remain accepted where baseline accepted them, while the signatories kind still faults at the original operation.

**F2 — FC03 fuses only a repeated walk, preserving check and fault order.** `src/adabasic/basic_core_residual.ml:610` replaces `exact_list` followed by `list_field` with `checked_field`. Its generated code still runs all expected tails, then the same terminal null test and branch (:629), then the field head (:624). The head uses the saved list suffix at the same field index. Thus no head or unListData crosses the arity test. Calls at :673 and :698 retain ScriptContext tag/exact-3 and TxInfo tag/exact-16, the same rejection messages and the same `unListData` position. Only the eight tails of the second TxInfo walk to field 8 disappear. This route already decoded its context once; it does not gain a shared decoder or a signer-validation prewalk.

The unchanged FC03 purpose/spent-reference prefix (`basic_core_residual.ml:746`, `src/adabasic/basic_spent_ref.ml:55`) still checks the reference constructor kind/tag/exact-2 and both scalar kinds, including data that the Boolean expression does not read. The Maybe/datum payload is not validated by either version. The source Boolean expression and short-circuit membership walkers are unchanged. An `AB` signer prefix followed by an integer signer still accepts on both versions: I does not add an eager scan of otherwise unread signer elements. All five redeemer shapes also remain accepted here because FC03 does not read the redeemer.

**F3 — Order, isolation, source maps and the merged FC02 pass.** Locations: `src/adabasic/basic_core_residual.ml:432`, `:447`, `:746`; `src/backend/residual_sc_fragment.ml:7790`. Both programs retain their own baseline order, rather than imposing one order on the language:

| Path | Baseline | I and merged |
|---|---|---|
| FC02 Spending | purpose; checked context; entire signer-bound validation/count/threshold; message; repeated checked context; signer membership | purpose; checked context; same entire signer-bound validation/count/threshold; same message; same signer membership |
| FC03 Spending | purpose; spent-reference guard; checked context; signer-list decode; Boolean membership/short circuit | same checks, decodes and Boolean order; saved suffix replaces the second field walk |
| Either program, other five purposes | purpose rejection | identical purpose rejection |

No datum unwrap is moved because neither affected route unwraps one. The 60 dual-invalid datum/Maybe × TxInfo rows per seed, plus malformed TxInfo/signers on existing rejecting seeds, confirm the order distinctions at the explicit-check/builtin-fault boundary. No verdict or rejection-kind changes occur. `--unchecked=ledger-context` is unreachable for both routes: both baseline and merged installed compilers exit 1 with `[ABAS-LOWER] [ABAS-CHECK-ROUTE] route core refuses unchecked check classes: ledger-context (command line)`. No evaluator equivalence is claimed for a refused compilation.

Fresh source-map compilations reproduce the saved baseline and I UPLC byte-for-byte. The merged fc02 and fc03 outputs are also byte-identical to I's supplied artifacts. Thus the I-only source maps apply to the exact reviewed I UPLC, and the overlapping combined FC02 is fully covered. I selects the in-context signer-count path at :447; J edits the standalone helper that I no longer invokes for FC02. There is no additive J change to this merged program. H touches neither program.

No baseline mapped source position loses all map entries. FC02 map names are 53 → 55, all unique; mapped segments are 533 → 435. Its changed source positions are line 3, column 2: 363 → 399; line 5, column 2: 20 → 1; line 6, column 2: 148 → 33. FC03 map names remain 56, all unique; mapped segments are 627 → 611, with line 7, column 2: 422 → 406. These are decoded source-map coordinates. Each new decoder site has its own `shared-context-decoder` name; REQUIRE sites retain distinct statement IDs, and generated roles remain distinct. Public source-map compilation succeeds through the fragment metadata/name-collision validation. Evidence: `P/I/maps/*.json` and the emitted `P/I/checked/{baseline,merged}/*.uplc.map`.

**F4 — Scope and measured saving agree with the implementation.** Locations: `src/adabasic/basic_core_residual.ml:432`, `:610`; `src/backend/residual_sc_fragment.ml:2245`. Comparing all 66 supplied I artifacts against baseline changes exactly `fc02-adabasic-port` and `fc03-adabasic-port`. The fresh merged manifest compilation emits all 66 concrete cases, with five unchanged declared gaps; its seven changes are precisely the H/I/J union. All 64 other I artifacts, including FC01/FC05/FC06/FC07 and all five locked fixtures, are baseline-identical. The five locked matrices each have 118 rows (48 accept, 70 reject/check), equal across languages and equal to baseline; 590 paired rows have no difference. Evidence: `P/per-experiment-scope.json`, `P/scope.json`, `P/locked-matrices.json`, `P/locked-summary.json`. The only I source changes are the AdaBasic residual and the new backend message-in-context function/declaration; no corpus, harness or fixture changes.

Fresh baseline-tracer calls reproduce the pinned-pluc CPU/memory totals with zero accounting residual (`P/I/traces.json`):

| Program / seed | CPU baseline → I/merged | Memory baseline → I/merged | Saving explained by trace |
|---|---:|---:|---|
| fc02-adabasic-port / hello_ok | 19,353,210 → 14,029,388 | 60,529 → 48,707 | one shared checked context and saved raw fields; tailList 53 → 25, unConstrData 7 → 4, fstPair 5 → 3, sndPair 7 → 4, plus the duplicate tests in F1 |
| fc03-adabasic-port / multisig_two | 16,630,015 → 15,720,711 | 53,888 → 52,032 | tailList 36 → 28; every other builtin count is unchanged |

FC02 retains all 5 unBData, 2 unListData and 4 equalsByteString calls on hello_ok. FC03 retains all 3 unBData, 1 unListData, 3 equalsByteString and 3 chooseData calls on multisig_two. These counts corroborate the preserved scalar decoding, message/membership work and reference guards; counts alone are not the soundness argument. All 248 accepting probe rows have no CPU or memory increase; CPU reductions are exactly 5,323,822 for FC02 and 909,304 for FC03. The reported language-wide -1.01% is an aggregate fee metric, distinct from these per-script execution costs.

**Probe table.** Every listed row was evaluated independently on baseline, the supplied I artifact and the freshly compiled merged artifact, using only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. `A/C/E` means accept / explicit check rejection / evaluator builtin fault. All three outcomes agree in every row. Full arguments, context/artifact/compiler hashes, commands and individual outcomes are in `P/I/checked/*.json`; no setup failure counts as a rejection.

| Program / comparison | Rows | A | C | E | Verdict / kind differences | Tool errors |
|---|---:|---:|---:|---:|---:|---:|
| FC02 baseline vs I | 251 | 126 | 48 | 77 | 0 / 0 | 0 |
| FC03 baseline vs I | 238 | 122 | 51 | 65 | 0 / 0 | 0 |
| Combined FC02 baseline vs H+I+J | 251 | 126 | 48 | 77 | 0 / 0 | 0 |

The combined row repeats the same 251 contexts intentionally; both artifacts were actually evaluated, even though their UPLC hashes agree. The 489 distinct named argument rows require 1,467 evaluator calls across the three artifacts.

| Probe category | FC02 rows, A/C/E | FC03 rows, A/C/E | Differences |
|---|---:|---:|---:|
| Six purposes, including wrong purpose | 6, 1/5/0 | 6, 1/5/0 | 0 |
| All declared accepting/rejecting contexts | 3, 1/2/0 | 2, 1/1/0 | 0 |
| Bounded mutation of every accepting context, depth 8 | 94, 75/9/10 | 89, 65/15/9 | 0 |
| Datum/Maybe/reference malformed forms and datum-field kind | 16, 16/0/0 | 16, 13/3/0 | 0 |
| Every short context/TxInfo field-list prefix and long forms | 23, 2/2/19 | 23, 2/2/19 | 0 |
| Every TxInfo field replaced with wrong kind | 16, 15/0/1 | 16, 15/0/1 | 0 |
| Malformed/empty/nine/trailing-invalid signatories | 5, 1/1/3 | 5, 0/2/3 | 0 |
| Malformed validity-range kind/tag/short/long | 4, 4/0/0 | 4, 4/0/0 | 0 |
| Redeemer integer/list/map/empty-constructor/long-constructor | 5, 0/0/5 | 5, 5/0/0 | 0 |
| Signer combinations AB/AC/BC/ABC/AB+bad tail | 5, 0/4/1 | 5, 5/0/0 | 0 |
| Dual-invalid datum/Maybe × TxInfo/signers/range | 60, 10/20/30 | 60, 10/20/30 | 0 |
| Existing rejecting seed × malformed later fields | 14, 1/5/8 | 7, 1/3/3 | 0 |

**What was checked.** The order's strict no-dropped-check/no-added-check/no-kind-change rules; every changed source hunk and the legacy/in-context helper implementations; both Spending routes and the other five purposes; all accepting fixture seeds; the full depth-8 mutation matrix plus the explicit malformed/dual-invalid supplements; fresh public compiler outputs and source maps; all 66 artifact scope comparisons; the combined overlap artifact; pinned-pluc costs/verdicts/kinds and independently costed traces; and the unreachable unchecked route diagnostics. The ordinary compiler/evaluator probes are bounded. No compiler build, lake job, source modification or commit was performed.

Reproduce this experiment's probes and independent trace cross-checks:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 "$P/I/probe.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 "$P/I/trace.py"
```

`P/I/probes.log` records the probe command output. Direnv's cached environment loaded despite denied attempts to touch its read-only bookkeeping; all compiler and evaluator operations completed, and those bookkeeping diagnostics are not used as semantic evidence. This is a bounded conformance review of the supplied experiments, not a whole-compiler readiness claim.

The integrated review was also checked independently from the per-experiment
probes. `PARENT/provenance.json` pins merged HEAD
`a8b60beef49d5f52d03ff8d060bbe05203474ab1`, installed compiler digests and
the evaluator digest. Here `PARENT` is the common `costexp-r3-probes` root.
The full manifest compile records every actual public compile argv in
`PARENT/scope.json`; `PARENT/independent-result-validation.json` verifies
all persisted experiment outcomes independently of their printed summaries.
The integrated commands were:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$PARENT/integrated_scope.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$PARENT/scope_and_locked.py"
python3 -B "$PARENT/validate_evidence.py" --dossiers
```

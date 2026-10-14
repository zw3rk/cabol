verdict: REVISE
# Strict validity closure — narrow round 2

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed `git diff d469b6ca0..22bd06b539e44bca96b1c5f211febe277c7910fc`
on `family/pascard-strict-closure`: `a9be94d1d`, `dd9e17968`,
`7cf18291e`, and `22bd06b53`. Read round 1's `REVIEW.md` first, then
the third-round order, report, matrices, cost evidence, pin logs, and
register proposal. Accepted endpoint laws and the locked decoders' other
language laws were not reopened.

The four changed decoders are correct for the agreed context domain.
The round-1 implementation findings are closed. Revision is required
for excess allowance in several changed size caps and the proposal's
unqualified claim about other languages' coverage. Unchanged AdaBasic
and Karda decoders outside the assigned source changes remain non-strict;
they are explicitly scoped below, rather than treated as new defects in
these four commits.

No compiler build, Dune, Lake, commit, or source/test edit was performed.
Only this dossier and the designated probe directory were written.

Abbreviations for commands and evidence:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-pas-closure
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P=$S/codex/eq/pascard-closure-r2-probes
A=$S/eq/pascard-closure/r3
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
BASE=$S/bin-staging-r1
NEW=$R/_build/install/default/bin
FIXED=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Every independent value result in this dossier used **FIXED**, version
`pluc version 0.2.0`, SHA-256
`83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.
The defective PATH evaluator was never used. `evaluate_arg` requires an
exact unit result and a complete cost line; substring success detection
in the author's probe script was not reused.

Installed executables match the SHA-256 values in the author's matrices:

| Compiler | BASE SHA-256 | NEW SHA-256 |
|---|---|---|
| PasCard | `7f2d6f716b61463a3e32ff4866422a6852b11ed4347cadd88811c46c8f98c3b6` | `93d751a873eb73900ea8287d4c731a4901de8db71caa985730943362f4ad6b3a` |
| AdaBasic | `d19f46d25b693d9f9a3ada027826927c49ae22c31b5443879c09766adc6ee09e` | `904561e3bf69f04e4143377209172c5f22517e86545b9e1566728d0919ef59ee` |
| CardaLog | `d00c181c2a6e0c676e2dd2e66719368aee4eca753964096781a918d7fdd37eab` | `3370765c04a9f6582c2fa2e879d9e99266745c9536bf09746687ebc2ceaca13a` |
| Karda | `f2a8419fcd21ddaab163b60b90d83ddb64b4a480a8ea110a84852584ecd4ed42` | `bc862d04702500003131a74126405533006164904e594be5f66aeccf83ae764d` |
| CABOL | `6f19df1c0aba3e5ebe109b050a3e01a029a368a4bfa3cc0188b4e55012f7eedd` | `18c5a78caecdadfde34635d83a112fdbd2871c5eeb51c365d3704e3d57bc1a1c` |

Thus the supplied binaries are not stale relative to the author's
evidence. Version output alone would not identify this change. The
recorded source-to-binary build remains author evidence.

## Round-1 findings

1. **Closed — shared lower walks.**
   `residual_sc_fragment.ml:5247–5283`, `validity_starts_core`, and
   `residual_sc_pred.ml:200–239`, `validity_lower_core`, discriminate
   constructor kind before `unConstrData`, reuse its tag/fields pair,
   require `nullList(fields)`, and check `tag < 2` before the existing
   equality with 1. Every failed closure check reaches `TError`.
   Open remains `t + 1`; closed remains `t`. Finite POSIXTime decoding
   is unchanged. The constructor-kind check runs once, and the closure
   is not decoded twice. All four wrong Data kinds were independently
   checked on accepting endpoints; none faults in the evaluator now.
   The shared change is expressly intended for all four consumers,
   with per-language tests and measured stricter flips.
2. **Closed — upper and output-datum shapes.**
   `validity_upper.ml:294`, `decode_upper_value`, and
   `output_datum.ml:495`, `closure_join`, use `expect_data_tag`, one
   `un_constr`, then `check_list_len(..., 0)`. The former retains its
   range/equality tag tests and open `t - 1` law. The latter retains
   its equalities with 1 and 0 and open `t + 1` law. Both reject
   fielded constructors and integer closures by the error term.
3. **Closed for PasCard — PAS-31 decoder coverage and domain comment.**
   The proposal now includes both shared lower walks, the locked
   lower decoder, upper lane, and output-datum reader. The comment at
   `validity_upper.ml:308–314` now confines the unsigned-tag premise
   to CBOR-decoded ledger ScriptContexts. The accepted nonnegative
   premise and endpoint laws were not reconsidered. The newly added
   cross-language coverage statement needs the qualification in
   finding 2 below.

## Coverage

Searched backend and all four frontends for constructor unwrapping,
closure tags/fields, interval indices, lower/upper reads, shared builder
calls, live FC cores, narrowing, and script-argument lowering. The
repaired shared functions cover their callers by construction, including
in-context and bound-deadline variants; they are not fixture-specific.

| Language | Shared predicate routes | Shared fragment routes |
|---|---|---|
| PasCard | `product_compile.ml` legacy lower plan; public `residual_sc.ml` aliases | `canonical_v2.ml`, `v2_teaching_core.ml`, `script_record.ml`, `datum_bound.ml`, `datum_bound_core.ml`, `family_fc_residual.ml` |
| AdaBasic | `surface.ml` policy; `residual_sc_legs.ml` | `basic_core_residual.ml`, `basic_context_residual.ml`, FC01/FC05/FC06 residuals, `residual_sc_record.ml`, `residual_sc_narrowing.ml` |
| CardaLog | `surface.ml` policy; `residual_sc_surface.ml` plan | `residual_sc_surface.ml`, `residual_sc_narrowing.ml`, `constr_redeemer_head.ml`, `family_ports.ml`, `fc01_live_cps.ml`, `fc05_claim_cps.ml`, FC05/FC06 dispatch |
| Karda | `surface.ml` validity and multi-leg policies | surface FC02/fragment legs, `constr_dispatch.ml`, `fc01_live_core.ml`, `fc05_live_core.ml`, `narrowing_impl.ml`, `script_argument_impl.ml` |

PasCard's other closure decoders are now strict. No additional
PasCard decoder outside the listed five was found. CardaLog's other
endpoint decoding goes through its locked library's `lower_endpoint` /
`upper_endpoint` constructor patterns. Its complementary locked lane
is expressly excluded by the user; it is not a gap charged here.

The following **pre-existing decoders are outside the third-round
source assignment**, which permitted only the two shared backend files
and `src/pascard`. Their exclusion is a scope boundary, not a permitted
exception to ruling 16 or evidence that those languages are fully strict:

| Decoder | Public reachability and result with FIXED |
|---|---|
| `src/adabasic/basic_ctx_decode.ml:267`, `with_bound_parts`, used by `with_validity_lower` and `with_validity_upper` | General `ANY CONTEXT Ctx` / named CONTEXT validators. `Ctx.ValidityStart >= 1000` and `Ctx.ValidityEnd <= 4999` accept `Constr 0 [I 5]` and `Constr 1 [I 5]`; an integer closure is reject/evaluator. Tags 3 and 7 already reject/check. |
| `src/adabasic/basic_validity_end_residual.ml:287`, `closure_body` within `validity_end_leg` | The enrolled spending/datum `Ctx.ValidityEnd <= Close` lane. Same field/kind gap and same existing tag strictness. |
| `src/karda/value_view.ml:1233`, `validity_endpoint`, especially `closure_then_effective` at 1276 | `purpose: spending` policies using `tx[\`validity;\`from]` or `tx[\`validity;\`to]`. Tags 3 and 7 and both fielded closures accept; an integer closure is reject/evaluator. |

Evidence: `$P/gap-probes.json`, fresh sources, and BASE/HEAD UPLC.
These five programs have identical BASE/HEAD UPLC hashes and results.
This is actual public compilation and evaluation, not just a grep
finding. Their valid open/closed endpoints also accept.

Karda's complementary strict-closure commit `9f6a8fbcc` changes
`locked_emit.ml` and its test, not the `value_view.ml` decode above.
The limited diff of that other lane confirms it does not repair this
decode. `locked_emit.ml` itself is excluded as the user requested.
No supplied evidence assigns the two AdaBasic decoders above to a
complementary fix. They must be named in the proposal before a
whole-language shipped-capability claim. Required source changes for
those excluded paths would be constructor-kind and empty-field guards
on the single decoded pair, plus Karda's 0/1 tag guard; their endpoint
and infinite-bound laws should remain as currently specified. Such
code changes are not required edits for this narrow four-commit review.

## Never-looser

Verified the author's complete matrices with:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$H/guard.py" compare \
  "$A/base-all.json" "$A/new-all.json" --out "$P/flips-all-verified.json"
```

Exit 1 means the expected 88 changes, not an experiment failure. The
computed output equals `flips-all.json`. All 66 manifest entries match;
61 are measured with **8,499 rows**, and five are explicitly excluded
manifest gaps. The exclusions are the existing CardaLog FC04/FC06
declaration gaps and AdaBasic FC05 Claim/Cancel and FC06 Refund sidecar
gaps. They are not evaluated verdicts.

Independently regenerated all matrix contexts and checked every context
digest, source digest, and mutation configuration. Every manifest
source matches both the snapshot harness and this worktree. Every flip
is at **`root.0.7.0.1`**, the lower closure, from `Constr 1 []` to
`Constr 1 [I 0]`, `Constr 2 []`, or an integer. There are no upper,
non-closure, reverse, or check-to-evaluator flips.

| Language | accept → reject/check | reject/evaluator → reject/check | Total |
|---|---:|---:|---:|
| PasCard | 15 | 7 | 22 |
| AdaBasic | 12 | 6 | 18 |
| CardaLog | 16 | 8 | 24 |
| Karda | 16 | 8 | 24 |
| CABOL | 0 | 0 | 0 |
| Total | 59 | 29 | 88 |

The PasCard total includes the inherited locked tag fix from round 1,
because the requested BASE precedes that lane.

Spot-reran both matrix commands with `--bindir BASE|NEW`, `--pluc FIXED`,
`--out $P/base-spot.json|head-spot.json`, and separate `--work` directories,
selecting `fc01-adabasic-claim`, `fc01-cardalog-claim`, `fc01-karda-claim`,
`fc01-pascard-claim`, `fc01-cabol-ref`, and `locked-fc01-pascard`.
Both exited 0. Each has **1,032 rows**; every row, compiler hash, and
UPLC hash matches the corresponding author matrix. Their compare exits
1 with 25 expected stricter changes. Evidence is in `$P/flips-spot.json`
and `$P/matrix-audit.json`.

The locked PasCard matrix remains **48 accept / 70 reject**, all 70
rejects **check**, with FIXED. BASE has 49/69 as expected.

## Probes

Ran `$P/review_probes.py` with `PYTHONDONTWRITEBYTECODE=1`. It freshly
compiles via each supplied CLI, then calls
`FIXED --costs-stdout PROGRAM.uplc --arg ARGUMENT`. Arguments, outcomes,
compiler hashes, and UPLC hashes are retained in `$P/value-probes.json`
(212 BASE/HEAD evaluations).

The lower programs are PasCard `StartsAtOrAfter(1000)`, AdaBasic
`TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)`, CardaLog
`shared_valid_from` (`tx_validity_lower(L), L >= 1000`), and Karda
`VALID-LOWER >= 1000`. Each HEAD program:

- accepts closed 1000 and open 999;
- rejects closed 999 by check;
- rejects tags 2, 3, 7, 126, 127, and 200 by check;
- rejects `Constr 0 [I 5]` at open 999, `Constr 1 [I 5]` at closed
  1000, and integer, map, list, and bytes closures by check.

BASE accepts the bad tags and fielded closures on those paths and
faults on the four wrong kinds. Thus these are discriminating probes.

PasCard `EndsAtOrBefore(4999)` uses the corresponding upper boundaries:
closed 4999 and open 5000 accept; closed 5000 and open 5001 reject/check.
All listed malformed tags/shapes reject/check at otherwise accepting
upper endpoints. Its BASE accepts the bad tags/fields and faults on
wrong kinds. The output-datum TagGate similarly rejects the shapes
that BASE accepts or faults on; its pre-existing tag rejection remains.

The locked fixture and `LockedPascalRecord` were freshly compiled and
all their stated DO/DON'T examples run with FIXED, including tag 200.
`$P/register-record-probes.json` records the extra 30 BASE/HEAD rows.
HEAD fixture and record have the same UPLC SHA-256:
`27a50e91d236dd0091fb3e142a29451287d1035173f21b973bd2325d8f5796a9`.

## Pins

Read every changed assertion in `22bd06b53`. Sizes, costs, and hashes
move only on artifacts that use the changed shared walks. The common
accepting execution increase of **1,804,570 CPU / 7,401 memory**, and
Claim's **69 Flat bytes**, agree across the relevant reported pins.
No value/rejection assertion, timeout, cleanup assertion, or semantic
source-mutation assertion was removed or weakened. Some text-size caps
do gain unnecessary additional allowance; see finding 1.

| File | Pin review |
|---|---|
| `test_backend.ml` | Vesting 15,990 and vault 54,482 rendered bytes independently reproduced through the installed backend; new 17,600/60,000 caps exceed those measurements. |
| `test_residual_sc_fragment.ml` | Author logs confirm M8 380,394 pretty / 125,452 compact; unchanged map/scaling checks remain. New caps 418,500/138,000 add allowance. 3B measured 229,888 pretty, cap 252,900. Fallback `a4g43` → `a4g53` follows the appended private names 43–52 and still asserts a legal emitted fallback. |
| `test_fc05_claim_live.ml` | Author log prints pretty 150,976; 166,100 cap adds allowance. Compact/map/cost checks stay. |
| `test_a4g_fc05_residual.ml` | Pretty 275,894 → 287,391; Flat 2,138 → 2,207; double CBOR 2,144 → 2,213. Updated bounds are the measured values; Cancel and other bounds stay. |
| `test_a1b_contract_cost.ml` | Vesting pretty 62,956 → 68,258, CPU 26,009,307 → 27,813,877, memory 100,315 → 107,716. Claim pretty 275,996 → 287,493, Flat 2,189 → 2,258, double CBOR 2,195 → 2,264. Exact measured ceilings; other bounds unchanged. |
| `test_a4h_fc01_live.ml` | CPU 26,009,231 → 27,813,801; memory 100,315 → 107,716. Exact measured ceilings. |
| `test_b05_source_coordinates.ml` | Claim identities `80aebd2e…` / `69cb7ab7…`; Refund `7f3f2a8b…` / `40eb068e…`. Both affected lower walks move; full identity, filename, coordinate, and mutation checks remain. |
| `public_compile_profile_suite.ml` | Karda baseline `e2241b33…`, mutant `06ca4589…`; both artifacts change, while the assertion that a semantic mutation changes the artifact remains. |
| `test_recovery_vault.ml` | Compact measured 136,296; strict cap 149,930 adds allowance. Retained-artifact/map checks remain. |
| `test_recovery_vault_v2.ml` | Fingerprint `2ccc0763…`; exact pretty 266,970, compact 115,062, map 46,462; Flat candidate 2,176 and SHA-256 `97c6d4cd…`; exact Claim CPU 36,194,435 / memory 144,947. Changed strict ceilings are measured + 1. Cancel and unrelated bounds stay. |

The entire pin diff was inspected, including full digest literals.
Author logs support the pin passes; I did not independently rerun all
pin tests or remeasure every artifact. Short hashes above identify the
full assertions in the reviewed files, not newly computed hash evidence.

## Tests

New tests in `test_adabasic.ml`, `test_cardalog.ml`, `test_karda.ml`, and
`test_pascard.ml` compile source through the actual public library
compilers and evaluate the produced artifact with `Eval_reference`.
They cover the shared predicate walker. The added canonical lower test
in `test_tp_validity_upper.ml` covers the shared fragment walker.
The same file and `test_output_datum_reads.ml` cover the changed upper
and output-datum shapes.

They assert unit success for valid endpoints and exactly
`Failure "error term"` for malformed closures. BASE's acceptance of
fields/bad tags and wrong-kind evaluator failures discriminate these
assertions. No newly added repository case needs tag 2 or 7–126 to
pass on an evaluator. The fixed CLI probes above supplement, rather
than get confused with, the repository's reference evaluator.

The author reports the known base PasCard/backend/A4g failures and the
20 AdaBasic installed-API failures. Source inspection supports the
installed-API explanation: `test_adabasic_installed_api.ml:288` expects
a quoted `Error: Internal path "…" is dangling.` substring. The log
instead contains ANSI-bold, unquoted module names. The negative clients
still fail to import their private/retired modules. Those assertions,
module visibility declarations, and AdaBasic interfaces are unchanged
by this diff. The observed failure depends on diagnostic rendering, not
the validity-closure check. No independent installed-API rerun or
environment-wide causality claim is made.

## Cost

Independently ran:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$H/measure.py" --bindir "$NEW" \
  --pluc "$FIXED" --out "$P/cost-locked.json" \
  --work "$P/cost-locked.work" --case locked-fc01-pascard
```

Exit 0. With FIXED, the locked accepting fixture is **56,176,786 CPU /
223,941 memory / 2,047 witness bytes / 107,039.7419706 lovelace**.
UPLC SHA-256 is `27a50e91…`; parameter SHA-256 is
`66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.
These equal round 1's strict locked artifact and fee exactly. Its
decoder did not change in this round.

The changed checks meet the requested structural cost criterion:
one kind discrimination, one closure `unConstrData`, one empty-list
test, then tag tests on the reused tag. The two shared walks and upper
lane add the single range comparison; output-datum retains its accepted
two equality dispatch. There is no redundant closure unwrap or field
walk. This is not a new global optimality claim or an optimization
proposal. Rendered text growth is distinct from on-chain execution cost.

## Register text

Read `$S/eq/pascard-closure/register-proposal.md` sentence by sentence
against the relevant code. PAS-31's PasCard decoder list, shape checks,
unchanged lower/upper endpoint arithmetic, and all DO/DON'T examples
are correct. The four-language amendments correctly describe their
listed shared routes and endpoint examples.

Ran the actual AdaBasic `REQUIRE TX_LOWER_BOUND >= 1000` and CardaLog
`tx_lower_bound(1000)` residual-plan sources through their installed
public library compilers using the existing OCaml toplevel, not a
compiler rebuild. `$P/compile_register_legacy.ml` loads the installed
packages and only emits UPLC into P; `$P/compile-register-log.txt`
records success and the two backend size measurements. Then FIXED
evaluated all seven amendment rows per language, with the expected
unit/check outcomes (`$P/register-legacy-probes.json`). The AdaBasic
spelling is a legacy public **library** route; the current generic CLI
retires PROGRAM sources. The canonical CLI spelling was separately
run in the main probes. Karda's stated source and the two Pascal
programs were also run, as recorded above.

The sentence "Their closure flag is strict for the same reason" after
"AdaBasic, CardaLog, and Karda compile through the same two shared walks"
overstates AdaBasic/Karda's whole-language result. The proposal does
not name the independently demonstrated exclusions. Its lists also
omit strict callers `basic_context_residual.ml` and
`residual_sc_narrowing.ml` in AdaBasic, and `script_argument_impl.ml`
in Karda. These omissions do not weaken code coverage through the
shared functions, but the coverage text should be complete.

## Findings and required changes

1. **Medium — changed size caps add more allowance than the measured
   change needs.** Re-pinning at a fresh measurement + approximately
   10% resets headroom. For example, composed pretty needs only 394
   characters above the old 380,000 cap; the new cap rises by 38,500.
   Keep the other assertions. Set the affected changed bounds to the
   measured values below (strict bounds use measured + 1), and correct
   their explanatory comments:

   | File and function | Required bound |
   |---|---|
   | `test/backend/test_backend.ml`, `test_w11_cost_envelope` | Vesting `<= 15_990`; vault `<= 54_482`, instead of 17,600/60,000. |
   | `test/backend/test_residual_sc_fragment.ml`, `test_composed_evaluation` and `test_sizes_attribution_and_determinism` | Pretty `<= 380_394`; compact `<= 125_452`, instead of 418,500/138,000. |
   | Same file, `test_decoded_context_3b_paid` | Pretty `<= 229_888`, instead of 252,900; retain compact/map bounds. |
   | `test/cardalog/test_fc05_claim_live.ml`, `test_association_sizes_and_cost` | Pretty `<= 150_976`, instead of 166,100. |
   | `test/pascard/test_recovery_vault.ml`, `test_compile_one_retained_artifact` | Compact `< 136_297`, instead of 149,930. |

   The other changed size, cost, and hash pins do not need revision.
   This finding concerns the newly changed caps, not accepted old caps
   elsewhere or a demand for compiler optimization.

2. **Medium — qualify the register proposal's coverage.** In
   `$S/eq/pascard-closure/register-proposal.md`, the introductory
   cross-language paragraph and AdaBasic/Karda amendments must state
   that the **shared routes** became strict. Name the excluded
   `basic_ctx_decode.with_bound_parts`,
   `basic_validity_end_residual.validity_end_leg` closure body, and
   `value_view.validity_endpoint` decoders and their observed shape/tag
   gaps. State the reason: outside this lane's assigned source files;
   Karda's complementary locked lane does not touch its value view.
   Do not claim ruling 16 is fully shipped for those languages yet.
   Include the omitted strict callers listed in Register text. Keep
   PAS-31's verified examples and all accepted endpoint laws. Label
   the AdaBasic TX_LOWER_BOUND example as the public legacy library
   route, or present the already-probed canonical CLI spelling.

No further change to the four repaired decoder implementations is
required by this narrow review. The source fixes for the named excluded
decoders need separate assignment if language-wide completion is claimed.

## What I did not check

No build/Dune/Lake or full test gate was run. No independent compiler
source-to-binary qualification, full 66-case rerun, full source sweep,
Lean proof, or live transaction was performed. The complete matrices
were verified with regenerated inputs and six cases rerun; the broader
suite/sweep and most pin measurements remain explicitly author evidence.
The toplevel package lookup initially failed, then succeeded with the
existing findlib paths; setup failures were not counted as value evidence.
Complementary locked lanes were not re-reviewed, apart from checking
whether Karda's closure fix touches the separately identified decoder.
No negative-tag/domain ruling or accepted endpoint point was reopened.
`git diff --check d469b6ca0..HEAD` passed. Source, tests, original dossier,
proposal, author evidence, and Git history were preserved.

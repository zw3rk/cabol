verdict: REVISE
# Independent review, round 2 — list-limit removal (narrow)

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

Review date: 2026-10-14. The executable revisions resolve F1–F4, and the corrected Karda command resolves F5. Two statements in the scratch register proposal still need correction. No compiler or test change is required by this verdict.

## Scope

Reviewed exactly `git diff 7832069e3..2a4a13ab6ba216db75495f3acc77179927b31c0e` on `family/limits`, plus the supplied F5/register text. HEAD remained `2a4a13ab6ba216db75495f3acc77179927b31c0e`. The delta comprises `6d1aeab42` (F1 census), `d2f26d83d` (F2 cell evidence), `d01399cbc` (F3 positive integer caps), and `2a4a13ab6` (F4 withdrawal walk): 19 files, 159 insertions, 105 deletions. The initial worktree was clean. Round-1 accepted points remain accepted; this review does not repeat that qualification.

Read the round-1 dossier, the end of `eq/limits-r3-run.log`, the revision diff and affected source/tests, and the relevant author evidence. The reviewed scratch proposal has SHA256 `c7f261356afe1408e3c8887d734eaa348e05e3eb403d9c5124791c74645fa37f`.

Paths abbreviated below:

- **P**: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/limits-probes/r2/`.
- **A**: `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/limits/`.
- Base compilers: the supplied `scratchpad/takeover/bin-merged/`; new compilers: this worktree's `_build/install/default/bin/`.

All reviewer external evaluations, including guard and Make checks, used exactly `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (`pluc version 0.2.0`). The emitter and OUnit semantic tests separately use `Eval_reference`; they are labelled as such below.

`P/tools.json` retains executable hashes, real paths and mtimes. None of the five new installed CLIs predates the newest relevant language/backend source (2026-10-14 22:27:01 local); their exercised behavior matches the revisions. This is a freshness check, not a reproducible-build attestation. No build was performed. This review was performed by the named reviewer without delegated agents.

## F1 — census identity: resolved

`source-063` now identifies `examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard` as 405 bytes, SHA256 `dc8bc39350c84f35fde0e942ece6c2f0b49e1fc67ef8c9907b871d5fcde4b584`. Those are the actual current bytes/hash.

Reran these exact commands; each exits 0:

```sh
python3 -B scripts/test/family/check_family_contract_coverage.py --audit
python3 -B scripts/test/family/check_family_contract_coverage.py --check-generated
```

The audit reports 154 sources, 40 implementations, 32 cells, 77 semantic and 54 ABI cases; the generated view passes. Separate exit codes and output are retained in `P/coverage-checks.json`.

## F2 — production cell evidence: resolved

A's `f2-emit.log` records the production emitter writing 53 records and exiting 0. Independently reran the existing native producer, with a 120-second subprocess timeout, exclusively into P:

```sh
_build/default/test/family/emit_cell_evidence.exe --unaccepted-directory <P>/emitter-capture
```

`P/emitter.log` records the command and exit 0. Its output is **byte-identical** to tracked `test/family/cell_evidence.json`: 303992 bytes, SHA256 `6dbe6d18730f521b85e04ccc1188e0cee563a72093ea0f480fd9624a29b2ea74`. The sidecars retain the source, SPEC, same-compile UPLC, inputs and actual `Eval_reference` outcomes. The producer hash is `dcf538aeb6b8d73d7799a4fc9ceb7fbf922a5d632a948c23e4311bc17c6b3f48`.

This existing producer predates F3/F4; I used it to verify the F2 capture's origin and consistency, not to qualify the later large-cap or withdrawal changes. Those changes were checked with the current installed CLIs and focused test executables. Current CLI recompiles of both corrected records match the retained producer artifacts exactly, apart from the CLI's added terminal newline.

All 53 records change `policy_root`, freshly derived from the current SPEC bytes. Fifty also change artifact bytes/digests and rebind their result rows to that artifact. Three change only the policy root. No observed success boolean flips in any generic, semantic or ABI vector; schema, generator, vector ids/root and checker probes remain identical.

The table lists every changed record. Indices are zero-based `implementations` indices. **S** means the source changed in this list-limit lane: FC03 PasCard loses `bounded 8`; FC05 AdaBasic claim loses `UP TO 8`. **C** means emitted compiler output changed since the previous genuine capture. Every row also refreshes its SPEC policy root (**P**). For the AdaBasic claim, the source root was already retagged before the reviewed delta; this regeneration finally replaces the stale artifact observations rather than merely changing that root. The three **P only** rows have unchanged source/artifact observations and genuinely refreshed policy roots, not compiler-output changes.

| Index | Record | Pretty UPLC bytes, previous → regenerated | Reason |
|---:|---|---:|---|
| 0 | FC00 / PasCard / port | 16671 → 18838 | C |
| 1 | FC00 / AdaBasic / port | 16860 → 19051 | C |
| 2 | FC00 / CardaLog / port | 20329 → 20329 | P only |
| 3 | FC00 / Karda / port | 3256 → 6478 | C |
| 4 | FC01 / PasCard / claim | 119480 → 115448 | C |
| 5 | FC01 / PasCard / port | 119480 → 115448 | C |
| 6 | FC01 / PasCard / refund | 31398 → 24378 | C |
| 7 | FC01 / AdaBasic / claim | 151894 → 177300 | C |
| 8 | FC01 / AdaBasic / port | 150907 → 176376 | C |
| 9 | FC01 / AdaBasic / refund | 28830 → 22314 | C |
| 10 | FC01 / CardaLog / claim | 52539 → 57526 | C |
| 11 | FC01 / CardaLog / port | 52539 → 57526 | C |
| 12 | FC01 / CardaLog / refund | 34253 → 29080 | C |
| 13 | FC01 / Karda / claim | 130580 → 125300 | C |
| 14 | FC01 / Karda / port | 130580 → 125300 | C |
| 15 | FC01 / Karda / refund | 32040 → 24894 | C |
| 16 | FC02 / PasCard / port | 36034 → 28706 | C |
| 17 | FC02 / AdaBasic / port | 114062 → 101027 | C |
| 18 | FC02 / CardaLog / port | 40036 → 34576 | C |
| 19 | FC02 / Karda / port | 34246 → 27170 | C |
| 20 | FC03 / PasCard / port | 58945 → 58864 | S + C |
| 21 | FC03 / AdaBasic / port | 30054 → 39496 | C |
| 22 | FC03 / CardaLog / port | 63005 → 63214 | C |
| 23 | FC03 / Karda / port | 63364 → 60972 | C |
| 24 | FC04 / PasCard / port | 47586 → 40859 | C |
| 25 | FC04 / AdaBasic / port | 43221 → 37085 | C |
| 26 | FC04 / CardaLog / port | 19539 → 19539 | P only |
| 27 | FC04 / Karda / port | 44337 → 38081 | C |
| 28 | FC05 / PasCard / cancel | 31350 → 24330 | C |
| 29 | FC05 / PasCard / claim | 243781 → 226981 | C |
| 30 | FC05 / PasCard / vault | 819708 → 787522 | C |
| 31 | FC05 / AdaBasic / cancel | 31517 → 26365 | C |
| 32 | FC05 / AdaBasic / claim | 247630 → 230714 | S + C |
| 33 | FC05 / AdaBasic / port | 841482 → 883500 | C |
| 34 | FC05 / CardaLog / cancel | 33887 → 28746 | C |
| 35 | FC05 / CardaLog / claim | 141493 → 129417 | C |
| 36 | FC05 / CardaLog / dispatch | 836682 → 801620 | C |
| 37 | FC05 / Karda / cancel | 58552 → 56184 | C |
| 38 | FC05 / Karda / claim | 419509 → 397086 | C |
| 39 | FC05 / Karda / port | 778548 → 746846 | C |
| 40 | FC06 / PasCard / port | 305347 → 293700 | C |
| 41 | FC06 / AdaBasic / port | 433967 → 455985 | C |
| 42 | FC06 / AdaBasic / refund | 64233 → 53228 | C |
| 43 | FC06 / CardaLog / claim | 37583 → 30051 | C |
| 44 | FC06 / CardaLog / dispatch | 337996 → 324405 | C |
| 45 | FC06 / CardaLog / port | 12764 → 12764 | P only |
| 46 | FC06 / CardaLog / refund | 50623 → 48075 | C |
| 47 | FC06 / Karda / port | 381506 → 355085 | C |
| 48 | FC06 / Karda / refund | 117496 → 103901 | C |
| 49 | FC07 / PasCard / port | 69810 → 60613 | C |
| 50 | FC07 / AdaBasic / port | 63972 → 72633 | C |
| 51 | FC07 / CardaLog / port | 31960 → 33043 | C |
| 52 | FC07 / Karda / port | 24423 → 21255 | C |

`P/cell-changes.json` retains the complete old/new field differences. Independently verified every source/policy domain-separated root against current bytes and every result-row artifact binding. Historical sealed evidence and review files are untouched by the delta: no `lode/` path changes, no frozen-vector edit, and no historical artifact promoted or rewritten.

Spot-checked records **20** and **32** by freshly recompiling through the installed public CLI and evaluating all their captured vectors with fixed pluc: 26 FC03 PasCard evaluations and 31 FC05 AdaBasic claim evaluations. The normalized pretty artifacts are:

- FC03 PasCard: 58864 bytes, artifact-domain digest `caa1198b084a1c73b39d37309faaabe04d1764dba4a6b2b9a46549ab18913204`.
- FC05 AdaBasic claim: 230714 bytes, artifact-domain digest `b856c263425b091c174e1cb5df1f508509d64f17e017588fb8f0cacde0d032ec`.

All 57 unit-success observations agree with the regenerated records. FC03's semantic accepting vectors return unit; its rejecting controls reject. The generic vectors' all-false FC03 results are real outcomes on their different inputs. The AdaBasic claim is an unapplied parameter factory: one Data argument returns a **lambda**, not unit, for these captured vectors. All its recorded `observed: false` values are therefore truthful non-unit observations, not a claim that 31 bound validators failed a policy check. The sidecar records `success-closure`, and fixed pluc confirms the returned lambda (CPU 64100, memory 500). No setup failure or synthetic verdict is treated as runtime evidence.

## F3 — positive integer caps: resolved

PasCard admission now checks positivity without `Z.fits_int`; `canonical_v2.ml` passes `runtime_bound` directly as `Z.t`. AdaBasic's transaction-output parser and validation likewise retain the positive `Z.t`, and both the specialized FC05 route and parameterized structural route pass it without `Z.to_int`. The three affected shared fragment APIs take `Z.t` maxima; `Walk_at_most` retains a `Z.t` and emits it through `Cps_builder.integer`. Its counter still decrements and rejects element N+1. The remaining `Z.to_int` adaptations in the two Karda callers preserve their pre-existing cap domain; they do not narrow the PasCard/AdaBasic paths under review.

Independent probes compile `4611686018427387904` (2^62) and `100000000000000000000000000000000000000` in both languages. Both exact constants survive into emitted UPLC. Short accepting contexts accept. AdaBasic was checked through both `adabasic contract compile --validator Claim` with policy arguments and generic `adabasic compile`, applying that factory's typed bytestring/integer parameters with pluc before its Data context.

For 2^62, the exact PAS-32 worked source with two authorized signers accepts at CPU 28872512, memory 121297. AdaBasic's specialized three-output example accepts at CPU 65327606, memory 232498; its generic factory, correctly applied, also accepts (CPU 59041228, memory 208386). A one-authorized-signer control still rejects in PasCard. These are real fixed-evaluator outcomes.

The 12/13 law passes in PasCard and both AdaBasic routes: twelve elements accept and thirteen reject by check, including AdaBasic contexts where the payment already appears first. Existing focused tests also exercise the omitted-bound walk and explicit twelve cap. Selected OUnit cases `threshold-v2:5`, `threshold-v2:6`, `a4g-fc05-residual:3`, and `a4g-fc05-residual:4` all pass; these semantic tests use `Eval_reference`. The eight `a4g-fc05-syntax-core` cases pass.

Probed `0`, `-1`, `1.5`, and a non-integer name through base and new CLIs. Diagnostics are byte-identical for the same probe path and retain line/column locations. PasCard uses `PASC-P5-E010`; AdaBasic retains `ABAS-A4G-BOUND-ZERO`, `ABAS-A4G-BOUND-NEGATIVE`, `ABAS-A4G-BOUND-INTEGER`, and its decimal trailing-token diagnostic. The syntax suite retains malformed-clause cases. The counting `FOR i = lo TO hi UP TO n` construct is unchanged: the only parser edit removes the host-width check inside `parse_live_iterable`.

Reproduction: `python3 -B <P>/narrow-probes.py` (exit 0, 123 recorded rows, 90 external evaluations). Exact compiler/evaluator argv, raw stdout/stderr, argument files and outcomes are retained beside `P/narrow-results.json`; `P/register-huge.json` retains the exact proposal example.

## F4 — withdrawals: executable fix resolved; register wording needs correction

The diff removes only the forced eight-entry counter, its overflow branch, and the bound argument. Credential matching, purpose and payload decoding, quantity decoding, and threshold behavior retain their original wiring. Pointer keys skip; a foreign base credential still fails the credential check. `REWARD_WITHDRAWN_PRESENT` retains early success on a matching entry; `REWARD_WITHDRAWN_AT_LEAST` accumulates to the end. Neither walk has a compiler length cap.

The new regression uses pointer-key prefixes followed by a base reward credential. It therefore genuinely reaches entries 8 and 9; a foreign base prefix would reject before reaching them. The entire installed `test_xr_rewarding.exe` runs 14 tests, exit 0, using `Eval_reference`.

Independent public-CLI/fixed-pluc results agree with the author:

| Predicate | Match at entry 8 | Match at entry 9 | Nine pointers, no match |
|---|---|---|---|
| `REWARD_WITHDRAWN_PRESENT()` | accept; CPU 34029074, memory 131616 | accept; CPU 36397511, memory 141113 | reject/check |
| `REWARD_WITHDRAWN_AT_LEAST(10)` | accept; CPU 35248650, memory 136953 | accept; CPU 37617087, memory 146450 | reject/check |

Wrong purpose, foreign base credential and malformed staking tag reject by check. Malformed payload or matched quantity rejects through the evaluator's builtin fault, as before. A matched quantity below the positive threshold rejects by check. The guard does not turn these faults into accepting values.

**The newly revised ABA-43 sentence “A map with no match still rejects” is not universally true.** Existing tests explicitly require no match to count as quantity 0 for `AT_LEAST`: `test_xr_rewarding.ml` tests both an absent parameter threshold zero and literal `REWARD_WITHDRAWN_AT_LEAST(0)` as accepting. Fixed pluc confirms current `AT_LEAST(0)` accepts an empty map (CPU 14047197, memory 52885) and nine pointer-only entries (CPU 35363130, memory 138358). The supplied base compiler also accepts the empty-map zero-threshold control. This is unchanged value-predicate behavior, not a new executable regression. See finding R2-1.

## F5 — Karda command: resolved

KRD-38 correctly names the library `plan.maximum` / `lower_source ?maximum` contract, states that `karda compile` has no `--maximum`, and distinguishes planning configuration from evaluator verdicts. No incidental compile flag was introduced.

Ran the replacement example with the current installed binary and the actual source path:

```sh
_build/install/default/bin/karda plan examples/family/contracts/FC03-multisig-threshold/karda/port.karda --flagship fc03 --guard-id limits-review --maximum 8
_build/install/default/bin/karda audit-normalize examples/family/contracts/FC03-multisig-threshold/karda/port.karda --flagship fc03 --guard-id limits-review --maximum 8
```

Both exit 0 and record `"maximum":"8"`. The `compile` control with `--maximum 8` exits 1 with `unknown flag "--maximum"`. Exact raw outputs and commands are in P. These are planning/CLI observations, not transaction verdicts. The accepted round-1 library-cap finding remains accepted.

## Never-looser

Independently reran the guard with both supplied compiler sets, fixed pluc and the same protocol parameters. `python3 -B <P>/guard-review.py` exits 0. The original matrix has 71 cases: the base has 65 measured, one compile error and five declared exclusions; the new compiler has 66 measured and the same five exclusions.

The single separated case is `fc03-pascard-port`: same current source hash on both sides, base `PASC-P5-E010`, new 97 evaluator rows (72 accept, 25 reject). It is a compiler-admission change and was not falsely counted as a base runtime acceptance. The **70 shared cases** include 65 measured cases and five matching exclusions, with **8866 evaluator rows** on each side. `guard.py compare` exits 0, no flips, empty differences JSON. This compares both verdict and rejection kind; context coverage/digests and parameters match. P retains both full matrices, both shared matrices, the separated record and comparison output.

Independently ran, with fixed pluc first on PATH and Python bytecode writes disabled:

- `make test-cost-fixture-matrix`: exit 0; all five locked fixtures have 118 rows each (48 accept / 70 reject), zero differing rows.
- `make test-cost-rewarding-accept`: exit 0; all five languages match their declared rewarding verdicts.

These targets contain no build prerequisite. `P/focused-commands.json` retains these and the direct test-executable commands; all OUnit logs were redirected into P and runners were sequential.

For the reported suites, inspected `A/suites-review.log`: AdaBasic exit 1, PasCard exit 1, Karda/CardaLog/family exit 0. The requested failure identities are confirmed:

- `threshold-v2:18` is base `threshold-v2:15`, “v2 size and cost envelopes”. Three cases were inserted before it: explicit author bound 12, above-host-int bound, and nine-signer examples. Round 1 had two insertions and called it index 17; this delta adds the third. The explicit `bounded 8` FC03 source and its `<60400` assertion are unchanged. The historical `grok/closure-rest/suites.log`, current author log and independently rerun selected test all measure **pretty 61139, compact 38215, map 20421, flat 649, double-CBOR 655**. The direct selected rerun exits 1 on exactly that assertion. It is the same failing measurement, not a new limit-removal regression. No envelope was weakened.
- The current log has exactly the same **20 installed-API case identities** as the previous capture: indices 2–7, 10–11 and 22–33. `test_adabasic_installed_api.ml` is unchanged in this delta. The samples reach the OCaml compiler and reject the private imports; assertions expect quoted contiguous diagnostics, while this environment supplies ANSI-formatted/unquoted names. This remains an environment/diagnostic-string mismatch, not evidence of a private-module leak. `P/installed-api-signatures.json` retains the exact signature comparison. I did not rerun those 20 cases or claim the whole suite is green.

The other already accepted PasCard failure, `flagship-envelope:5`, is still reported in the author log and was not reopened. The reported 775-row HOLD sweep was read as supporting author evidence; it was not independently rerun.

## Register text

PAS-32's revised positive-integer domain and ABA-43's optional transaction-output `UP TO` grammar now agree with lowering and the probes. The counting-loop/type-cap distinctions remain true. KRD-38's corrected library/planning distinction and its example are true. CLG-37 remains consistent with the accepted round-1 planner/reference/on-chain distinctions and honest FC04 gap; no changed compiler behavior requires reopening those points.

The proposal cannot be adopted verbatim yet. Besides ABA-43's absent-match overstatement, its introduction still assigns every new worked verdict to `probe-rows.tsv` or `probe-r23-rows.tsv`. The F3 huge-cap and F4 withdrawal outcomes were added later and are actually in **`probe-review-rows.tsv`**, with `probe-review-run.log`; neither of the two named older TSV files contains those rows. This is a provenance-text correction, not a challenge to the independently verified values. See R2-2.

## Findings and exact required changes

### R2-1 — qualify the newly revised ABA-43 withdrawal paragraph

At `A/register-proposal.md:81`, replace the blanket whole-map/no-match statements with the actual unchanged predicate laws. Suggested exact replacement for those two portions:

> The withdrawal walk has no compiler cap. `REWARD_WITHDRAWN_PRESENT` succeeds on the first matching entry and rejects if the map is exhausted without a match. `REWARD_WITHDRAWN_AT_LEAST(n)` folds to the end; no match counts as quantity 0, so a positive threshold rejects and threshold zero accepts.

Keep the credential, purpose, payload and quantity statements and the successful 8th/9th examples. **Do not change the compiler or the existing zero-threshold tests to make the prose true.** Only this revised register text needs correction; executable F4 is resolved.

### R2-2 — cite the new F3/F4 worked-evidence files

At `A/register-proposal.md:5`, add `probe-review-rows.tsv` / `probe-review-run.log` as the source for the newly added large-cap and withdrawal worked outcomes. Retain the existing `probe-rows.tsv` and `probe-r23-rows.tsv` citations for their original rows, and retain the distinction between planning records and evaluator verdicts. No evidence regeneration or executable requalification is required for this text-only correction.

These two scratch-proposal edits are the complete required change list. No other finding remains in the reviewed delta.

## What I did not check

No dune, lake, project build, source/test repair, commit, push, publication or deployment. Only this dossier and reviewer probe/evidence files were written. The existing compilers were used as supplied; their builds were not independently reproduced. No full suite rerun, full route-sweep rerun, whole-tree audit, renewed qualification of accepted round-1 points, arbitrary transaction-size resource qualification, or ledger admission test. No complete external reevaluation of all 53 cell records: the existing producer's full `Eval_reference` capture was reproduced, and two records were independently recompiled and externally evaluated. No new on-chain CardaLog FC04 claim or new public language contract is asserted.

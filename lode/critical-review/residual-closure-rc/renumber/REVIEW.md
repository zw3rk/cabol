verdict: REVISE
# RC register renumbering and CU-128 fence review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## scope

Reviewed `9ab1e111f` and `26b2508d8` against `a23de4e2f` on `family/rc-renumber`, using `git log --oneline a23de4e2f..HEAD` and the complete diff. Item A passes. Item B corrects the direction but introduces a false CardaLog capability claim.

Commands below use these exact paths:

```sh
PROBES=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/renumber-probes
BIN=${PROBES%/codex/renumber-probes}/bin2
```

## Item A checks

- **A1 — PASS.** In `lode/language-family/corpus-translation-2026-09-17/sections/`: `pascard.md:828` is D-P/PAS-30; `cardalog.md:604` is I-L/CLG-32; `cardalog.md:772` is T-L/CLG-33. Provenance at `pascard.md:821`, `cardalog.md:589,758` follows the existing “renumbered … (as drafted) → …” convention (`pascard.md:1443`, `cardalog.md:1594`). The rewritten controller notes at `pascard.md:1105` and `cardalog.md:970` correctly preserve I-P/PAS-23 and RL/CLG-20. Entries remain in place.
- **A2 — PASS on edits.** Independent base sweep: `git grep -n -E 'PAS-23|CLG-20' a23de4e2f -- . ':(exclude)_build*' ':(exclude)**/_build*/**'`; **75 matching lines, 84 occurrences (31 PAS-23, 53 CLG-20)**. Every occurrence, its context, meaning and expected action is in [base-citations.tsv](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/renumber-probes/base-citations.tsv). The diff changes every living D-P/I-L/T-L citation correctly and no I-P/RL citation. `python3 "$PROBES/audit.py"` reports `historical: 24 matching files byte-identical` and `living ranges and conditional drafted tails: byte-identical`.
  - **Comparison with citations.tsv:** no action disagreement. Its staging labels are overly broad: `w2-register-staging.json:5,9,59,67` mean I-P, D-P, I-L, T-L respectively; new `cardalog.md:589` means I-L alone, rather than “I-L/T-L”. It omits `pascard.md:1116` (base :1107) and `lanes/XRpascard-REPORT.md:277`; both are conditional draft-number text correctly preserved.
  - **MintsAssetAtLeast:** agree with I-P for `pascard.md:1244` (base :1235), `residual-closure-2026-10-05/lanes/MP-REPORT.md:261,333`, and `critical-review/residual-closure-r3/mp/REVIEW.md:201`. Among the two collided PAS-23 entries, I-P supplies the exact own-hash mint form (`pascard.md:788`); D-P supplies output-datum accessors. The generic form also appears in PAS-22 (`pascard.md:569,980`), so “only entry” is true only when restricted to those two PAS-23 entries.
- **A3 — PASS.** The audit compares raw JSONL line bytes and decoded fields. Exact output: `ledger: 11 note-only CLG-20 -> CLG-33 substitutions; row order and every other byte identical; T-L in all 11`. Changed ledger lines: **138,575,580,585,590,595,600,605,610,615,755**. Every old note explicitly names `CLG-20 tx_validity_strict_before/1`.
- **A4 — PASS for current rule citations.** A complete tracked HEAD sweep resolves PAS-23 → I-P, PAS-30 → D-P, CLG-20 → RL, CLG-32 → I-L, CLG-33 → T-L. Old-number provenance, collision summaries and the expressly preserved draft tails/ranges are not current rule citations. New CU-128 references at `LIMITATIONS.md:94` and `VERIFICATION.md:75` mean T-L/CLG-33. No dangling current citation found.
- **A5 — PASS.** All 18 colliding headings, their titles, preceding lane provenance and the notes' current line numbers match:

| Number | Complete lane/heading-line list | Controller note |
|---|---|---|
| PAS-22 | VP:558; RP:691; M-P:974 | pascard.md:1018 |
| CBL-31 | VC:409; I-C:533; T-C:594; M-C:648; S-C:704; D-S:746 | cabol.md:781 |
| ABA-25 | VA:450; D-A:603; T-A:667; M-A:717 | adabasic.md:761 |
| KRD-20 | VK:382; D-K:612; T-K:683 | karda.md:712 |
| KRD-21 | I-K:554; M-K:733 | karda.md:777 |

## Item B checks

- **B1 — PASS.** Read the pinned MuesliSwap `dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs:237,384`: both conjuncts apply `after` to the license deadline and validity range. Read the supplied Plutus checkout's `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:431`: `after h (Interval _ t) = upperBound h > t`. Its closed `upperBound` (:305), bound ordering (:263) and open-bound predecessor (:178) establish **effective end < deadline**, not validity starting after expiry. The corrected direction is right.
- **B2 — PARTIAL; finding F1.** All named forms were probed using the supplied binaries. Full exact commands, exit codes and output are saved in [compiler-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/renumber-probes/compiler-results.json) and [eval-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/renumber-probes/eval-results.json).
  - PasCard `parse`, `check`, `compile` each exit **0** for `EndsBefore` and `EndsAtOrBefore`, with literal and datum operands; compile stdout is exactly `stamp=[RESIDUAL-SC] ok`. `pluc --timeout 10` confirms strict/inclusive boundary discrimination below. Open upper 5000 has effective end 4999; open upper 5001 has effective end 5000. Both infinite upper tags reject. This agrees with PAS-10/PAS-16 amendments (`pascard.md:899-949`) and `test/pascard/test_tp_validity_upper.ml:189-258`.
  - `StartsAfter` parses in a standalone guard, but check/compile refuse that combination with **PASC-P5-E022**, `unsupported teaching lowering: this checked require combination has no correct residual lowerer`. The authentic FC06 source copied to `StartsAfter-fc06.pascard` parses/checks/compiles exit **0**. Its Refund arm evaluates lower 4999/5000/5001 as reject/reject/accept at deadline 5000. It is the strict lower fence, as the new bullet says.
  - Locked CardaLog `check` and `compile` refuse `tx_validity_strict_before(Deadline)` with **CLOG-E3008**, ``unknown relation `tx_validity_strict_before/1` ``; bare `<` gets **CLOG-LC2-E-PARSE**, ``invalid character `<`: expected the `<=` comparison operator``. The inclusive form checks/compiles exit **0**. CLG-33 accurately records the typed checked relation (:789-799), rather than promising generic CLI lowering: direct typed examples also refuse the CLI's bounded-auth shape.
  - **Counterexample:** `cardalog-locked-reversed-strict.clog:19-20` uses `tx_validity_end(TxInfo, End), Deadline > End`. Commands `"$BIN/cardalog" check "$PROBES/cardalog-locked-reversed-strict.clog"` and `"$BIN/cardalog" compile "$PROBES/cardalog-locked-reversed-strict.clog" -o "$PROBES/cardalog-locked-reversed-strict.uplc"` both exit **0**; check emits `"route":"locked-surface"`; compile stdout is exactly `stamp=[RESIDUAL-SC] ok`. `5000 > End` also checks/compiles/evaluates correctly. Thus acceptance is not confined to the inclusive spelling.

At deadline 5000, `pluc --timeout 10 FILE --arg TERM` on concrete V3 Data arguments gives:

| Compiled predicate | Closed end 4999 / 5000 / 5001 | Open end 5000 / 5001 | +∞ |
|---|---|---|---|
| PasCard EndsBefore | accept / reject / reject | accept / reject | reject |
| PasCard EndsAtOrBefore | accept / accept / reject | accept / accept | reject |
| CardaLog Deadline > End | accept / reject / reject | accept / reject | reject |
| CardaLog End <= Deadline | accept / accept / reject | accept / accept | reject |

Acceptance output is exactly `(program 1.1.0 (con unit ()))`, exit **0**. Rejection is exit **1**, `Evaluation error: Encountered error term`; the reversed CardaLog residual reports `cardalog-locked-reversed-strict.uplc:379:68`. Saved `.arg` files and evaluation logs contain the full terms and outputs.

- **B3 — PASS on scope/provenance.** Audit output: `CU-128: only LIMITATIONS lines 31/94 replaced and RC N-3 provenance appended; artifacts unchanged`. The unit's ledger rows, CABOL/Karda bullets and all other unit bytes are unchanged. `VERIFICATION.md:73-75` accurately cites w7-r1 F1/O-2 and w7-r2 O-2 residual (:185-187); its stated probe successes/refusals reproduce. It should record F1's additional successful spelling when revised.
- **C — PASS.** `git diff a23de4e2f..HEAD -- test/family/locked_fc01/` produces no output. No locked fixture changed.

## findings

**F1 — medium, required: false CardaLog capability limitation (`CU-128/LIMITATIONS.md:94`).** “only the inclusive … is accepted” and “even a ground deadline would have no exact spelling” are contradicted by accepted, compiled and evaluated `Deadline > End`. The real unit blocker, deriving its license deadline, remains.

1. Replace the final sentence of the CardaLog bullet (starting “The strict upper fence is CLG-33”) with:

   > CLG-33 records the typed relation `tx_validity_strict_before(Deadline)`. The locked-surface `cardalog check` refuses that relation (CLOG-E3008, unknown relation) and bare `<` (CLOG-LC2-E-PARSE), but `tx_validity_end(TxInfo, End), Deadline > End` checks and compiles and preserves the strict upper fence when both operands are ground. `End <= Deadline` would instead be one tick fail-open at equality. This unit still cannot derive the deadline, for the reasons above.

2. Append to the RC N-3 provenance bullet in `VERIFICATION.md:75`:

   > The locked spelling `tx_validity_end(TxInfo, End), Deadline > End` checks and compiles; evaluation accepts effective end 4999 and rejects 5000 at deadline 5000. The deadline-derivation gap remains.

No Item A changes required.

## what you did not check

No dune, lake, build, full suites, commit or worktree correction. No qualification of unchanged corpus artifacts or live-chain execution. Probes use constructed Plutus V3 Data through real compiled residuals and pluc; I did not establish how the supplied binaries were built. Typed CardaLog relation semantics were read in the register/tests, not re-executed through the internal reference API. Only this dossier was written in the worktree; probes and evidence stay in the authorized scratch directory.

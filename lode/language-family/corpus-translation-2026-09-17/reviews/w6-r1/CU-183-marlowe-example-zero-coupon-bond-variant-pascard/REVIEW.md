# REVIEW — CU-183-marlowe-example-zero-coupon-bond-variant × pascard (W6 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; route accepts — exit 0 parsed-clean, reproduced below)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.pascard` (sha256 `41f23a73201430c417fb9f256970c6e449ae6391319a407f17fdc55cf37a5aa4`, verified this session)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), Kimi allowance exhausted; date 2026-09-30; W6 review round 1 (campaign plan T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md treated as controller-assembled claims and audited, credited as proof for nothing.

## Six rubric classes

### 1. Fidelity — PASS

Source of record read in full (203 lines, `marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`); the on-chain subject is the `Initialize.source` when-tree (yaml:36–87), correctly selected per PAS-20 and the ask's W6 model-translation instruction.

Every policy-bearing element traced:

| Source (yaml lines) | Artifact | Status |
|---|---|---|
| Outer When: LenderRoleToken deposits 50000000 into LenderRoleToken (38–45) | `LenderDeposit` = Constr 0 arm; `SignedBy(Datum.lender)` + `ValuePaidToAtLeast(Datum.borrower, Datum.loanAmount)` (.pascard:138–142) | translated (recorded substitutions) |
| Pay 50000000 lender→borrower role party (47–55) | same arm's ValuePaidToAtLeast on borrower | translated; at-least widening recorded |
| Inner When: BorrowerRoleToken deposits add(50000000,3000000) (56–68) | `BorrowerRepay` = Constr 1 arm, when-tree arm order preserved (PAS-18) (.pascard:135,143) | translated; add folded, no arithmetic (PAS-15(11)) recorded |
| Pay 53000000 borrower→lender role party (69–80) | `ValuePaidToAtLeast(Datum.lender, Datum.repaymentDue)` (.pascard:145) | translated |
| `timeout relative: 240`, `timeout_continuation: close` at BOTH fences (82–84 inner, 85–87 outer, same 240 s) | no time guard rendered; no Close arm | **recorded**, twice (header + LIMITATIONS pascard §): no upper-bound Validity predicate evidenced (CU-139 notLapsed precedent; StartsAtOrAfter/StartsAfter would invert the fence), and a relative fence has no source-fixed deadline to carry — the driver resolves it at creation wall-clock (CLI Types.hs:672–679, verified below). Fail-open-in-time disclosed; the row's tested pre-fence ShouldFail close (yaml:162–170), Sleep 240 (yaml:175) and post-fence 2 ADA refund close (yaml:177–186) all named as unenforceable |
| Role-token parties / role-payout settlement / account bookkeeping / merkleization | datum PaymentKeyHash fields + direct key payment | recorded as incommensurable trust-model substitution (PAS-21(3)) and settlement widening (PAS-12), with a three-dimension net-acceptance statement (header, "neither weaker nor stronger" per PAS-19) |
| Driver operations (CreateWallet/Mint/Prepare/AutoRun/CheckBalance/Withdraw/ShouldFail/Sleep) | not translated | recorded as harness effects (PAS-15(14)) |

The sequencing gap (source nests the repay arm inside the deposit continuation; artifact arms are order-free) is covered by the recorded "Marlowe state machinery — the datum-carried contract/state hash … not translated; this datum record is a campaign stand-in ABI, not the Marlowe datum" entry: the continuation hash is exactly what encodes arm sequencing in Marlowe. No silent simplification found. The source-semantics claims the recording leans on were verified in the pinned repo (see checks): deposit match is EQUAL (Semantics.hs:684–694, `amount == evalValue env state val`), When arm appliable only while `endTime < timeout` with the timeout continuation at `timeout <= startTime` (Semantics.hs:620–630), pay leg `paidAmount = min balance amountToPay` with `ReducePartialPay` (Semantics.hs:599–616).

Deviation from sibling CU-169 (deadline datum fields dropped; 5-field datum) is source-forced — the variant's fences are `relative: 240`, so unlike CU-169's absolute timeouts no deadline literal exists — and is recorded in header and LIMITATIONS with the CU-142 no-zero-consumption-fields precedent (verified: CU-142 `.pascard:81ff` drops GameParam for exactly that reason).

### 2. Surface legality — PASS (A6 confirmed)

The code section (`.pascard:125–149`) uses only route-register forms, each anchored:

- `program X;` / `params Context` / `purpose spending` / declarations / `begin … end.` — exactly PAS-17 shell 2 (params-before-purpose, no era clause; accepted-pilot shape CU-019/029/041/112; CU-112 `VestingParams record` verified at `.pascard:48–51`).
- `type ZeroCouponBondDatum record … end;` with field types `PaymentKeyHash`/`Integer` only — PAS-04 (FC01-claim:3–6, FC05:7–12).
- `type ZeroCouponBondAction = (LenderDeposit, BorrowerRepay);` — PAS-04 enum (FC05:13, FC06:14).
- `case Context.Redeemer of` with bare-constructor branches, non-final `end;` / final bare `end` / case bare `end` / program `end.` — PAS-06, punctuation exact vs FC05:15–27.
- `require Context.Tx.SignedBy(Datum.lender);` — PAS-05/PAS-08 (FC01-claim:8, FC05:17).
- `require Context.Tx.ValuePaidToAtLeast(Datum.borrower, Datum.loanAmount);` — PAS-12 (FC05:19).
- final bare `accept`, no semicolon — PAS-07 (FC05:20).

No `uses`/`plutus v3`/`const`/`var`, no arithmetic, no `reject`, no if/loops, no cross-language forms; file is pure ASCII, one `program`, role-appropriate single file. The clean parse is the expected route-register outcome (style-guide parse-gate note), not old-register abuse: A3 judged by sanction above.

### 3. Idiomaticity — PASS

The body reads as the FC05-vault canonical idiom applied to a two-arm deposit contract, matching the accepted corpus convention (CU-139 `.pascard:48–58` verified same shape; CU-017 dispatch at `.pascard:43`). Naming per PAS-14: PascalCase program derived from the unit slug, PascalCase types, lowercase fields, bare labels. Two non-blocking prose nits recorded for the ledger (no code change requested):

1. Header cites the driver as `zero-coupon-bond-delayed-timeout .yaml:1-204`; the file is 203 lines (`wc -l` = 203). Off-by-one in a whole-file span only — every policy-bearing line citation (9–17, 21–27, 35–87, 38–45, 47–55, 62–63, 70–80, 82–87, 162–170, 175, 177–186) was checked against the line-numbered read and is exact.
2. Header wording "folded to the repaymentDue literal 53000000" — `repaymentDue` is a datum field; no literal appears in code. The intended meaning (the source's `add(50000000, 3000000)` carried as one pre-folded value) is clear and identically worded in sibling CU-169. Not an overstatement: the no-arithmetic gap is accurately recorded.

### 4. Honesty — PASS

Every testable claim in SOURCE.md (pascard section), LIMITATIONS.md (pascard section) and the artifact header was audited; none failed:

- Both sha256s re-verified independently (commands below).
- All five pinned-repo citations verified line-accurate in-session: Semantics.hs:684–694 (EQUAL deposit), :620–630 (When fence/timeout continuation), :599–616 (`min balance amountToPay`, `ReducePartialPay`), Safety/Transaction.hs:167–175 (`findRole`/`roles = … P.singleton rolesCurrency 1` over txInputs), :147–156 (role payout at `payoutAddress` with `(rolesCurrency, role)` datum), CLI Types.hs:672–679 (`someTimeoutToMilliseconds (RelativeTimeout seconds) = … addUTCTime seconds <$> getCurrentTime`).
- All precedent cites verified real: CU-139 notLapsed upper-bound gap (`.pascard:23,26`), CU-139 `paying` declared-but-unread (`.pascard:50` declared, only `Datum.expecting` read at `:58`), CU-142 GameParam zero-consumption drop (`.pascard:81ff`), CU-112 datum-record arrangement (`.pascard:48–51`), CU-017 dispatch (`.pascard:43`).
- LIMITATIONS pascard items cross-checked one-for-one against the header — every limitation is header-carried as SOURCE.md claims; no gap I found independently is missing from the record; the empty-input close is correctly characterized as Marlowe's no-input reduction, not an input constructor (Semantics.hs:620–630), honestly explaining the absence of a Close arm.
- VERIFICATION.md's parse data is genuine: reproduced exactly (below).
- `reviewer: queued` in the header is correct for a first-round artifact (fill-only-after-ACCEPT per PAS-21(1)); the lane's "parse gate not run by this lane; controller verifies" disclosure matches VERIFICATION.md's snapshot-run provenance.

### 5. License/provenance — PASS

Header block (`.pascard:2–13`) carries all A1 fields and each verifies: unit-id `CU-183-marlowe-example-zero-coupon-bond-variant`, corpus-row `CC-0183`, repo `marlowe-lang/marlowe-cardano`, pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path matches the corpus source of record, source-sha256 `0c35e640…dec1f` (verified), license `Apache-2.0` (matches corpus row; no GPL/AGPL hygiene issue), `purpose: spending`, base-commit `2c2700dcc…` (matches ask; exists in history), date `2026-09-30`, lane `wave-cu-0183-pascard` (PAS-21(2) form — the style-guide-conforming shape; sibling CU-169's `w6-cu-169-pascard` is the deviant, not this one), reviewer `queued` (correct, first round).

### 6. Parse evidence — PASS

VERIFICATION.md records exit 0 / `parsed-clean` / first diagnostic `name: MarloweExampleZeroCouponBondVariant`. Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse .../CU-183-marlowe-example-zero-coupon-bond-variant.pascard
name: MarloweExampleZeroCouponBondVariant
params: [Context]
body: [case]
EXIT=0
```

Matches exactly. A6: every locked-surface form is authority-sanctioned (§2) and there is no parse failure to reproduce — the successful parse was reproduced and logged. a6_confirmed = true; since the route accepts, plain ACCEPT (not accepted-pending-route).

## Checks run (all this session, from the cabol root unless noted)

1. `shasum -a 256` artifact → `41f23a73201430c417fb9f256970c6e449ae6391319a407f17fdc55cf37a5aa4` (matches ask).
2. `shasum -a 256` corpus source yaml → `0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f` (matches ask).
3. Full read of the source yaml (203 lines) with per-line citation checks.
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, first line `name: MarloweExampleZeroCouponBondVariant` (no build run; binary already present).
5. Reads in the pinned corpus copy (read-only, nothing executed): `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs:595–704`, `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs:140–179`, `marlowe-cli/src/Language/Marlowe/CLI/Types.hs:665–684`.
6. Precedent greps/reads: CU-139, CU-142, CU-169, CU-112, CU-017 pascard artifacts.
7. `ls` unit directory — exactly 5 language artifacts + SOURCE.md/LIMITATIONS.md/VERIFICATION.md, no strays.
8. `git rev-parse HEAD` → `f5799d8e66f2f4001cc145509a53d3a6d14e7b97` (working tree of branch `integration/corpus-idiomatic-translation-20260917`; base pin `2c2700dcc` confirmed present in history). Parse reproduction therefore ran at this working tree, as the controller's snapshot run did — recorded for provenance.
9. Non-ASCII scan of the artifact — none; 149 lines.

## What I did NOT check

- The unit's other four language artifacts (cabol/abas/karda/clog) and their VERIFICATION.md rows — out of scope for this pascard review. The cross-language datum-shape divergence the companions flag (cardalog/cabol carry deadline or state fields; pascard declares none) is a controller per-unit reconciliation item already recorded in LIMITATIONS.md, not a pascard defect.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read, not touched; SOURCE.md's "5/5 provenance_ok" controller claim about all five lanes is credited only for the pascard lane, which I verified myself.
- Whether same-wave siblings CU-169/CU-175 pass their reviews (both pending in this round); CU-169 was used only as same-wave context, never as accepted precedent.
- Corpus execution: nothing in the corpus root was executed; no dune/make builds were run; no other route (cabol/adabasic/karda/cardalog) was run.
- Marlowe's Isabelle/Plutus-compiled on-chain form — fidelity was judged, per the ask, against the pinned Marlowe V1 semantics the artifact cites (Semantics.hs at the row pin) and the declared subject selection, not against a direct Plutus-port expectation.

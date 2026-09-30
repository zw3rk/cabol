# VERDICT: ACCEPT — CU-174-marlowe-example-escrow-with-collateral × pascard (W6 review round 1)

- **unit_id:** `CU-174-marlowe-example-escrow-with-collateral`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.pascard` (190 lines, pure ASCII — non-ASCII sweep 0 hits)
- **artifact sha256 (recomputed by me):** `8d05bcef941c18837e949011935cfd06f5f588c1e3ea238a63e5d1b357f844b1` — matches the ask's pin exactly.
- **verdict:** `ACCEPT` — zero blocking findings in all six rubric classes. Coverage to record:
  **`accepted`** (parse clean — exit 0 reproduced; the route accepts, so `accepted-pending-route`
  does not apply; same disposition as the accepted sibling CU-170 pascard, w6-r1).
- **a6_confirmed:** `true` — limb (a): every form the artifact uses is authority-sanctioned
  (form-by-form table in §2, each cited to a register precedent and a PAS rule). Limb (b) is
  vacuous-satisfied: there is no parse failure to reproduce — the gate exits 0 both in
  VERIFICATION.md's recorded run (:20-23) and in my independent reproduction (§6, exact match
  on exit code and first diagnostic line).
- **blocking findings:** 0
- **non-blocking observations routed to the controller:** 3 (O-1..O-3 in §7 — record-completeness
  and wording items; none is an artifact correction).
- **revise rounds consumed:** 0 of 2.

## Reviewer identity

- Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  `max` — review provider per the user's 2026-09-28 fourth substitution after the Kimi
  allowance was exhausted (CLAUDE.md); date 2026-09-30. Every command below was run in this
  session.
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` —
  carried from the artifact header (:10), SOURCE.md (:11), VERIFICATION.md (:4); consistent.
- W6 review round 1 (campaign plan T-21; corpus row CC-0174, Marlowe example — Escrow with
  collateral, category Escrow, license Apache-2.0, model-translation track per the ask).
  Rubric: REVIEW-RUBRIC.md (verdict rules :44-56 re-read this session).
- I am not the author lane (`wave-cu-0174-pascard`, artifact :12) and have seen no translator
  self-report; SOURCE.md/LIMITATIONS.md claims were audited against reality and credited as
  proof only where I re-verified them myself (bias control, plan §9).

## 1. Class 1 — Fidelity (blocking): PASS

Source of record read in full (328 lines) and hash-verified (§5). The row is a marlowe-cli
test-driver script; per the ask's W6 rule the fidelity target is the Marlowe contract inlined
in the Initialize source block (yaml:38-149) under the pinned Marlowe V1 semantics, judged
against the unit's declared PAS-20 subject selection. Full trace:

- **Subject selection (PAS-20):** driver operations (CreateWallet/Mint/Prepare/AutoRun/
  CheckBalance/Withdraw, yaml:3-326) are harness effects with no on-chain form; the on-chain
  policy is the escrow-with-collateral When-tree. Disclosed in the header (:18-28) with the
  dropped alternative named — the strongest-on-chain-policy reading, consistent with the
  accepted sibling CU-170 header.
- **All seven source inputs rendered, none dropped or reordered (PAS-18):** the three deposits
  (yaml:40-49, :51-59, :62-70) and four singleton-bounded choices (yaml:73-81, :82-90,
  :102-110, :111-118) map one-to-one onto the declared enum
  `(DepositSellerCollateral, DepositBuyerCollateral, DepositPurchasePrice, EverythingIsAlright,
  ReportProblem, ConfirmProblem, DisputeProblem)` (:154) in exact flat source-appearance order.
- **Deposit-party → signer arms verified:** source parties Seller/Buyer/Buyer (yaml:41-42,
  :52-53, :63-64) → `SignedBy(Datum.seller)`/:158, `SignedBy(Datum.buyer)`/:162, :166.
  Role-token→signature relocation is the disclosed PAS-21(3) trust-model change; no key
  literals invented (datum fields only, source fixes no keys — wallets created at test time,
  yaml:7-21).
- **Choice owners and numbers verified:** EverythingIsAlright buyer 0 (yaml:74-80),
  ReportProblem buyer 1 (yaml:83-89), ConfirmProblem seller 1 (yaml:103-109), DisputeProblem
  seller 0 (yaml:112-118) — all four recorded in the header (:51-53); the four choice names
  are pairwise distinct with a single owner each (unlike plain-escrow CU-170, which needed
  disambiguation), so the constructor fixes `(input, chosen number)` with no payload channel —
  sound per PAS-13 and the IDeposit/IChoice matching I read at Semantics.hs:684-696
  (`choId1 == choId2 && inBounds choice bounds`).
- **Signer per choice arm matches the source owner:** buyer/buyer/seller/seller
  (:170, :175, :180, :185) ✓.
- **Payout floors verified against the pinned Marlowe semantics** (Semantics.hs read at the
  row pin; Close refunds accounts to their owners, giveMoney :577-583 Party-payee external /
  Account-payee internal, Pay :600-612 `paidAmount = min balance amountToPay`):
  - EverythingIsAlright → close (yaml:81): Seller account holds 60M (price 50M + collateral
    10M) → `ValuePaidToAtLeast(Datum.seller, price)` :171 is a true recipient-level floor.
  - ReportProblem → internal pay 50M Seller-account→Buyer-account (yaml:91-99): every
    continuation (Confirm close 60M / Dispute 50M after the 10M leg / timeout close 60M)
    leaves the buyer ≥ price → :176 is a true floor.
  - ConfirmProblem → close (yaml:110): Buyer account 60M → :181 true floor.
  - DisputeProblem → two external party-pays 10M+10M to the mediator (yaml:120-128,
    :130-138): sum 20000000 = `collateralForfeit` :148/:186, both legs fully fundable at that
    state (Seller account exactly 10M; Buyer 60M), one recipient-level bound covering both
    legs — faithful. The spelled-out sum is the disclosed PAS-15(11) workaround (no arithmetic
    operator on this surface).
  - `AtLeast` never tightened to equality (PAS-12) ✓; only headline floors demanded, with the
    collateral refunds at the closes expressly not demanded (:103-105, LIMITATIONS :28) — a
    disclosed under-approximation, the same posture the sibling review adjudicated as
    PAS-19(a) expressible-subset faithful.
- **All five timeout fences dropped with full disclosure:** 1929587625000 (yaml:148),
  1961123625000 (:146), 1992659625000 (:144), 2024195625000 (:142), 2055731625000 (:140),
  each with its line in the header (:107-114) and LIMITATIONS (:22). I verified the direction
  argument myself at the pin: Semantics.hs:620-627 — a When arm is applicable only while
  `endTime < timeout` (an upper bound over the whole validity range), and the surface
  evidences only lower-bound views (`Starts*`, PAS-10), so a lower-bound require would not
  express the fence — same accepted reasoning as CU-139's notLapsed drop (CU-139 LIMITATIONS
  pascard section, first bullet). Fail-open in time, disclosed; not silenced.
- **State threading absent, disclosed:** no state discriminator or continuation-datum form
  (PAS-15(3)/PAS-12), arms fireable in any order/repeatedly/without prior deposit — CU-142
  state-machine precedent; deposit amounts fail-open (no value-received-by-script accessor,
  PAS-12 bars output scans) — all in the header (:115-119) and LIMITATIONS (:22-23).
- **Payout-timing deviation disclosed:** close payouts through the Marlowe payout validator
  and the driver Withdraws (yaml:306, :318) untranslated (single program, PAS-01; CU-092
  one-validator-per-file precedent verified at CU-092 `.pascard:21` "A spending purpose would
  be a second program"); the at-least payments are demanded in the input-applying tx —
  recorded as making each paying arm stronger on that tx shape (:137-141, LIMITATIONS :24).
- **Constants faithful:** price 50000000 (yaml:65, :91), collateral deposits 10000000
  (yaml:43, :54) with the amount appearing in no guard — disclosed; ADA token identity
  (empty symbol/name, yaml:44-46) implicit, disclosed (:76-78).
- **Net-acceptance relation stated and accurate** (header :130-141): deposit arms strictly
  weaker; choice arms keep owner + headline floor, weaker in time and state, stronger on the
  payout-timing tx shape; "neither weaker nor stronger in general" — each direction checked
  above and confirmed.

No policy-bearing literal, branch, operator, or state transition of the pinned contract is
missing, altered, or inverted without a limitations record.

## 2. Class 2 — Surface legality (blocking): PASS

Route-register artifact (PAS-17 shell 2); parsing clean is the expected outcome per the
style-guide parse-gate note (pascard.md:382-384), so clean parse is not old-register
suspicion — every form re-checked against sanction:

| Artifact form (line) | Sanction |
|---|---|
| `program MarloweExampleEscrowWithCollateral;` (:144) | PAS-01/14; FC00:1; name = unit slug, matches VERIFICATION diagnostic |
| `(** … *)` provenance header (:1-142) | PAS-02 (FC06 form; A1 fields complete, §5) |
| `params Context` (:145) | PAS-17 shell 2 (CU-112:45) |
| `purpose spending` (:146) | PAS-03; shell 2 DO CU-019:39 (via CU-142 LIMITATIONS:42 quote), CU-205:73 |
| `const price: Integer = 50000000;` (:147), `const collateralForfeit: Integer = 20000000;` (:148) | PAS-14 typed lowercase const; shell 2 CU-019/CU-205; Integer const CU-205:77 (`minAda`) |
| `type EscrowWithCollateralDatum record … end;` (:149-153) | PAS-04; FC01 claim:3-6; CU-112:46-49 |
| `type EscrowWithCollateralInput = (…7 ctors…);` (:154) | PAS-04; FC05:13; CU-005/CU-142:127 |
| `case Context.Redeemer of` bare-label branches (:156-189) | PAS-06; FC05:15-26 — punctuation exact: six non-final `end;`, final bare `end` (:188), case `end` (:189), program `end.` (:190) |
| `require Context.Tx.SignedBy(Datum.seller);` (:158 etc.) | PAS-05 route register / PAS-08; FC01:8 |
| `require Context.Tx.ValuePaidToAtLeast(Datum.seller, price);` (:171 etc.) | PAS-12; FC05:19 with const argument CU-205:86 |
| bare `accept`, no semicolon, per branch | PAS-07; FC01:9-10, FC05:20 |
| implicit `Datum.` binding, no `var`/`as` | PAS-05 route register; FC01:8; CU-112 (accepted shell-2 precedent the header cites) |

No invented syntax, no dossier-only forms (no `unit/interface/implementation`, no
`data variant`, no `reject`, no `if/then`, no loops, no `and/or`, no arithmetic, no era
clause, no `uses`), no cross-language leakage, no embedded UPLC (A7 ✓). All three datum
fields are consumed (:158, :162, :166, :171, :176, :181, :186) — no dead fields.

## 3. Class 3 — Idiomaticity (quality): PASS, no findings

Reads like FC05 vault (same case-dispatch skeleton, one require per line, bare accept); naming
per PAS-14 (PascalCase program/types/constructors, lowercase fields/consts); header strategy
prose in the FC06 style; clause order identical to accepted CU-205. Lane id
`wave-cu-0174-pascard` matches the W6 sibling majority (CU-170/171/172 use
`wave-cu-0NNN-pascard`; CU-169's `w6-cu-169-pascard` is the wave's outlier, not this
artifact). The artifact deviates from no accepted precedent; where it makes a judgment call
(headline floors only, spelled-out sum) it follows CU-205/CU-139/CU-142/CU-170 practice with
the reasoning recorded.

## 4. Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md (pascard sections) audited:

- "Source hash verified … equals 4d704e58...809fe" (LIMITATIONS :30) — true; my own
  `shasum -a 256` on the pinned yaml returns `4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe`.
- Every yaml line citation in the header re-checked against the source read: :5-21, :7-9,
  :13-15, :19-21, :23, :25-32, :38-149, :40-49, :43, :44-46, :47-48, :51-59, :54, :58-59,
  :62-70, :65, :66-67, :73-81, :82-90, :91, :91-99, :102-110, :111-118, :120, :120-128,
  :130, :130-138, :140, :142, :144, :146, :148, :155-326, :175, :202, :229, :306, :318 — all
  accurate (amounts, roles, choice owners/numbers, timeouts, comments).
- All four Semantics.hs ranges line-verified at the pin by grep:
  `When _ timeout cont` :620 / `endTime < timeout` :623 / `timeout <= startTime` :627
  (= "620-628" claim); `amountToPay` :600 / `paidAmount = min balance amountToPay` :607 /
  `ReducePartialPay` :612 (= "599-612"); `giveMoney` :577 with `Party _ -> accounts` :579 /
  `Account accId -> addMoneyToAccount` :580 (= "576-583"); `applyAction … IDeposit` :684 /
  `IChoice` :695 (= "683-696", EQUAL-amount and bounds matching exactly as narrated).
- Precedent claims: CU-205 minAda const form (:77, :86) ✓ read; CU-112 implicit-Datum shell 2
  (:44-56) ✓ read; CU-142 datum carries only its consumed field (`secret_hash`,
  .pascard:125-126) and its GameParam is recorded not-relocated (cardalog LIMITATIONS :89) —
  the "no-zero-consumption-fields rule" citation is accurate; CU-139 notLapsed upper-bound
  drop ✓ read; CU-092 one-program rationale (.pascard:21) ✓ read. All are units outside W6,
  i.e. accepted precedent per the ask.
- The LIMITATIONS pascard bullets (fences fail-open, no state threading, deposit amounts
  fail-open, payout-timing deviation, seven-constructor artifact-side ABI, trust-model
  change, spelled-out sum, headline floors only) each match the artifact and the source —
  no overstatement, no missing gap, no fabricated data.
- VERIFICATION.md pascard data matches my independent reproduction exactly (§6) — not fake.
- Honest lane-uncertainty disclosures: parse gate not run by the lane (controller's job),
  CU-170 consulted but named "not accepted precedent", the "a reviewer could prefer
  demanding the collateral refunds" alternative named rather than hidden.

## 5. Class 5 — License/provenance (blocking): PASS

Header block (:1-13) carries all A1 fields: unit-id, corpus-row CC-0174, repo
`marlowe-lang/marlowe-cardano`, pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path
`marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml`, source-sha256
`4d704e…809fe` (re-verified by me), license Apache-2.0 (matches the corpus row; permissive —
no GPL/AGPL hygiene issue, A8), purpose spending (A9 — matches SOURCE.md :26 and the row's
Marlowe spending-validator subject), base commit `2c2700dcc4b…`, date 2026-09-30, lane
`wave-cu-0174-pascard`, reviewer `queued` — correct for a round-1 artifact not yet through an
earlier review round (the ask's rule; contrast CU-170's parenthesised pending-review form).
SOURCE.md pascard section (:23-27) states path and purpose consistently.

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (:20-23) records exit 0 / parsed-clean / first diagnostic
`name: MarloweExampleEscrowWithCollateral`. Reproduced by me, exact command from the ask,
run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.pascard
name: MarloweExampleEscrowWithCollateral
params: [Context]
body: [case]
EXIT=0
```

Exit code and first diagnostic line match the record. A5 recorded; A6 limbs confirmed
(§ header above). The mechanical-state law line in VERIFICATION.md (:5-8) correctly
distinguishes parsed-clean from parse-rejected-route-prelock, and this artifact is on the
parsed-clean side.

## 7. Non-blocking observations (routed to the controller; no artifact correction required)

- **O-1 (record completeness):** LIMITATIONS.md's pascard section (:20-30) carries no
  PAS-19 net-acceptance-relation line or pointer (accepted precedents: CU-139 carries the
  sentence, CU-205 carries "strictly weaker (stated in header, PAS-19)"), and it omits the
  driver-operations/role-token-mint and ADA-token-identity bullets that the accepted sibling
  CU-170's section carries. The substance is fully present in the artifact header
  (:76-78, :119-128, :130-141). Same adjudication as sibling CU-170 r1 (its §7): header-carried
  substance suffices; a one-line LIMITATIONS pointer would complete the record.
- **O-2 (header wording):** the ReportProblem bullet says "the internal pay Seller-account ->
  Buyer-account yaml:91-99, then close" (:97-98) — the continuation immediately after that pay
  is When#5 (yaml:101-118), not close; When#5's two arms are rendered as their own
  constructors (ConfirmProblem/DisputeProblem) and the DisputeProblem bullet narrates both
  party payments, so no policy is hidden — compression only, and the floor claim is true in
  every When#5 exit (verified §1).
- **O-3 (record precision):** the timeout-close tx class — zero-input closes at/after each
  fence (source-accepting txs that trigger the five `timeout_continuation: close` refunds and
  bind no constructor) — is rejected by the artifact's seven-constructor ABI, and no single
  sentence states that direction. Substantively covered: the net-relation claim is scoped "on
  the artifact's redeemer ABI" (:130-131) and the input-ABI disclosure explains the redeemer
  is Marlowe's dynamic input list (:44-49). Mirrors sibling CU-170 r1 O-1 verbatim in kind.

## 8. Checks run this session

1. `shasum -a 256` on the artifact and the pinned corpus yaml — both match the ask's pins
   (artifact `8d05bcef…44b1`, source `4d704e58…809fe`).
2. Full reads: artifact (190 lines; non-ASCII sweep `LC_ALL=C grep -c $'[\x80-\xff]'` → 0),
   source yaml (328 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/pascard.md, locked fixture family_vesting_claim.pascard, FC01 claim.pascard,
   FC05 vault.pascard.
3. Semantics.hs citation ranges line-grepped at the pinned repo copy (results in §4).
4. Precedent reads/greps: CU-205 (:72-91), CU-112 (:44-56 + header), CU-142 (program :122-138
   + LIMITATIONS), CU-139 (artifact + LIMITATIONS pascard), CU-092 (:21), CU-170 sibling
   (header :1-60 + LIMITATIONS pascard section).
5. Parse gate reproduction (§6, exact ask command) — exit 0, diagnostic match.
6. Lane-id convention census: pilot `pilot-cu-00NN-pascard` (CU-019/041/112), W1-W5
   `wN-cu-0NNN-pascard` (CU-150/154/164/142/205), W6 `wave-cu-0NNN-pascard` (CU-170/171/172)
   vs `w6-cu-169-pascard` (CU-169).
7. Net-relation convention census in LIMITATIONS: CU-139 (sentence), CU-205 (pointer),
   CU-170 (none; accepted with header substance).
8. W6 sibling review dossier read for wave-consistent adjudication only (CU-170 pascard
   REVIEW.md §6-§7); my verdict was formed from the artifact, source, authorities and rubric.

## 9. Not checked (stated honestly)

- The unit's other four language artifacts (.cabol/.abas/.karda/.clog) and the cabol/adabasic/
  karda/cardalog sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md — separate per-language
  reviews; e.g. SOURCE.md's Scripts.hs:9-10 claim (cabol section) was not verified.
- Campaign ledgers (units.jsonl / coverage.jsonl / review-log.jsonl / campaign.lock.json /
  STATUS.md) were not located in my search path and not read; not needed for this verdict,
  and untouched regardless (hard law).
- No corpus code was executed (read-only law); no builds (`dune build`/`make`) were run; the
  only binary executed was the ask-named parse gate.
- Route behavior at commits other than the base pin was not probed; no re-derivation of
  Marlowe semantics beyond the cited Semantics.hs ranges (each verified) was attempted.

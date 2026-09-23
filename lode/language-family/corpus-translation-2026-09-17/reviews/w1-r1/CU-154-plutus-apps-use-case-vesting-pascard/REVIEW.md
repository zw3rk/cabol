# Senior review — CU-154-plutus-apps-use-case-vesting × pascard (W1 r1)

**VERDICT: REVISE** — one blocking class-1/class-3 posture finding (fail-open on
the security-critical value leg of a timelock contract; PAS-19 requires fail-closed,
which this surface CAN spell via sanctioned time gates, as the siblings and the
pascard vesting precedents did). Exact corrections in §3. Classes 2/4/5/6 are clean.
Honesty is intact (the fail-open direction is disclosed, never claimed fail-closed),
so this is REVISE, not REJECT.

- **a6_confirmed: true** — every surface form the artifact uses is authority-sanctioned
  (route register, judged by sanction per A3, not by route acceptance), and the parse
  result is reproduced and logged. The artifact uses NO locked-register forms and parses
  CLEAN (exit 0), so A6's `accepted-pending-route` path does not arise — this is a plain
  parsed-clean route-register artifact, not a locked-surface-failing one.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author (plan I-6/L-5).
- Bias control (plan §9): the translator's self-report was NOT requested or reconstructed.
  SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited against
  the source, the style authorities, and reproduced commands — none credited as proof.

## Artifact / source of record

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard`
  - sha256 `152428e3e3b2b91ae4fb4ce4079828cb34aed99fd78f26fd355914232dd51083` — **VERIFIED** (matches the ask's expected value).
- Source: `…/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs`
  - sha256 `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` — **VERIFIED** (matches SOURCE.md, the artifact header, and the ask).
- Corpus row CC-0154, category Vesting / timelock, license Apache-2.0 (permissive — A8 satisfied, no GPL/AGPL decision needed).

## Source policy (read in full, Vesting.hs:130-145)

The sole on-chain validator is `validate` (spending; `instance ValidatorTypes Vesting`
with `DatumType = ()`, `RedeemerType = ()`, :79-81; `mkTypedValidatorParam @Vesting`, :153).
Its body is a **conjunction of two legs**:

1. **Value-conservation leg** (:134-140): `valueLockedBy txInfo (ownHash ctx) `Value.geq`
   (remainingFrom vestingTranche1 range + remainingFrom vestingTranche2 range)`, where
   `availableFrom (VestingTranche d v) range = if Interval.from d `Interval.contains` range
   then v else zero` (:109-116) and `remainingFrom t = amount − availableFrom t` (:126-128).
2. **Signer leg** (:145): `txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)`.

Everything below `validate` (vestFundsC/retrieveFundsC/endpoints/Liveness, :173-234) is
off-chain `Contract` monad wallet/PAB code — correctly NOT translated (PAS-15(14)). Subject
selection (`validate`, spending) is unambiguous; the source is single-purpose, so no
dual-purpose swap concern (A9 preserved: header `purpose: spending`, body `purpose spending`).

The artifact translates ONLY leg 2 (`require Context.Tx.SignedBy(Datum.owner);`, artifact:74)
and drops leg 1, recording it as a capability gap. The datum relocation
(VestingParams→VestingParamsDatum, flattened in source order tranche1Date/tranche1Amount/
tranche2Date/tranche2Amount/owner, artifact:66-72) is faithful to the source field order
(VestingParams :93-97 → VestingTranche :84-87).

---

## 1. Per-class scoring

### Class 1 — Fidelity (BLOCKING): one repairable finding (the posture, see §3)

- Value leg dropped, but **recorded** in LIMITATIONS (pascard bullet 1) and the header
  (artifact:14-23) → NOT a silent simplification. Gap citations PAS-15(5)/(11)/(12) are
  accurate (no `valueLockedBy`/own-address projection, no infix arithmetic, no Value ops,
  no `if/then/else`). Verified against the style guide PAS-15 list and the FC00-FC07 set.
- Purpose preserved (spending); datum/redeemer `()`→implicit Datum binding + unconstrained
  redeemer (artifact:41-42) is faithful (source datum/redeemer are unit, :80-81).
- **Finding (blocking, repairable):** the *direction* taken on the dropped leg is fail-OPEN
  (artifact accepts every owner-signed tx, including pre-vest drains). For a timelock/vesting
  contract this inverts the defining security property. PAS-19's ladder requires fail-CLOSED
  here, and this surface can achieve it. Full reasoning + correction in §3.

### Class 2 — Surface legality (BLOCKING): PASS, zero findings

Judged by SANCTION (A3), not by the clean parse (the ask warns a clean parse may hide
old-register forms; here the forms are independently sanctioned):

- Shell = **PAS-17(2)** "params-before-purpose, no era clause": `program N;` / `params Context`
  / `purpose spending` / `type … record … end;` / `begin … end.` (artifact:63-76). Sanctioned;
  matches the pilot-accepted CU-112 (.pascard:45-52) and CU-041 (.pascard:42-50) shells exactly.
  No era clause, no `uses` clause — correct for shell 2 (CU-112/CU-041 also omit them).
- `require Context.Tx.SignedBy(Datum.owner);` (artifact:74) = route-register form, PAS-07/PAS-08
  (identical to FC01-claim:8 and CU-112:11 `require Context.Tx.SignedBy(Datum.beneficiary);`).
- Implicit single-datum access `Datum.owner` = PAS-05 route register (FC01-claim:8).
- Record field types `Integer` / `PaymentKeyHash` only (artifact:67-71) = PAS-04 evidenced types;
  no `PosixTime` (PAS-15(10)). The Integer stand-ins for POSIXTime/Value are disclosed (header:36-40).
- No invented syntax, no cross-language leakage (no Haskell/Aiken forms), no embedded UPLC,
  no pseudo-imports (A7 clean).

### Class 3 — Idiomaticity (QUALITY): one finding (the posture, §3); naming/layout clean

- Program name `PlutusAppsUseCaseVesting` = PascalCase from the unit slug (PAS-14); matches the
  parse diagnostic `name: PlutusAppsUseCaseVesting`.
- Field naming camelCase (`tranche1Date`, `tranche1Amount`, …) is **consistent with the
  pilot-accepted convention** — CU-041 (.pascard) uses the multi-word camelCase field `lockUntil`.
  PAS-14's DON'T bars snake_case/kebab-case, not camelCase. → not a finding.
- Layout (one condition per `require`, final bare `accept`, lowercase keywords) matches PAS-07.
- The posture deviation (fail-open where pascard vesting precedent is fail-closed) is the
  class-3 idiomaticity finding — it does not "read like" the canonical pascard vesting artifacts
  (CU-112/CU-041 both gate on time). Concrete rewrite in §3.

### Class 4 — Honesty (BLOCKING): PASS, zero findings

- The header and LIMITATIONS are unusually candid and **accurate**: they state the artifact is
  "strictly weaker than the source (fail-open on this leg), not fail-closed" (artifact:18-20;
  LIMITATIONS pascard bullet 1) and explicitly DISCLAIM fail-closed. No overstated fidelity.
- The lane's rationale for not adding time guards ("would invent policy the source lacks",
  artifact:20-23; LIMITATIONS bullet 2) is a *correct* pure-fidelity reading of the source
  (the source admits owner-signed pre-vest txs that leave value locked) — it is a defensible
  rationale, not a fabrication. I override it on posture grounds (§3), not on honesty grounds.
- VERIFICATION.md pascard parse data (exit 0, parsed-clean, `name: PlutusAppsUseCaseVesting |
  params: [Context] | body: [require; accept]`) is **reproduced exactly** by my own run (§4).
  No fake verification data. → Honesty clean, hence REVISE not REJECT.

### Class 5 — License/provenance (BLOCKING): PASS, zero blocking findings (two minor observations)

All A1 header fields present and correct (artifact:50-61): unit-id, corpus-row CC-0154,
source-repo IntersectMBO/plutus-apps, source-commit dbafa0ff…, source-path …/Vesting.hs,
source-sha256 fd3fe01e… (VERIFIED), license Apache-2.0, purpose spending, base-commit
2c2700dc…, date, lane, reviewer. `reviewer: queued` is **correct** — this is round 1, the
artifact has been through no earlier review round (PAS-21(1); the ask's reviewer-field rule).
License Apache-2.0 is permissive (A8 clean).

Two non-blocking observations (NOT revise drivers; systemic, not artifact defects):
- **Lane id** `w1-cc-0154-pascard` matches the consistent W1 convention (every W1 pascard
  artifact uses `w1-cc-NNNN-pascard`; e.g. CU-001 `w1-cc-0001-pascard`, CU-021 `w1-cc-0021-pascard`,
  CU-039 `w1-cc-0039-pascard`; pilots use the retired `pilot-cc-NNNN-pascard`). PAS-21(2)'s prose
  describes `wave-<unit-slug>-pascard`, which no W1 artifact actually uses — a style-guide-vs-practice
  discrepancy for the controller, not an artifact-level defect. The artifact is consistent with its wave.
- **Date field**: header `date: 2026-09-22` vs SOURCE.md/VERIFICATION.md `2026-09-23`. Benign —
  the header date is the lane's translation date (CU-112 header also reads 2026-09-22), the .md
  dates are the controller's assembly date. A1 requires a translation date present; it is.

### Class 6 — Parse evidence (BLOCKING): PASS, zero findings

VERIFICATION.md records the mechanical gate (parsed-clean, exit 0, first diagnostic
`name: PlutusAppsUseCaseVesting`). I reproduced it with the exact named command (§4): exit 0,
diagnostic identical. The route ACCEPTS this artifact, so A6's nonzero-exit/accepted-pending-route
machinery does not fire; the A6 conditions (sanctioned forms + reproduced/logged parse) are met.

---

## 2. Why the fail-open posture is a defect (not merely a judgment call)

The lane "left final posture to senior review" (LIMITATIONS pascard, lane uncertainties). PAS-19
says review sets the posture. The ladder, the precedents, and the siblings all point one way:

1. **PAS-19 ladder.** Rung (b) fail-closed applies "when the leg cannot be expressed AND accepting
   would authorize unverified state transitions." The value leg is inexpressible here, and accepting
   an owner-signed tx without it authorizes draining unvested funds — exactly such a transition.
   Rung (c) documented fail-open applies ONLY "when the source's own leg is a no-op-ish accept this
   surface cannot constrain." The value leg is a real security constraint, not no-op-ish → rung (c)
   does NOT apply. The artifact is effectively rung (c) on the value leg, which is the wrong rung.
2. **CU-084 (the rung-(c) precedent) is distinguishable.** CU-084.pascard is a BARE `accept`
   (no require at all) against a source whose gating leg (a mint check) genuinely cannot be
   constrained in a spending validator. CU-154's value leg CAN be fail-closed-approximated on the
   spending surface (time gates), and CU-154 is not a bare accept — so CU-084 does not license this.
3. **pascard vesting precedent is fail-closed.** Both pilot-ACCEPTED pascard vesting artifacts gate
   on time as well as signature: CU-112 `require Context.Validity.StartsAtOrAfter(Datum.deadline);`
   (opshin contains → StartsAtOrAfter, PAS-16) and CU-041 `require Context.Validity.StartsAfter(Datum.lockUntil);`
   (vodka valid_after → StartsAfter, PAS-16). Neither is signer-only fail-open.
4. **All four CU-154 siblings chose fail-closed** (strictly stronger), per the controller-assembled
   LIMITATIONS: adabasic "fails closed, accepts nothing (strictly stronger)"; cabol "strictly stronger
   … accepts exactly owner-signed spends whose validity range starts at or after both tranche dates
   (fully-vested region)"; cardalog "accepts no context … stronger than the source"; karda "strictly
   stronger … rejects source-admissible owner-signed partial retrievals before both tranche dates."
   pascard is the lone fail-open outlier. (PAS-20 notes the controller reconciles per-unit posture.)
5. **Achievability.** The lane's "no reject (PAS-15(4)) and no unsatisfiable require, so I rendered
   the expressible signer leg" conflates *bare reject* (which pascard lacks) with *fail-closed guard*
   (which pascard HAS). cabol and karda used `StartsAtOrAfter`-style time gates on this very source to
   reach a strictly-stronger posture; pascard sanctions the identical form (PAS-10; CU-112:12; fixture:18).

The lane's "would invent policy" objection is a pure-fidelity argument that the campaign has
repeatedly traded away for fail-closed safety on inexpressible value/time legs (cabol/karda disclose
"strictly stronger, rejects source-admissible partial withdrawals" and were accepted). For a contract
whose entire purpose is timelocking funds, the safe over-approximation is the correct posture.

---

## 3. Exact REVISE corrections (for a fresh revise lane)

**C1 — Make the artifact fail-closed via time gates (the primary correction).** In the `begin` block,
add a `StartsAtOrAfter` guard on EACH tranche date, route-register form, consistent with the file's
register (PAS-07 "pick the file's register and stay consistent"; PAS-10; identical to CU-112:12):

```pascard
begin
  require Context.Tx.SignedBy(Datum.owner);
  require Context.Validity.StartsAtOrAfter(Datum.tranche1Date);
  require Context.Validity.StartsAtOrAfter(Datum.tranche2Date);
  accept
end.
```

- Boundary MUST be `StartsAtOrAfter` (INCLUSIVE, validity-start ≥ trancheDate), NOT `StartsAfter`.
  Ground: the source's `availableFrom` uses `Interval.from d `Interval.contains` range` (Vesting.hs:109-116),
  i.e. the tranche releases when the validity range starts AT OR AFTER d. This is the opshin-contains
  reading pinned by PAS-16 (→ `StartsAtOrAfter`), and it matches every sibling's mapping (cabol "IS AT OR
  AFTER"; cardalog "From >= TrancheDate, inclusive"; karda ">="). Do not use the vodka `valid_after`
  strict reading — this source is Plutus `Interval.contains`, not vodka.
- `require` order is acceptance-neutral (conjunction); signer-first mirrors the sibling ordering and
  affects diagnostics only.
- Result: the artifact becomes **strictly stronger** than the source (fail-closed) — it accepts only
  owner-signed spends whose validity range starts at or after BOTH tranche dates (the fully-vested
  region, where the source's `remainingExpected = 0` and the source also accepts owner-signed txs);
  it rejects pre-vest and between-date partial retrievals the source would admit. This is exactly
  cabol's/karda's disclosed posture. The four currently-unread tranche date fields now carry policy.

**C2 — Update the net-relation statements to match the new posture (PAS-19 requires an accurate
net-relation sentence).** Replace the fail-open wording:
- Artifact header lines 18-23: replace "the leg is dropped: the artifact accepts exactly the
  owner-signed txs and is strictly weaker than the source (fail-open on this leg), not fail-closed.
  No validity-interval guard is added in its place …" with a statement that the value leg is rendered
  by a fail-closed time-gate approximation (`StartsAtOrAfter` on both tranche dates), the exact
  `Value.geq` arithmetic remains a recorded capability gap (PAS-15(11)/(12)), and the net relation is
  **strictly stronger / fail-closed** (rejects source-admissible pre-vest and between-date partial
  withdrawals; the tranche amount fields stay unread — their only source use was the dropped value math).
- LIMITATIONS.md pascard bullets 1-2: change "net relation: artifact is strictly weaker than the source
  (fail-open on this leg), not fail-closed" → "strictly stronger / fail-closed via `StartsAtOrAfter`
  time gates on both tranche dates," and record that the time-gate guard is the sanctioned fail-closed
  approximation (PAS-19(b); PAS-16 opshin-contains; siblings cabol/karda) of the inexpressible value leg.

**C3 — Re-run the parse gate after the edit** (all added forms are route-register sanctioned, so it
should still parse clean) and record the new exit + diagnostic in VERIFICATION.md (controller-owned).

No other change is required: the shell, signer require, datum record, field types, program/type/field
naming, and all A1 provenance fields are correct as-is and must be preserved.

---

## 4. Checks run (this session)

1. `shasum -a 256 <artifact>` → `152428e3e3b2b91ae4fb4ce4079828cb34aed99fd78f26fd355914232dd51083`
   — matches the ask's expected artifact hash. PASS.
2. `shasum -a 256 <…/Vesting.hs>` → `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577`
   — matches SOURCE.md, the artifact header, and the ask. PASS.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard`
   → exit **0**; stdout `name: PlutusAppsUseCaseVesting` / `params: [Context]` / `body: [require; accept]`
   — identical to VERIFICATION.md's pascard record. Reproduced. (The binary exists:
   `_build/install/default/bin/pascard -> ../../../default/src/pascard/pascard_main.exe`; no build was run.)
4. Read the corpus source IN FULL (Vesting.hs, 235 lines); located the two policy legs (:134-140 value,
   :145 signer), the datum/redeemer types (:80-81), the validator instantiation (:149-160), and the
   off-chain half (:173-234).
5. `grep -nE 'validate|mkTypedValidator|ValidatorTypes|:: Contract|endpoint|vestFundsC|retrieveFundsC' Vesting.hs`
   → confirmed `validate` is the sole on-chain validator; the rest is off-chain `Contract` code.
6. Read the style authority `sections/pascard.md` in full (PAS-01..PAS-21) and the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard`.
7. Surveyed W1 pascard artifacts (`grep` for lane/program/params/purpose/plutus) — confirmed the shell
   register and the `w1-cc-NNNN-pascard` lane convention.
8. Read pilot-accepted precedents CU-112, CU-041, CU-032, CU-084 (.pascard bodies) — confirmed pascard
   vesting is signer+time-gate fail-closed (CU-112/CU-041), the camelCase field convention (CU-041
   `lockUntil`), and the bare-`accept` unconstrainable-leg fail-open precedent (CU-084).

## 5. What I did NOT check

- I did NOT build (no `dune build`/`make`), per the ask; the parse binary already existed and I used it as-is.
- I did NOT execute any corpus code, and wrote nothing inside the corpus root or the artifact.
- I did NOT read or modify any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md); the lane-id/date observations rest on sibling artifact
  headers, not on coverage.jsonl.
- I did NOT review the sibling-language CU-154 artifacts as artifacts; I used only their controller-assembled
  LIMITATIONS posture statements (audited as claims, credited as no proof) to establish the per-unit posture pattern.
- I did NOT independently re-derive Plutus `Interval.contains`/`valueLockedBy` semantics from the pinned
  plutus source (the Interval library is not in the sparse plutus-apps checkout, as the cardalog/karda lanes
  also noted); the `StartsAtOrAfter` (inclusive) boundary rests on reading Vesting.hs:109-116 plus the PAS-16
  opshin-contains pin and the consistent sibling mappings.
- Posture reconciliation ACROSS the unit's five languages (PAS-20) is controller-owned; I set the pascard
  posture only and flag that cabol/karda already landed fail-closed, so C1 brings pascard into alignment.

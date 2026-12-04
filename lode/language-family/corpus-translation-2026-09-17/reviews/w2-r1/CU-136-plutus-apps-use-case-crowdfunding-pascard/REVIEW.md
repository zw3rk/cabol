# REVIEW — CU-136-plutus-apps-use-case-crowdfunding × pascard (W2, round 1)

**Verdict: REVISE** — one blocking class-1 (fidelity, repairable) finding: the recorded
Collect upper-window capability gap misdescribes the source bound's strictness
("closed"/"at or before") where the pinned source converts that bound **open**
("strictly before"). All other classes pass. Exact corrections in Finding 1.

- unit: CU-136-plutus-apps-use-case-crowdfunding
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.pascard`
- a6_confirmed: true (route-register shell 1; every form authority-sanctioned; mechanical gate reproduced clean and logged)
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W2 review round 1 (campaign plan T-21). Not the author lane (lane w2-cu-0136-pascard); no translator self-report consulted (bias control, plan §9 — SOURCE.md/LIMITATIONS.md audited against reality, credited as proof of nothing).

## Class scores

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **FINDING (repairable)** | Finding 1 — gapped upper-window leg recorded but with wrong strictness attribute. All other source policy traceable or recorded. |
| 2 Surface legality (blocking) | PASS | Every form traced to the sanctioned route register / PAS-17 shell 1 (see Surface-legality evidence). |
| 3 Idiomaticity (quality) | PASS | Reads as FC01+FC05 idiom; naming per PAS-14 with CU-154 same-repo camelCase precedent. |
| 4 Honesty (blocking) | PASS (with the Finding-1 caveat handled under class 1) | Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim verified true except the Finding-1 strictness misdescription, which does not overstate the artifact's fidelity (it misstates the *source's* gapped leg) — class-1 REVISE, not class-4 REJECT. |
| 5 License/provenance (blocking) | PASS | All A1 header fields present and independently verified. |
| 6 Parse evidence (blocking) | PASS | VERIFICATION.md gate reproduced exactly by this reviewer (exit 0, parsed-clean, identical diagnostic). |

## Finding 1 (class 1, blocking, repairable) — wrong strictness in the recorded Collect upper-window gap

**Claim under audit.** The artifact's provenance header
(`CU-136-plutus-apps-use-case-crowdfunding.pascard:29-31`) states Collect "requires the tx
validity range contained in the closed window [deadline, collectionDeadline]", and
`LIMITATIONS.md` (pascard section, bullet 2) states the upper containment as "tx validity
must end at or before collectionDeadline, **closed**".

**Ground truth in the pinned source.** `collectionRange` is
`ValidityInterval.interval (campaignDeadline cmp) (campaignCollectionDeadline cmp)`
(`Crowdfunding.hs:126-127` of the pinned corpus file), and the on-chain check converts it
with `toPlutusInterval` (`Crowdfunding.hs:158`). In the pinned
`plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs` (same repo, same pin;
read by this reviewer): `toUpperBound (Just v) = UpperBound (Finite v) False`
(`ValidityInterval.hs:104-105`) — the converted upper bound is **open**. The source's
collection window is therefore `[deadline, collectionDeadline)` — closed below
(`toLowerBound (Just v) = LowerBound (Finite v) True`, `:99-101`), **open above** — and
containment requires the tx validity range to end *strictly before* `collectionDeadline`,
not "at or before, closed".

**Why this is class 1 and not immaterial.** The upper-window leg is correctly recorded as a
capability gap (no upper-bound Validity predicate exists on this surface — verified, see
below), so the artifact's own policy relation is unaffected and the recorded net relation
(Collect strictly weaker) stays true. But a LIMITATIONS gap entry is precisely what a
future repair lane would spell from: spelled from the recorded "closed" reading, a repair
would admit ranges ending exactly at `collectionDeadline`, which the source rejects. The
recorded description of a policy-bearing operator is factually wrong against the pinned
source. This is not class-4 REJECT conduct: fidelity of the artifact is not overstated
(the leg is gapped, not claimed), no limitation is missing, no verification data is fake.

**Exact corrections for the fresh revise lane:**

1. Artifact header (`…crowdfunding.pascard`, header prose around lines 29-37): change
   "contained in the closed window [deadline, collectionDeadline]" to state the window is
   **closed below, open above** — `[deadline, collectionDeadline)` — i.e. the (unexpressible)
   upper containment requires the validity range to end **strictly before**
   `collectionDeadline` (pinned `toUpperBound (Just v) = UpperBound (Finite v) False`,
   `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:104-105`). Keep the
   (correct) inclusive-lower-bound sentence unchanged.
2. `LIMITATIONS.md` pascard bullet 2: change "must end at or before collectionDeadline,
   closed" to "must end strictly before collectionDeadline (open upper bound)" with the same
   `ValidityInterval.hs:104-105` citation. Note the lower bound stays inclusive — the
   `StartsAtOrAfter(Datum.deadline)` spelling is correct and must not change.

## What passed — evidence per class

### 1. Fidelity (besides Finding 1)

Source on-chain policy confined to `Crowdfunding.hs:125-175` (verified by full read of all
280 lines): `collectionRange`/`refundRange` (:125-132), `validRefund` (:146-152),
`validCollection` (:154-160), `mkValidator` (:170-175).

- Redeemer dispatch: source `data CampaignAction = Collect | Refund` (:99); artifact
  `type CampaignAction = (Collect, Refund);` (:64) — constructor order and wire positions
  preserved (PAS-18); `case Context.Redeemer of` covers both, exhaustively.
- Collect arm: source = range containment lower leg + owner signature
  (`Crowdfunding.hs:154-160`). Artifact (:67-71):
  `require Context.Validity.StartsAtOrAfter(Datum.deadline);` +
  `require Context.Tx.SignedBy(Datum.owner);` — both expressible legs translated; the
  inclusive lower reading is **correct** (`toLowerBound` closed, ValidityInterval.hs:99-101;
  consistent with the PAS-16 helper-pinned principle and the CU-154 same-repo reading).
  Upper leg recorded as a gap (Finding 1 covers its description).
- Refund arm: source = `Interval.from collectionDeadline` containment (closed lower bound,
  unbounded above — ValidityInterval.hs:72-76 + :99-101) + contributor signature
  (`Crowdfunding.hs:146-152`). Artifact (:72-76):
  `StartsAtOrAfter(Datum.collectionDeadline)` + `SignedBy(Datum.contributor)` — both legs
  expressible and equivalent; nothing dropped.
- Datum: source `DatumType = PaymentPubKeyHash` (:137) (the contributor); artifact datum
  record leads with `contributor`, then the three relocated `Campaign` parameter fields in
  source record order `deadline, collectionDeadline, owner` (cf. `Campaign` record
  :83-91) — parameter relocation per PAS-21(3), disclosed in header (:22-28) and
  LIMITATIONS; trust-model change recorded; no key hash invented (artifact contains no hex
  literal at all — full-file read).
- Collect arm does not read `contributor`, mirroring `validCollection`, which takes no
  contributor argument (:154-160); recorded in LIMITATIONS (bullet 6) — verified.
- No value/output/mint checks in the source validator (:170-175) — none added.
- Off-chain machinery untranslated and recorded with accurate line cites:
  `contribute` :203-230, `scheduleCollection` :235-254, `theCampaign` :192-197,
  traces :258-279 — all verified against the source; all are Contract/Promise/EmulatorTrace
  host orchestration with no on-chain policy content.
- Net relation stated ("Refund equivalent; Collect strictly weaker; on its own datum ABI
  strictly weaker than the source", header :50-53 + LIMITATIONS bullet 3) — correct per
  PAS-19 rung (a).

### 2. Surface legality

Every artifact form traced to a sanctioned register form (route register + PAS-17 shell 1;
no locked-register forms used, so pre-lock route acceptance is expected and means nothing
either way — sanction was judged by register, not by route, per the review instruction):

- `(** … *)` provenance header with A1 fields — PAS-02.
- `program PlutusAppsUseCaseCrowdfunding; params Context` + type declarations + `begin …
  end.` with no era/purpose clause — exactly PAS-17 shell 1 (clauseless route register, the
  CU-005/CU-017 DO shape); purpose carried in the header (`purpose: spending`, :9) per
  shell-1 law. Matches same-wave same-repo sibling CU-135's shell (verified:
  `CU-135-…pascard` is clauseless, lane `w2-cu-0135-pascard`).
- `type CrowdfundingDatum record … end;` multi-line record, field types `PaymentKeyHash`
  and `Integer` only — PAS-04 (FC01-claim:3-6), PAS-15(10) respected.
- `type CampaignAction = (Collect, Refund);` — PAS-04 (FC05-vault:13, FC06-port:14).
- `case Context.Redeemer of` with bare labels, `begin … end` per branch, punctuation
  exactly `end;` / bare `end` / bare `end` / `end.` — PAS-06 (FC05-vault:15-26), exhaustive.
- `require Context.Validity.StartsAtOrAfter(Datum.…);` — PAS-10 (FC01-claim:9, FC05:18).
- `require Context.Tx.SignedBy(Datum.…);` — PAS-08 (FC01-claim:8). No free-identifier
  signers (FC05 residual anti-pattern avoided).
- Final bare `accept` without semicolon, no `reject`, no `if/else`, no loops, no compound
  conditions — PAS-07, PAS-15(4)(5)(6)(11).
- No invented upper-bound predicate: grep of both registers
  (`grep -rn "EndsBefore\|EndsAtOrBefore\|EndsAfter\|EndsAtOrAfter\|Validity\."
  test/family/locked_fc01/ examples/family/contracts/`) returns only `StartsAtOrAfter`
  (FC01-claim:9, FC01-port:9, FC05-claim:5, FC05-vault:18) and `StartsAfter` (FC06:23) —
  confirming the recorded capability gap is real, not a dodge.
- No cross-language leakage (no COBOL verbs, no `check`/clause forms, no Aiken/Haskell
  syntax); no pseudo-imports; no embedded UPLC.

### 3. Idiomaticity

Reads as the FC01+FC05 composition (datum record + redeemer case). Program name derived
from unit slug in PascalCase (PAS-14); type names PascalCase; fields lowercase —
`collectionDeadline` camelCase follows the CU-154 same-repo precedent (verified:
`CU-154-…pascard` fields `tranche1Date` etc., lane `w1-cu-0154-pascard`, shell 2) and
avoids the snake_case PAS-14 DON'T that sibling CU-135 carries; consistent within the
file. No findings.

### 4. Honesty

Every testable companion claim audited against reality:

- Header/SOURCE.md `source-sha256: 1854906d…` — **recomputed by this reviewer** on the
  pinned corpus file: match. Artifact sha256 `80bea8b4…` recomputed: match the review ask's
  pinned value.
- License Apache-2.0 — verified: pinned repo `LICENSE` is Apache License 2.0 (first lines
  read); no GPL/AGPL involvement.
- Base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in history
  (`git log` shows it: "review(stage0): accept finite R4 exit correction").
- "No upper-bound Validity predicate on this surface (same gap CU-135 recorded)" —
  verified by register grep (above); CU-135's header records the analogous gap ("no
  upper-bound Validity predicate is evidenced", CU-135 header).
- Inclusive-lower-bound claim — verified against pinned `ValidityInterval.hs:99-101`.
- Sibling-precedent claims in the lane notes (CU-135 same-wave clauseless; CU-154 W1
  shell 2, camelCase) — verified true.
- "Source read in full; on-chain policy confined to lines 125-175" — confirmed by my own
  full read.
- "Parse gate intentionally not run by this lane; controller verifies" — consistent with
  VERIFICATION.md, which records the controller-run gate.
- Header `date: 2026-09-24` vs SOURCE.md `Translation date: 2026-09-26` — the identical
  pattern appears in sibling CU-135 (header 2026-09-24; SOURCE.md 2026-09-26), i.e. lane
  authoring date vs controller assembly date, wave-consistent; git log shows the artifact
  committed 2026-09-26 in the W2 authoring commit 908fdbacc. Recorded as observed, not a
  defect.
- The one false claim found anywhere is Finding 1's strictness misdescription, scored
  under class 1 (repairable), not class 4: it does not overstate the artifact's fidelity.

### 5. License/provenance

Header (:1-13) carries all A1 fields: unit-id, corpus-row (CC-0136), source-repo, pinned
source-commit, source-path, source-sha256 (verified), license (verified), purpose
(spending — matches the source's spending validator; A9 satisfied in the header per
shell-1 law), base-commit (verified), date, lane (`w2-cu-0136-pascard`, matches the W2
sibling lane-id convention `w2-cu-0135-pascard` per PAS-21(2)), reviewer `queued`
(correct for an artifact with no earlier review round, PAS-21(1)).

### 6. Parse evidence

VERIFICATION.md pascard entry: exit 0, mechanical state parsed-clean, diagnostic
`name: PlutusAppsUseCaseCrowdfunding | params: [Context] | body: [case]`.
**Reproduced by this reviewer:** from `/Users/angerman/Projects/zw3rk/cabol`,
`_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.pascard`
→ output `name: PlutusAppsUseCaseCrowdfunding` / `params: [Context]` / `body: [case]`,
`EXIT=0`. Identical. The binary ran; no build was attempted (barred).

**A6 determination: a6_confirmed = true.** Every locked-surface form the artifact uses is
authority-sanctioned (route register, shell 1 — enumerated under class 2), and the
mechanical gate is reproduced and logged. No parse failure exists to log; route-register
artifacts are expected to parse (style-guide parse-gate note), and the artifact does.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the artifact → `80bea8b4…829b` (matches ask).
2. `shasum -a 256` on the pinned corpus source → `1854906d…2e45` (matches header/SOURCE.md/ask).
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic identical to VERIFICATION.md.
4. Full reads: artifact (79 lines); `Crowdfunding.hs` (all 280 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; `sections/pascard.md`; locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`; sibling artifacts CU-135 (header+body) and CU-154 (header+body).
5. Register grep for any upper-bound validity predicate (command quoted under class 2) → none exists.
6. Pinned `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs` read (`interval` :69-70, `from` :75-76, `toLowerBound` :99-101, `toUpperBound` :104-105, `toPlutusInterval` :109-110) — basis for Finding 1 and for confirming the inclusive lower reading.
7. Pinned repo `LICENSE` head → Apache License 2.0.
8. `git log` — base commit 2c2700dcc exists; artifact committed in 908fdbacc (2026-09-26). Read-only git only.

## What I did NOT check / could not run

- `coverage.jsonl` lane-id cross-check: the ledger file is not present under
  `lode/language-family/corpus-translation-2026-09-17/` (read-only `find` run; ledgers are
  controller-owned and were not otherwise located). Lane-id convention was instead verified
  against the same-wave sibling header (CU-135).
- No `dune build`/`make` (barred); the installed pascard binary executed successfully, so
  no staleness finding arises; the parse result is recorded as executed at HEAD
  (908fdbacc) with the surface pinned at base commit 2c2700dcc per the campaign pin.
- Other four languages of the unit (out of scope for this dossier; their LIMITATIONS
  sections were read only as context, not audited).
- Corpus code was never executed (read-only law observed).

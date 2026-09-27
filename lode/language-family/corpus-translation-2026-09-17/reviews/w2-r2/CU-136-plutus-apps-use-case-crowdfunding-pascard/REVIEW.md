# RE-REVIEW — CU-136-plutus-apps-use-case-crowdfunding × pascard (W2, round 2, final)

**Verdict: ACCEPT** — the single round-1 blocking finding (class-1 fidelity, wrong
strictness in the recorded Collect upper-window gap) is corrected exactly as prescribed in
both the artifact header and `LIMITATIONS.md`; nothing else in the artifact changed; all
six rubric classes pass on the revised bytes. Coverage: **accepted** (parse clean — every
form is authority-sanctioned and the mechanical gate exits 0).

- unit: CU-136-plutus-apps-use-case-crowdfunding
- language: pascard
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.pascard`
- a6_confirmed: true (every form authority-sanctioned — route-register shell 1; mechanical gate reproduced clean and logged; no failure exists to log)
- parse_clean_confirmed: true (own reproduction, exit 0, diagnostic identical to VERIFICATION.md)
- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2 — final round for this artifact). Not the author lane (lane w2-cu-0136-pascard) and not the round-1 reviewer instance; no translator self-report consulted (bias control, plan §9 — SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as claims, credited as proof of nothing).
- round-1 dossier: `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-136-plutus-apps-use-case-crowdfunding-pascard/REVIEW.md` (REVISE, one blocking finding).

## Round-1 correction verification (per-finding, against the pinned round-1 bytes)

The round-1 dossier's SHA256SUMS pin the as-reviewed artifact bytes
`80bea8b485169ff816ae8a757be850c2bc13ac8fba6854bdb5c7b8476e00829b`. I verified
`git show 908fdbacc:<artifact> | shasum -a 256` reproduces exactly that digest, so the
authoring-commit bytes are the round-1-reviewed bytes, and
`git diff 908fdbacc 811403f23 -- <artifact>` is exactly the revise delta.

### Round-1 Finding 1 — correction 1 (artifact header): APPLIED EXACTLY

Prescribed: change "contained in the closed window [deadline, collectionDeadline]" to
state the window is closed below, open above — `[deadline, collectionDeadline)` — with
the upper containment requiring the validity range to end strictly before
`collectionDeadline`, citing `toUpperBound (Just v) = UpperBound (Finite v) False`,
`plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:104-105`; keep the
(correct) inclusive-lower-bound sentence unchanged.

Verified in the revised artifact
(`CU-136-plutus-apps-use-case-crowdfunding.pascard:29-40`):
- :30-33 — "contained in the window [deadline, collectionDeadline) — closed below, open
  above (pinned toUpperBound (Just v) = UpperBound (Finite v) False,
  plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:104-105)". Exact.
- :37 — "the upper containment (validity must end strictly before collectionDeadline)".
  Exact.
- :33-35 — the inclusive-lower-bound sentence ("the inclusive lower bound renders as
  Context.Validity.StartsAtOrAfter(Datum.deadline) (closed ValidityInterval.interval
  lower bound, the inclusive CU-154 reading)") is byte-identical to the round-1 text
  (unchanged per the prescription).
- The new citation is **accurate**: I read the pinned
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs`; line 105 is
  verbatim `toUpperBound (Just v) = UpperBound (Finite v) False` (within the cited
  :104-105; the `False` closure flag makes the converted upper bound open). Line 100
  `toLowerBound (Just v) = LowerBound (Finite v) True` confirms the unchanged inclusive
  lower reading.
- The git diff shows this header hunk is the **only** change to the artifact between the
  round-1-reviewed bytes and the revise commit: the program body (:58-80) is untouched.

### Round-1 Finding 1 — correction 2 (LIMITATIONS.md pascard bullet 2): APPLIED EXACTLY

Prescribed: change "must end at or before collectionDeadline, closed" to "must end
strictly before collectionDeadline (open upper bound)" with the same
`ValidityInterval.hs:104-105` citation; the lower bound stays inclusive and the
`StartsAtOrAfter(Datum.deadline)` spelling must not change.

Verified:
- `LIMITATIONS.md:55` (pascard bullet 2) now reads "tx validity must end strictly before
  collectionDeadline (open upper bound); pinned toUpperBound (Just v) = UpperBound
  (Finite v) False, plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:104-105"
  — exact wording as prescribed, citation included.
- The artifact's lower-bound spelling `StartsAtOrAfter(Datum.deadline)` (:70) is
  unchanged; the header lower-bound sentence is unchanged. Inclusive lower preserved.
- (Observed, out of scope but noted: the same unit-level strictness fix was propagated
  to the karda bullet in the same file, and the cabol bullets record that lane's own
  round-1 correction; the pascard dossier audits only the pascard section.)

No other round-1 blocking findings existed.

## Class scores (re-scored on the revised artifact)

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | Finding-1 misdescription corrected in both locations; source policy legs verified translated-or-recorded against my own reads of the pinned source (see evidence). |
| 2 Surface legality (blocking) | PASS | Program body unchanged from round-1 PASS; the revise touched only provenance-comment prose (PAS-02 form intact). Register grep re-run: no upper-bound Validity predicate exists on this surface. |
| 3 Idiomaticity (quality) | PASS | Unchanged body; round-1 PASS (FC01+FC05 idiom, PAS-14 naming with CU-154 camelCase precedent) stands. |
| 4 Honesty (blocking) | PASS | The one false claim found in round 1 is now corrected; the new claim the correction introduced (the `ValidityInterval.hs:104-105` pin) is verified accurate by my own read of the pinned file. All recomputed digests match. |
| 5 License/provenance (blocking) | PASS | A1 header fields intact and re-verified (source sha256 recomputed, license Apache-2.0, base commit exists). |
| 6 Parse evidence (blocking) | PASS | VERIFICATION.md regenerated 2026-09-26; pascard gate reproduced exactly by this reviewer (exit 0, identical diagnostic). |

## Evidence per class (round-2)

### 1. Fidelity

- Round-1 Finding 1 closed: both prescribed corrections applied exactly (above). The
  recorded net relation (Refund equivalent; Collect strictly weaker on the gapped upper
  leg; on its own datum ABI strictly weaker than the source) is now described with the
  correct half-open window `[deadline, collectionDeadline)`.
- Source policy re-verified by my own read of the pinned
  `plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`:
  `data CampaignAction = Collect | Refund` (:99 — constructor order matches the
  artifact's `type CampaignAction = (Collect, Refund);` :66);
  `collectionRange cmp = ValidityInterval.interval (campaignDeadline cmp)
  (campaignCollectionDeadline cmp)` (:126-127);
  `refundRange cmp = ValidityInterval.from (campaignCollectionDeadline cmp)` (:131-132);
  `validRefund` = refund-range containment + contributor signature (:146-152);
  `validCollection` = `toPlutusInterval (collectionRange ...)` containment + owner
  signature (:154-160, no contributor argument — the artifact's Collect arm likewise
  does not read `contributor`);
  `mkValidator` case dispatch Refund/Collect (:170-175).
- Translated legs: Collect = `require Context.Validity.StartsAtOrAfter(Datum.deadline);`
  (:70, closed lower bound — pinned `toLowerBound (Just v) = LowerBound (Finite v) True`,
  ValidityInterval.hs:100) + `require Context.Tx.SignedBy(Datum.owner);` (:71). Refund =
  `StartsAtOrAfter(Datum.collectionDeadline)` (:75) + `SignedBy(Datum.contributor)`
  (:76). All four expressible legs present; the one unexpressible leg (upper
  containment) is recorded with the now-correct open-bound description. Nothing added
  (no value/output/mint checks — the source validator has none).
- A2/A9 satisfied: every policy decision traceable to a source line or a recorded gap;
  purpose `spending` in the header (:9) matches the source's spending validator.

### 2. Surface legality

- The revise changed only prose inside the `(** … *)` provenance header (git diff
  evidence above); the body forms are byte-identical to the round-1 PASS. Re-checked:
  shell 1 clauseless register (PAS-17; `program …; params Context` + types +
  `begin … end.`), record type (PAS-04), enum type (PAS-04), exhaustive `case` with
  bare labels and `begin … end` branches (PAS-06), `require …StartsAtOrAfter` (PAS-10),
  `require …SignedBy` (PAS-08), final bare `accept` per branch, no reject/if/loops
  (PAS-07/PAS-15). No cross-language leakage, no pseudo-imports, no embedded UPLC (A7).
- Register grep re-run by me:
  `grep -rn "EndsBefore\|EndsAtOrBefore\|EndsAfter\|EndsAtOrAfter\|Validity\."
  test/family/locked_fc01/ examples/family/contracts/` → only `StartsAtOrAfter`
  (FC01 claim:9, FC01 port:9, FC05 claim:5, FC05 vault:18) and `StartsAfter`
  (FC06 port:23). No upper-bound Validity predicate exists; the recorded capability gap
  is genuine, not a dodge.

### 3. Idiomaticity

Body unchanged from the round-1 PASS: FC01 datum-record + FC05 redeemer-case
composition; program name PascalCase from the unit slug (PAS-14); fields lowercase with
`collectionDeadline` camelCase per the CU-154 same-repo precedent; consistent within the
file. No new forms introduced by the revise.

### 4. Honesty

- The round-1 false claim (closed-window misdescription) is corrected in both the
  artifact header and LIMITATIONS.md; the corrected text's new citation is accurate
  (verified against the pinned ValidityInterval.hs, above). Nothing overstated: the
  unexpressible leg remains recorded as a capability gap, not claimed as translated.
- Artifact sha256 recomputed by me: `d0c793f63a26d35d27b6cc1f8692625dffe444fcad43c4fd3e93ae7b9456941a`
  — matches the ask's recorded post-revise value.
- Source sha256 recomputed by me on the pinned corpus file:
  `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` — matches the
  header/SOURCE.md/round-1 pin.
- VERIFICATION.md regenerated 2026-09-26 after the revise (git diff shows the pascard
  entry unchanged: exit 0, parsed-clean); reproduced exactly by me (below). No fake
  verification data.
- A10 satisfied: LIMITATIONS.md exists, pascard section present with the corrected gap
  entry; net-relation bullet and off-chain-nontranslation bullets unchanged and accurate
  per my source reads.

### 5. License/provenance

- Header (:1-13) intact with all A1 fields: unit-id, corpus-row CC-0136, source-repo
  IntersectMBO/plutus-apps, pinned source-commit dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
  source-path, source-sha256 (recomputed: match), license Apache-2.0 (verified: pinned
  repo `LICENSE` head is Apache License 2.0), purpose spending, base-commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified: `git log -1` resolves it,
  "review(stage0): accept finite R4 exit correction"), date 2026-09-24, lane
  w2-cu-0136-pascard, reviewer queued (correct — this review is the round-2 verdict the
  controller will record; the lane never self-accepted). No GPL/AGPL involvement (A8).
- Worktree check: `git status --porcelain` on the unit directory is empty — the revised
  artifact is the committed 811403f23 state, no uncommitted drift.

### 6. Parse evidence

VERIFICATION.md pascard entry (regenerated 2026-09-26): exit 0, mechanical state
parsed-clean, diagnostic `name: PlutusAppsUseCaseCrowdfunding | params: [Context] |
body: [case]`.
**Reproduced by this reviewer:** from `/Users/angerman/Projects/zw3rk/cabol`,
`_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.pascard`
→ output `name: PlutusAppsUseCaseCrowdfunding` / `params: [Context]` / `body: [case]`,
`EXIT=0`. Identical to VERIFICATION.md. The binary ran; no build was attempted (barred).

**A6 determination: a6_confirmed = true, parse_clean_confirmed = true.** Every form the
artifact uses is authority-sanctioned (route register, shell 1 — enumerated under class
2) and the mechanical gate is reproduced and logged with exit 0. No parse failure exists
to log; coverage is plain **accepted** (not accepted-pending-route — the route does not
reject).

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` on the revised artifact → `d0c793f6…941a` (matches the ask's recorded post-revise pin).
2. `git show 908fdbacc:<artifact> | shasum -a 256` → `80bea8b4…829b` (round-1-reviewed bytes = authoring-commit bytes, matching the round-1 SHA256SUMS pin).
3. `git diff 908fdbacc 811403f23 -- <artifact>` → single header hunk, exactly the Finding-1 correction; body untouched.
4. `git diff 908fdbacc 811403f23 -- <unit>/LIMITATIONS.md` → pascard bullet 2 corrected exactly as prescribed; strictness fix also propagated to the karda bullet; cabol bullets record that lane's own round-1 correction (context only).
5. `git diff 908fdbacc 811403f23 -- <unit>/VERIFICATION.md` → regenerated 2026-09-26; pascard entry unchanged (exit 0, parsed-clean).
6. `git status --porcelain -- <unit>/` → empty (no uncommitted drift).
7. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, diagnostic identical to VERIFICATION.md.
8. `shasum -a 256` on the pinned corpus source → `1854906d…2e45` (matches header/SOURCE.md/round-1 pin).
9. Read pinned `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:95-112` → `toUpperBound (Just v) = UpperBound (Finite v) False` at :105 (within cited :104-105); `toLowerBound (Just v) = LowerBound (Finite v) True` at :100.
10. Read pinned `Crowdfunding.hs` policy lines (:95-100, :124-132, :146-160, :170-175) → redeemer order, ranges, both valid* functions, dispatch — all consistent with the artifact.
11. Register grep for upper-bound validity predicates (command quoted under class 2) → none exists; gap genuine.
12. `git log --oneline -1 2c2700dcc…` → base commit exists; pinned repo `LICENSE` head → Apache License 2.0.
13. Full reads: revised artifact (80 lines); LIMITATIONS.md (pascard section audited; other languages as context); SOURCE.md; VERIFICATION.md; REVIEW-RUBRIC.md; round-1 dossier REVIEW.md + SHA256SUMS.

## What I did NOT check / could not run

- `coverage.jsonl` lane-id cross-check: not present under
  `lode/language-family/corpus-translation-2026-09-17/` to my read (round-1 dossier
  records the same); ledgers are controller-owned — I am barred from touching them.
- No `dune build`/`make` (barred); the installed pascard binary executed successfully,
  so no staleness finding arises. Parse recorded as executed at the worktree HEAD with
  the surface pinned at base commit 2c2700dcc per the campaign pin.
- Other four languages of the unit (out of scope for this dossier; their LIMITATIONS
  sections were read only as context, not audited).
- Corpus code was never executed (read-only law observed).

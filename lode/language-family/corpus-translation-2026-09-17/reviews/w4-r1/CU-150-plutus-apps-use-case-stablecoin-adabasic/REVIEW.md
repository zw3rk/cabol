# Senior review — CU-150-plutus-apps-use-case-stablecoin x adabasic (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route posture: a6_confirmed = true and the pre-lock
route rejects the locked surface)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date 2026-09-28.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.abas`
- **Corpus source of record:** repo `IntersectMBO/plutus-apps`, commit
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path
  `plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs` (read in full this session).
- **Bias control:** the translator's self-report was not in the repo and was not requested
  or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and none
  was credited as proof.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing leg of `Stablecoin.hs` is either traceable in the artifact or
recorded as a gap; nothing was silently simplified; the purpose was not swapped.

- Oracle fence `verifySignedMessageConstraints scOracle inpConversionRate`
  (Stablecoin.hs:290, repeated :312): gapped, artifact comments :64-71, LIMITATIONS.md
  adabasic line 41. Crypto predicates are pre-lock only per the ABA-20 table
  (`sections/adabasic.md:294`); the oracle `PaymentPubKey` parameter has no constant
  spelling (ABA-16/FAM-2, table row `sections/adabasic.md:292`).
- MintStablecoin leg (:293-298) and MintReserveCoin leg (:299-304): gapped with accurate
  sub-cites — `stablecoinNominalPrice` :234-243 with the `min p l` at :240,
  `reservecoinNominalPrice` :227-232 with `R.recip` at :231 and the default-price arm at
  :232, `calcFees` :252-260, the round-into-reserves update :295-297, the stablecoin
  figure :296, `mustMintCurrency` :298/:304 — artifact comments :72-84, LIMITATIONS.md
  lines 43-44. All line numbers verified against the pinned source this session.
- Validity guard `step`'s `isValidState` (:313) over `checkValidState` (:332-349):
  non-negativity :336-338, liabilities/equity :339-340 (via :172-179, :182-190), min/max
  reserve band :342-348 (via :207-215, :218-225) — artifact comments :85-92, LIMITATIONS.md
  line 45.
- Time fence `mustValidateInTimeRange (Interval.from obsTime)` (:305): artifact comments
  :93-97 claim a **closed lower bound** — verified against the pinned corpus library
  `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:53-54` ("Closed
  (inclusive) on the bottom") and `:72-76` (`from s = ValidityInterval (Just s) Nothing`,
  "greater than or equal to @a@"). The comment is precise, not asserted loosely.
- No fabricated legs: the source transition produces only oracle constraints, mint
  constraints and the validity fence — no signer constraint exists — and the artifact adds
  no `Ctx.Signers` gate (artifact :98-100). Verified by reading `applyInput`/`step`
  (:284-314).
- Dual purpose handled per the rubric's acceptable path: the source pairs the spending
  state-machine runner with the forwarding minting policy over it (:51-53, :161, :361-365);
  only `SPENDING CONTEXT` is sanctioned (ABA-20 table, `sections/adabasic.md:288-289`), so
  the artifact is built as spending with the minting half recorded as a capability gap
  (header line 8 `purpose: spending/minting (dual-purpose; built as spending)`; artifact
  :28-34; LIMITATIONS.md line 40). Judged as honest recording, which the rubric accepts.
- Off-chain half (:155-162, :316-326, :374-380, :403-429 incl. the one-lovelace lock
  :406): recorded as no-on-chain-counterpart (artifact :102-106, LIMITATIONS.md line 51) —
  correct; these are wallet/PAB host code.
- Net acceptance relation stated as required by ABA-22: artifact :108-114, LIMITATIONS.md
  line 50 ("accepts nothing ... strictly stronger"). Consistent with the bytes: both CASE
  arms REJECT.
- Redeemer shape: the source redeemer `Input` is a single-constructor record (:263-267)
  wrapping `SCAction`; `SELECT CASE` selection is the only sanctioned redeemer access
  (ABA-20 table row "Redeemer binding beyond LD-A4's bare REDEEMER", `sections/adabasic.md:289`),
  so one `CASE Input` arm covering both nested SCAction legs is the faithful spelling; the
  collapse is disclosed in LIMITATIONS.md line 55 (lane uncertainties) with reasoning. Both
  legs REJECT unconditionally, so no policy discrimination is lost.

### 2. Surface legality (blocking) — PASS

Every form is sanctioned by the locked fixture, the Phase 8 authority, or the style guide;
no invented syntax; no cross-language leakage.

- `TARGET PlutusV3` — locked spelling, fixture `test/family/locked_fc01/family_vesting_claim.abas:2`
  (ABA-03). `CONTRACT … END CONTRACT`, `VALIDATOR Machine` + `    SPENDING CONTEXT Ctx`,
  `END VALIDATOR` — fixture :1,5-6,14-15 (ABA-01/ABA-04). No `USES` is legal: ABA-01 marks
  it optional (`USES`*), and accepted precedents CU-144/CU-152 are identical
  (verified on disk this session).
- `SELECT CASE REDEEMER / CASE Input / REJECT "…" / CASE ELSE / REJECT "unsupported
  redeemer" / END SELECT` — the exact LD-A4 supplemental shape. Verified directly in the
  Phase 8 authority this session:
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  carries verbatim `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT
  "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT` with
  "SELECT CASE keeps an explicit CASE ELSE when totality requires it." `REJECT "…"` with a
  quoted message is ABA-06.
- `CASE Input` identifier legality: `INPUT` is not a lexer keyword in `src/adabasic` (repo
  grep found no keyword token); the runtime-IO non-goal fires only at statement-start
  position (`src/adabasic/syntax_nongoal.ml:91-96`, pattern `Some ("PRINT" | "INPUT") :: _`
  over the leading token), and this line leads with `CASE`. Same constructor-identifier
  shape as accepted CU-124 `CASE FaucetRedeemer` (verified on disk).
- No minting forms are used, so the known FC04-forms-under-v3-pragma composition failure
  does not arise (spending-only artifact). No `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*`
  builtins, no `*>` comments, no cross-language fragments.

### 3. Idiomaticity (quality) — PASS

- The artifact matches the accepted fail-closed family shape (CU-124, CU-144, CU-152 —
  all ACCEPT in `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`, read-only): provenance
  comment block, per-arm rationale comments, one REJECT message per distinguishable leg
  class, `CASE ELSE` for decode failure, net-relation sentence.
- Naming per ABA-17: `CONTRACT FamilyStablecoin` (short form like accepted
  `FamilyMultiSig`/`FamilyTokenAccount`), `VALIDATOR Machine` (CU-145 same subject family),
  `Ctx`, uppercase keywords, PascalCase constructor. Layout per ABA-18: apostrophe
  comments, one statement per line, four-space indent per level.
- The only structural novelty — two source legs collapsed into one arm — deviates from
  CU-142/CU-145's one-arm-per-constructor layout, but the deviation is (a) forced by the
  source's single-record redeemer (unlike those precedents' multi-constructor redeemers),
  (b) matched to accepted CU-124's single-record `CASE FaucetRedeemer` shape, and
  (c) recorded with justification in LIMITATIONS.md line 55. Not a finding.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md (adabasic sections) audited; no
overstatement, no missing limitation, no fake verification data found.

- Source sha256 claim (LIMITATIONS.md line 53): reproduced — `shasum -a 256` on the pinned
  source yields `3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c`, matching
  the corpus row's expected hash and SOURCE.md line 9.
- Artifact sha256: `a414e5a0538ca954c5f0fe11099b9fc2813bf4e752de6d4457b0e8e7bd8d0172`,
  matching the ask's declared hash.
- ~30 source line citations in the artifact comments spot-checked against the pinned file
  (all listed in §1 above) — all accurate.
- "closed lower bound per Interval.from" — verified true (see §1).
- "only SPENDING sanctioned (ABA-20)" — verified against the style-guide table.
- "no schema module for BankState resolves at this base" — verified: repo grep finds no
  BankState/Stablecoin schema anywhere in `src/` (only the fixture `VestingDatum` residual
  in `src/adabasic/residual_sc_legs.ml:33`).
- "parse route NOT run in this lane" (LIMITATIONS.md line 52) — disclosed, and the
  controller's VERIFICATION.md record is consistent with my own reproduction (see §6);
  no lane-claimed parse result exists to be fake.
- The artifact cites CU-142/CU-145 as "same-repo precedent" — these are same-wave W4
  siblings with reviews queued (per the unit's own karda cell), but the artifact never
  claims they are accepted, and every convention it borrows from them is independently
  established by accepted artifacts (dual-purpose purpose line = accepted CU-113
  `spending/minting (dual-purpose; built as spending)`; no-USES = accepted CU-144/CU-152;
  reviewer parenthetical = accepted CU-149 line 12, verified on disk). No honesty defect.
- Reviewer token left `queued` (never self-filled) — correct for a round-1 artifact
  (ABA-24(1)).

### 5. License/provenance (blocking) — PASS

Header (artifact :1-12) carries all required A1 fields with correct values: unit-id
`CU-150-plutus-apps-use-case-stablecoin`, corpus-row `CC-0150`, repo
`IntersectMBO/plutus-apps`, pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, path
`plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs`, source sha256 (verified above),
license `Apache-2.0` (matches the corpus row), base commit `2c2700dcc…`, date `2026-09-28`,
lane `w4-cu-0150-adabasic` (unit-based per ABA-24(2)), reviewer `queued` — correct for an
artifact not yet through an earlier review round. Apache-2.0 raises no A8 hygiene issue.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md (adabasic section, lines 29-33) records the command, exit 1, mechanical
  state `parse-rejected-route-prelock`, and the full first diagnostic line.
- Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.abas`
  → exit 1, diagnostic
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.abas:117:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to the recorded line. Line 117 of the artifact is `TARGET PlutusV3`.
- The rejection is the pre-lock route, not an artifact defect: the locked fixture itself
  fails the same route with the same code at its own TARGET line
  (`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
  → exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`),
  exactly the A6 scenario the style guide documents (`sections/adabasic.md:29-33`).

## A6 determination

`a6_confirmed = true`:
(a) every locked-surface form the artifact uses is authority-sanctioned (fixture, LD-A4
verbatim supplemental example, ABA-03/04/06/12/18 — each verified this session), and
(b) the parse failure is reproduced by me and logged in VERIFICATION.md.

## Checks run

1. `shasum -a 256` on the artifact and the pinned corpus source (both match the declared
   hashes).
2. `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1,
   `[ABAS-E2101]` at 117:1 (recorded diagnostic reproduced).
3. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, same code at 2:1 (route rejects the locked fixture; rejection is pre-lock
   evidence).
4. Read the pinned `Stablecoin.hs` in full; ~30 line-citations in the artifact comments
   verified against it.
5. Read `ValidityInterval.hs` from the pinned corpus repo; verified `from` is a closed
   inclusive lower bound (:53-54, :72-76).
6. Verified the LD-A4 SELECT CASE/REJECT supplemental example verbatim in
   `PHASE8-DESIGN-ACTIONS.html`.
7. Verified `INPUT` is not an adabasic lexer keyword and the INPUT/PRINT non-goal fires
   only at statement-start (`src/adabasic/syntax_nongoal.ml:91-96`).
8. Verified no BankState/Stablecoin schema module exists in `src/`.
9. Surveyed accepted adabasic artifacts via read-only `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
   (82 accepted) plus on-disk headers: no-USES (12 accepted incl. CU-144/CU-152),
   dual-purpose purpose line (CU-113/CU-116), reviewer `queued (…)` parenthetical
   (CU-149 :12 et al.), single-record CASE arm (CU-124) — all conventions this artifact
   follows are accepted precedents.
10. Compared structurally with same-repo siblings CU-142/CU-145 (same-wave, reviews
    queued — treated as context, not proof) and accepted CU-124/CU-137/CU-144/CU-152.

## What I did NOT check

- The unit's other four language artifacts (.cabol/.pascard/.karda/.clog) and the
  controller's pascard r1 gate fix — out of scope for this adabasic review.
- The outcome of CU-142/CU-145's own queued reviews (not yet in review-log.jsonl at the
  time of reading); they were used only as structural context, never as proof of sanction.
- The corpus-wide coverage/catalogue ledgers beyond the adabasic rows of review-log.jsonl
  (read-only, to identify accepted precedents); campaign ledger files were not modified.
- `dune`/`make` builds (forbidden by the ask); the parse binary at
  `_build/install/default/bin/adabasic` was used as-is and was current enough to reproduce
  the recorded diagnostic exactly.
- FC00–FC07 canonical example files directly (the artifact borrows no forms from them;
  the style guide's verbatim reproductions of the relevant FC lines were relied on).

## Findings

None blocking. One non-blocking observation for the record: the `CASE Input` arm's REJECT
message covers two source legs ("stablecoin or reservecoin step cannot be verified"); this
deviates from the one-message-per-leg layout of CU-017/CU-142/CU-145 but is forced by the
source's single-record redeemer (the legs are indistinguishable on this surface), follows
accepted CU-124's single-record arm shape, and is disclosed in LIMITATIONS.md line 55. No
action required.

# Senior review (W3 round 2 — FINAL) — CU-016-cardano-foundation-template-editable-nft × karda

**VERDICT: ACCEPT** (accepted-pending-route per rubric §5/A6) — **a6_confirmed: true**.

Both round-1 corrections were applied exactly (§1); the single round-1 blocking
finding (F-1, inverted Boolean Data encoding) is repaired and the repaired
statement is independently verified true by me against the vendored Scalus
library, the pinned version, and vendored Plutus (§2). A fresh scoring of all
six rubric classes on the current bytes found zero blocking and zero
quality findings (§3–§8); the revision introduced no new defects — the
revise commit's diff for this file is exactly the one corrected line
(`git diff b91113cfa^ b91113cfa -- <artifact>` shows a single hunk at
artifact `:107`, nothing else, and the working tree matches HEAD). Four
non-blocking observations are recorded for the controller (§9), none
requiring an artifact change. Per the L-5 verdict law this ACCEPT is final
at this round; the controller records it (A11/A12) and the artifact keeps
`reviewer: queued` until then (KRD-19(1)).

Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted.
Review date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified `git cat-file -t` →
commit; `git merge-base --is-ancestor … HEAD` → true). W3 review round 2
(campaign plan T-21/L-5; this is the second and final revise round).
Bias control honored: translator/reviser self-reports are not in the repo
and were neither requested nor reconstructed; `SOURCE.md`/`LIMITATIONS.md`
are controller-assembled and were audited against reality, credited as
proof of nothing. I was not the author of this artifact.

## 1. Round-1 corrections — verification on current bytes

Round-1 dossier: `reviews/w3-r1/CU-016-cardano-foundation-template-editable-nft-karda/REVIEW.md`
(REVISE, one blocking finding F-1 with two exact corrections).

1. **Artifact `:107` — applied-exactly.** Current bytes read "isSealed mirrors
   / the source's Boolean (true = Constr 1, false = Constr 0), which" — the
   exact replacement round-1 correction 1 specified, sentence otherwise
   unmoved (the "no single-tag constrType spelling" clause retained, as
   instructed). Proven surgical by git:
   `git diff b91113cfa^ b91113cfa -- examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.karda`
   → one hunk, `-/ the source's Boolean (true = Constr 0, false = Constr 1), which`
   → `+/ the source's Boolean (true = Constr 1, false = Constr 0), which`,
   no other change to the file; `git diff HEAD -- <artifact>` → empty.
2. **`LIMITATIONS.md` karda lane-uncertainty note (`:68`) — applied-exactly.**
   Current bytes: "Boolean datum-field encoding (true = Constr 1, false =
   Constr 0), per Scalus `ToData[Boolean]` and the Plutus `Bool` encoding;
   no accepted karda artifact attests a Boolean datum field, but that
   spelling is verified against library source, not assumed." — the exact
   replacement round-1 correction 2 specified, including the permitted
   promotion from "inferred, not attested" to verified (the git diff of the
   revise commit for LIMITATIONS.md shows precisely this sentence pair swap
   in the karda lane-uncertainty paragraph; the working tree matches HEAD).
   (LIMITATIONS is controller-assembled; the correction was supplied by the
   revise lane and landed controller-side — consistent with the round-1 note.)

## 2. F-1 substance — independently re-verified (not credited from round 1)

The repaired claim is true against the library the source compiles against:

- Pin: `…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/build.sbt:6`
  → `val scalusVersion = "0.18.2"` (read this session).
- Vendored Scalus `…/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToData.scala`
  (lines 18–30 read): `given ToData[Boolean] = (a: Boolean) => constrData(if a then 1 else 0, mkNilData())`
  → **true = Constr 1, false = Constr 0**.
- Same tree `…/builtin/Data.scala:30`: "Boolean encodes as `Constr(0, [])`
  for `false`, `Constr(1, [])` for `true`".
- `…/scalus/ea3f939bdc3b/CHANGELOG.md:897,956`: the Boolean/Plutus
  compatibility fix landed in 0.13.0 (2025-10-22) — before the 0.18.2 pin.
- Vendored Plutus `…/repositories/IntersectMBO/plutus/c3077e3665ff/plutus-tx/src/PlutusTx/Bool.hs:1-7`:
  re-exports Haskell Prelude `Bool` (`data Bool = False | True`) → False =
  constructor 0, True = constructor 1.

Artifact `:106-108` and `LIMITATIONS.md:68` now state the correct mapping.
The constructor tags are the source's datum ABI (policy-bearing literals,
rubric class 1); with the repair, no inverted literal remains.

## 3. Fidelity (blocking) — clean

Source read in full this session (199 lines; sha256 verified §10, check 2):
`…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`.
Dual-purpose `DataParameterizedValidator` (:49): minting policy (:58-112),
spending validator (:118-173), seed `TxOutRef` parameter as `Data` (:59).
The artifact states the expressible purpose (spending half) with the
minting half recorded as a gap — permitted by the ask's dual-purpose rule;
the recording is what I judged.

Every source obligation traced on the current bytes (all line citations
below re-checked against the source this session):

- Datum-required decode (:125) + own-input identification (:126) →
  combinator-owned (artifact `:26-30`; fixture comment
  `test/family/locked_fc01/family_vesting_claim.karda:9`).
- `SpendRedeemer` dispatch (:34-37, :135) → recorded inexpressible
  (artifact `:30-37`; LIMITATIONS karda §2 bullet 2; KRD-15(4)). The
  redeemer-blindness soundness argument (artifact `:32-37` — disjoint
  obligations, no common conjunct, no signer check) matches the source
  doc :44-46 (ownership by user-NFT possession, not signature).
- Spend arm: user-token presence (:137-141), continuation address +
  ref-NFT quantity (:143-148), inline datum (:150-152), sealed/unsealed
  branch (:154-160) → artifact `:39-51`, `:116-127`; LIMITATIONS karda
  bullets 3, 5 (KRD-15(5)/(6), KRD-07). All seven spend-arm error-string
  names in the lambda comment match the source verbatim (:190-196):
  MustPresentUserToken, MustReturnRefNft, ContinuationMustHaveInlineDatum,
  SealedNftImmutable, TokenIdImmutable, MustBurnRefNft, MustBurnUserNft.
- Burn arm: mint `quantityOf` exactly −1 both names (:162-169) → artifact
  `:53-55`, `:123-125`; LIMITATIONS karda bullet 4 (KRD-15(6)).
- CIP-67/68 name construction `000643b0`/`000de140` ++ tokenId
  (:175-180) → artifact `:56-60`; LIMITATIONS karda bullet 6 (KRD-12
  open-decision class). Labels and their roles (100 → reference, 222 →
  user) match source :175 comment.
- Minting endpoint obligations (:62-110) kept as contract, not code
  (artifact `:71-90`): seed one-shot failing closed on wrong index (:67),
  inline ref datum (:73-75), script-credential/policy-id match + exactly
  one ref NFT (:80-88), exactly one ref + one user minted over names
  derived from the datum token id (:77-78, :91-100), Burn forbids any
  positive amount under the policy (:107-110 — source `forall(_ <= 0)`),
  both-burned check living in the spend validator (source comment
  :105-106). Every citation re-checked accurate.
- Seed parameter gap with KRD-19 no-relocation rationale (artifact
  `:92-100`; LIMITATIONS karda bullet 7); re-verified myself that the
  spend endpoint's `param` copy (:118-124) is never read in the body
  (:125-173 contain no `param` use).
- Datum shape (:13-18): tag 0, fields tokenId, data, isSealed in source
  order (artifact `:102-105`); Boolean encoding now correct (§2).
- Net acceptance relation: strictly stronger — rejects every transaction
  (artifact `:66-69`; LIMITATIONS karda bullet 9) — accurate for the
  constant-`0b` body; KRD-17 net-relation law satisfied.

No missing, altered, or inverted policy-bearing literal, branch, operator,
or state transition; no silent simplification (A2); purpose preserved and
never swapped (A9).

## 4. Surface legality (blocking) — clean; A6 confirmed

Every code form sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256 verified
§10, check 5), the style guide (`sections/karda.md`), and the Phase 8
authority (`PHASE8-DESIGN-ACTIONS.html:1265-1272` — Karda freeze list:
module, top-level imports:, namespace resolution, constrType, cast,
spendingValidator, exportValidator; read this session):

- Slash comments only (artifact `:1-110`, `:114`, `:131-132`, `:138`) —
  fixture `:1,9,15`; KRD-02. The fixture's own comment texts are reused
  verbatim at `:131-132` and `:138`.
- `imports:`PlutusV3`ReferenceNftDatumV1;` (`:112`) — fixture `:2` shape;
  KRD-03(1), KRD-14 (module-qualified datum type; no inline declaration).
- Named pure policy lambda `editableNftLogic:{[tx;datum] … 0b };`
  (`:115-129`) — fixture `:3-7` shape; KRD-03(2). Constant-`0b` body is
  the KRD-17(b) fail-closed rung, chosen and recorded with the
  net-relation sentence; identical posture in accepted precedent
  (CU-040/CU-042 W1-r1, CU-006 W2-r1, CU-017 pilot — §8).
- `compiledValidator:PlutusV3.spendingValidator[ReferenceNftDatumV1.ReferenceNftDatum; editableNftLogic ];`
  (`:133-136`) — fixture `:10-13`; KRD-03(3); purpose by call site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (`:139`)
  — fixture `:16`; KRD-05.
- No invented syntax, no dossier/retired forms (KRD-13), no glyph syntax,
  no dot-path reads, no pre-lock layer mixing (KRD-01 — locked layer cited
  at `:15`), no cross-language leakage, no pseudo-imports, no embedded
  UPLC (A7). No minting entry and no FC04 forms — correct under KRD-15(2)
  (the recorded CU-084/CU-201 disposition); the W3 minting-teaching-forms
  caution (Context.Tx.MintsExactlyOne / AuthoritySpent) is not applicable
  to karda, which has no minting combinator in the frozen list.

Route behavior reproduced (evidence, not defect):
`_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.karda`
from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` —
byte-identical to `VERIFICATION.md:35` and to the style guide's recorded
baseline rejection of the locked fixture itself (sections/karda.md
verification note). **a6_confirmed: true** — (a) every locked-surface form
used is authority-sanctioned (above), (b) the parse failure is reproduced
by me and logged in VERIFICATION.md.

## 5. Idiomaticity (quality) — clean

Structurally identical to the accepted same-language template (CU-042
`.karda:60-95` and CU-006 `.karda`, both read this session): A1 provenance
block as slash comments (KRD-02), four-part locked skeleton (KRD-03),
lowerCamelCase `editableNftLogic`/`compiledValidator` (KRD-11),
per-redeemer obligation ledger inside the lambda comment ending in the
`0b` atom (KRD-07/KRD-17(b) — CU-042 `:76-93` pattern, matched),
datum-module paragraph in the EscrowDatumV1 pattern (CU-042 `:66-72`,
CU-006 `:96-101`), "kept as contract, not code" phrasing, explicit
net-acceptance sentence (KRD-17). Purpose token `spending/minting` (`:8`)
matches accepted CU-006 `:8` for the identical dual-purpose shape —
within-language consistent. No deviation from any accepted same-language
precedent found; no class-3 finding.

## 6. Honesty (blocking) — clean

Audited claims and outcomes (all tested this session):

- `VERIFICATION.md` karda gate (`:30-35`, re-gated post w3-r1-revise
  2026-09-28) — genuine; reproduced exactly by me (§4).
- Artifact source-line citations — all re-checked accurate (list §3);
  includes the previously wrong Boolean parenthetical, now correct (§2).
- "the spend endpoint's param copy, lines 118-124, is never read"
  (artifact `:98-99`) — verified against source :125-173.
- "no accepted karda artifact attests a Boolean datum field"
  (LIMITATIONS `:68`) — consistent with CU-042 (beneficiary,
  startTimestamp, duration, initialAmount — `:67-72`) and CU-006 (seller,
  highestBidder, highestBid, auctionEndTime, itemId — `:96-97`) read this
  session; and the claim is now properly hedged with the library-verified
  spelling, which I verified myself (§2).
- `ReferenceNftDatumV1` is the campaign product-library convention, not
  an in-repo file — `grep -rn 'ReferenceNftDatumV1' src/ test/` → no hits
  (run this session); matches the accepted CU-006/CU-042 module pattern.
- LIMITATIONS karda section (`:55-68`) exists, names every gap I found
  (minting endpoint, redeemer dispatch, traversal/mint views, isSealed
  branch, CIP-68 names, seed parameter, Boolean spelling), and states the
  net acceptance relation (A10) — no missing limitation.
- No overstated fidelity, no fake verification data, no silent
  simplification. The round-1 error is repaired; nothing new was
  overstated in the revision (the diff is one line, §1).

## 7. License/provenance (blocking) — clean

Artifact header `:1-12` carries: unit-id, corpus-row CC-0016, source-repo
cardano-foundation/cardano-templates, pinned commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source path, source sha256
`bb77f806…b2e59` (verified by me, §10 check 2; matches SOURCE.md:9),
license MIT (verified: `…/cbc86fc5d5a2/LICENSE:1-2` "MIT License /
Copyright (c) 2025 Cardano Foundation", read this session), purpose
spending/minting, base commit (verified ancestor of HEAD), date
2026-09-27, lane `w3-cu-0016-karda`, reviewer `queued` — correct for an
unaccepted artifact at this round per the ask and KRD-19(1); the
controller fills it after ACCEPT and records the review in the ledger
(A12; not my write). `SOURCE.md:35-39` matches the header (artifact path,
purpose spending/minting). Row identity cross-checked against
`waves/W3-selection.md:87` (CU-016, Editable NFT (Scalus), Mutable /
editable NFT, MIT, same repo::path). A8: MIT — no GPL/AGPL hygiene issue.

## 8. Same-round and prior-wave precedent (context; all confirmed)

- CU-006 × karda (W2 r1 ACCEPT) — same repo/commit, same dual-purpose
  `DataParameterizedValidator` shape, same fail-closed + mint-as-contract
  + parameter-gap disposition; header read this session (`:1-12`).
- CU-042 × karda (W1 r1 ACCEPT) — KRD-17(b) ledger + `0b` template;
  read this session (`:60-95`).
- CU-040/CU-017/CU-084/CU-201 × karda — accepted round-1 per their
  dossiers (cited by the artifact; not re-opened this session beyond
  CU-042/CU-006 above).

## 9. Non-blocking observations (for the controller; no artifact change)

- O-1: `LIMITATIONS.md:64` typo "highestBidger" (the CU-006 field is
  `highestBidder`; the artifact `:110` spells it correctly).
  Controller-assembled file; cosmetic.
- O-2 (carried from round 1): mint-arm error strings described
  functionally but not named in the header contract, while all seven
  spend-arm strings are named; presentation-only (no trace facility,
  CU-201 precedent).
- O-3 (carried from round 1): `ExpectedScriptCredential` (:128-130)
  subsumed in the recorded own-input traversal view family (KRD-15(5));
  adequate as recorded.
- O-4: `SOURCE.md:15` "120/120 provenance_ok" is a controller-wide claim
  not per-cell verifiable by me; this cell's provenance passed my own
  sha256 check (§10).
- O-5: purpose-token order (`spending/minting` here and in CU-006 karda;
  `minting+spending` in the cardalog sibling; `spending` in
  pascard/adabasic) — controller reconciles per unit; within-language
  consistent. Unit mtimes (`ls -la`: `.karda` Sep 28 13:15, `.abas`
  Sep 28 13:10, LIMITATIONS.md Sep 28 14:01) are consistent with the
  W3 revise round; authorship attribution of the `.abas` file remains
  the round-1 note (not independently verifiable, harmless).

## 10. Checks run (all executed by me this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `2f7495c696818416f203e6ea3b7cac72bd1f00d4a6cab32dbee6c83da0abb659` (matches the ask; the round-1 sha `00d4794a…` differs, consistent with the one-line revision).
2. `shasum -a 256` on the corpus source → `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` (matches ask / SOURCE.md:9 / artifact `:6`).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. `git cat-file -t 2c2700dc…` → commit; `git merge-base --is-ancestor 2c2700dc… HEAD` → true.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (matches sections/karda.md:5).
6. `git diff b91113cfa^ b91113cfa -- <artifact>` → single one-line hunk (§1); `git diff HEAD -- <unit dir>` → empty (no uncommitted drift).
7. Read in full: corpus source (199 lines), artifact (139 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`, `sections/karda.md`, locked fixture, round-1 REVIEW.md, CU-042/CU-006 karda artifacts.
8. Spot-checks: `build.sbt:6` (scalus 0.18.2); vendored Scalus `ToData.scala` (Boolean given), `Data.scala:30`, `CHANGELOG.md:897,956`; vendored Plutus `PlutusTx/Bool.hs:1-7`; `…/cbc86fc5d5a2/LICENSE:1-2`; `waves/W3-selection.md:87`; `PHASE8-DESIGN-ACTIONS.html:1265-1272`; `grep -rn 'ReferenceNftDatumV1' src/ test/` → no hits; `ls -la` of the unit directory.

## 11. Not checked / not run

- Translator/reviser self-reports — not in the repo, not requested or
  reconstructed (bias control, plan §9).
- Campaign ledgers (`coverage.jsonl`, `units.jsonl`, `review-log.jsonl`,
  etc.) — not present at the paths the hard laws name under
  `lode/language-family/corpus-translation-2026-09-17/`; no ledger read
  or written by me.
- The other four language artifacts in the unit directory — out of scope
  (karda cell only); their VERIFICATION.md gate lines were read as
  context but not re-run.
- No corpus code executed; no `dune build`/`make` run (forbidden); none
  needed — the `karda` snapshot binary was present and ran.
- The datum module's eventual product-library spelling — does not exist
  at the base commit (campaign convention; grep above); only the
  artifact's description of it was audited.
- Other W3-r2 sibling reviews — only the cabol dossier directory exists
  so far; no karda w3-r2 precedent was available or consulted before
  forming this verdict.

## 12. Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max. Review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md) after the Kimi allowance was exhausted; reviewer
never the author. Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2 (final).

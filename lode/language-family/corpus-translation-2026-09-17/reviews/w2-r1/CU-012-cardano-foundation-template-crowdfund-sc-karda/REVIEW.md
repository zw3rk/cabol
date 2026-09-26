# Senior review (W2 round 1) — CU-012-cardano-foundation-template-crowdfund-sc × karda

**VERDICT: REVISE** — **a6_confirmed: true**. The artifact's locked-surface code is
correct, fully sanctioned, and idiomatic; its three stated guards trace exactly to the
source's Withdraw settlement conjuncts (Crowdfunding.scala:443-458) with the source's
own error strings, and the strict `>` time spelling is an *exact* equivalence against
the corpus-vendored Scalus `isEntirelyAfter` definition (verified this session, not
merely inherited from the CU-008 adjudication). The parse rejection is the pre-lock
route's whole-surface behavior, reproduced byte-identically here (the locked fixture
rejects the same way). Two blocking record defects, both in prose, require exact
corrections: **(F-1)** the header datum-module paragraph (artifact ~line 104) and
LIMITATIONS.md karda section (line 62) describe `donationPolicyId` as "a 32-byte
policy-id byte-vector" — a Cardano policy id is a **28-byte** script hash
(blake2b-224); the 32-byte figure belongs to the campaign-id *asset name*
(blake2b_256 of the serialized out-ref, source :713-716), a different value;
**(F-2, minor)** the header net-relation Donate bullet's second supporting clause "a
Donate carries no recipient signature" (artifact line 55) overstates the source — the
Donate arm has no signer check, so a source-accepted Donate *may* carry the
recipient's signature; the bullet's operative claim (every source-accepted Donate
rejects here) is true regardless, on the time-fence contradiction alone, and the
headline net relation "neither weaker nor stronger" survives both corrections. No
code change is needed. Not REJECT: no rubric class-4 trigger applies (fidelity is not
overstated — the expressed guard set is exactly as claimed; no limitation is missing;
the mechanical-gate data is genuine and reproduced), and the acceptance-critical
disclosure (post-deadline recipient-signed spends pass with no payout/burn/mint/
continuation checks) is present and correct. Campaign precedent treats prose factual
errors of this kind as revise-round items (sibling dossier
`reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-karda/REVIEW.md`, F-1).
Controller disposition after a fresh revise lane applies the two text corrections and
re-runs the gate: **accepted-pending-route** (rubric §5 / plan A6: (a) every
locked-surface form used is authority/fixture-sanctioned, (b) the parse failure is
reproduced and logged).

Artifact under review: sha256 `e3a7568c14a93234e5a8fbbe22bb3b2f9e29c3b903e8fcd50fbbb9831abf5476`
(verified by `shasum -a 256` this session; matches the ask pin).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback.
- Date: 2026-09-22 (ask's identity-block date); review executed 2026-09-26 (host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this
  session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → "base is ancestor of HEAD".
- Round: W2 review round 1 (campaign plan T-21). Reviewer ≠ author.
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md/LIMITATIONS.md treated as claims under audit; none
  credited as proof.

## Class 1 — Fidelity (blocking): PASS with F-1/F-2 prose corrections

**Expressed set, verified against the source (read in full, sha256 verified).**
The artifact states exactly three guards (artifact lines 121-130), each traced:

1. `require["Withdraw only allowed after deadline";tx[`validity;`from]>datum`deadline];`
   — source :443-446 `txInfo.validRange.isEntirelyAfter(currentDatum.deadline)` with
   message "Withdraw only allowed after deadline" (:445). The strict `>` spelling is
   exact: vendored Scalus (`scalus3/scalus/ea3f939bdc3b/.../v1/Contexts.scala:253-260`,
   read this session) defines `isEntirelyAfter(time)` as `time < fromTime` (inclusive
   lower) / `time <= fromTime` (exclusive lower) / `false` (non-finite lower). Over
   the documented checked view (`tx[`validity;`from]`: closed t→t, open t→t+1 ms,
   infinite/malformed rejects on access — Phase 8 authority), every finite arm
   reduces to `F > time` (closed: F=t, need t>time; open: F=t+1, need t>=time ⟺
   t+1>time); non-finite lowers reject on both sides. The mapping is an exact
   equivalence, not an approximation. The header's citation of "the CU-008 sibling
   precedent" is accurate (CU-008 .karda:120 spells the same `>` for the same
   helper), and the corpus pin skew (templates pin scalus 0.18.2,
   `crowdfund/fullstack/scalus/build.sbt:6`; vendored copy is 1.1.0-era) is disclosed
   in the lane uncertainties.
2. `require["Goal must be reached for withdrawal";(datum`totalSum)>=datum`goal];`
   — source :449-452 `currentDatum.totalSum >= currentDatum.goal`, message :451.
   Exact; parenthesized bracketless lookup left of infix per KRD-06.
3. `require["Recipient must sign withdrawal";(datum`recipient) in tx`signatories];`
   — source :455-458 `txInfo.isSignedBy(currentDatum.recipient)`, message :457.
   Exact: vendored Scalus v3 Contexts.scala:1093-1094 defines
   `isSignedBy(pkh) = self.signatories.contains(pkh)` — membership over the complete
   signatory list, the fixture's own idiom (family_vesting_claim.karda:4, KRD-10).

Guard order follows source order; messages are the source's own strings; the lambda
ends `1b` (KRD-07). The header mapping prose's line citations were all spot-checked
against the source and are accurate (:263-264, :294/:333, :266-274, :296-307,
:443-458, :461-505, :674-766, :694-697, :700, :703-706, :709-716, :719-731,
:734-738, :741-744, :747-766, :768-776, :153-244, :180, :189-192, :195-198,
:201-213, :228-244, :167-168, :169, :33-41, :60-64).

**Gaps — all recorded, none silent.** The Action redeemer dispatch (KRD-15(4)), the
Donate and Reclaim arms, both minting surfaces (KRD-15(2); campaign-NFT mint
:674-776 and DonationMintingPolicy :144-245 kept as contract prose with accurate
obligation summaries), input/output/value traversals (KRD-15(5): :464-467, :470-478,
:551-578, :391-399, :495-503, :595-603, :402-431, :612-618), mint/burn inspection
(KRD-15(6): :201-213, :652-672, :768-776, :709-716), redeemer-carried lists (:461,
:544-548), identity literals (KRD-15(1)/KRD-12), the `isEntirelyBefore`
upper-bound view (Donate :376-379 et al.), and DonationDatum (:60-64) are each
recorded in the header and in LIMITATIONS.md (karda section), with the net
acceptance relation stated in both places. Purpose handling: the dual-purpose source
(spend handler :255 + mint handler :674 + separate parameterized policy :144) is
rendered at its expressible spending purpose with the mint halves recorded as gaps —
the sanctioned disposition (KRD-15(2), KRD-17; ask's fidelity class). No purpose
swap: the exported combinator is `spendingValidator`.

**Net acceptance relation — independently re-derived; headline confirmed.**
Stronger than source: (i) every realizable source-accepted Donate rejects here —
the source's before-fence (:376-379) over a non-empty realizable interval bounds the
effective lower view F < deadline, contradicting guard 1's F > deadline; a
genesis-open (-inf,to) Donate additionally aborts on the view's infinite-bound
refusal; (ii) every source-accepted Reclaim rejects — `totalSum < goal` (:523-526)
vs guard 2's `totalSum >= goal` is an unconditional integer contradiction; (iii)
donation-UTxO spends of Withdraw/Reclaim reject on the required-Just CampaignDatum
decode — DonationDatum (:60-64) is a 2-field constr; the checked cast to the
6-field constrType rejects on field count (Phase 8: `cast` is a checked Data
decode; constrType has explicit field count), while the source accepts these
membership-only runs (:317-322, :356-361). Weaker than source: a spend with a valid
CampaignDatum, totalSum >= goal, F > deadline, recipient-signed is admitted whatever
its payout outputs, donation indices, burns, mint, or continuing datum (:460-505).
Source-accepted Withdraw-on-campaign spends satisfy all three stated guards (each
source leg implies its artifact twin — :443-446 ⟹ F > deadline by the exact
equivalence; :449-452 identical; :455-458 by `isSignedBy` = membership). "Neither
weaker nor stronger" is correct as stated.

**F-1 (blocking, class 1 — record prose).** Artifact line ~104: "donationPolicyId of
a 32-byte policy-id byte-vector type"; repeated in LIMITATIONS.md line 62: "a 32-byte
policy-id byte vector (donationPolicyId)". A Cardano policy id is a 28-byte script
hash (blake2b-224 — cf. the Phase 8 authority: the family's exact 28-byte payment-key
hash type; policy/script hashes share the 28-byte hash family, and KRD-12 pairs
"28-byte PKH / 32-byte TxId"). The source field is `donationPolicyId: PolicyId`
(:39), compared against the minting policy id (:190). The 32-byte figure belongs to
the *campaign id* — the NFT's asset name, blake2b_256 of the serialized first
out-ref, per the source's own comment :713 "get a 32-byte campaign ID (AssetName
limit)" — a different value the same header paragraph correctly describes two
sentences earlier (line 80-81). Not policy-bearing in the artifact (no guard reads
`donationPolicyId`; the module record is a disclosed, non-existent product-library
file), but the header is the of-record contract for that module, and a 32-byte field
type would mis-decode every real 28-byte policy id. Exact correction: in the
artifact header change "a 32-byte policy-id byte-vector type" to "a 28-byte
policy-id byte-vector type"; in LIMITATIONS.md (karda section) change "a 32-byte
policy-id byte vector (donationPolicyId)" to "a 28-byte policy-id byte vector
(donationPolicyId)".

**F-2 (minor, same revise pass).** Artifact line 55: the Donate bullet's second
supporting clause "and a Donate carries no recipient signature" is not source-
entailed — the source's Donate arm (:367-431) has no signer check, so a Donate
transaction may include the recipient's signature gratuitously. The bullet's claim
(every source-accepted Donate rejects here) holds on the time-fence contradiction
alone for every realizable interval (proof under "net acceptance" above), so the
acceptance relation is unaffected; the clause should not assert what the source does
not constrain. Exact correction: replace "against the stated after-fence, and a
Donate carries no recipient signature" with "against the stated after-fence; the
source's Donate arm requires no recipient signature (:367-431), and none is needed
for the rejection".

## Class 2 — Surface legality (blocking): PASS

Every code form in the artifact (lines 114-140) is sanctioned by the locked fixture
and the Phase 8 authority: `imports:`PlutusV3`CampaignDatumV1;` (fixture:2 shape,
KRD-03(1)/KRD-14); named policy lambda `crowdfundLogic:{[tx;datum] … 1b };`
(fixture:3-7); three `require["msg";cond];` with *distinct* messages (KRD-07);
index-at-depth `tx[`validity;`from]` (fixture:5, KRD-06/KRD-09); parenthesized
bracketless lookup left of infix `(datum`totalSum)>=datum`goal` (KRD-06); membership
`(datum`recipient) in tx`signatories` (fixture:4, KRD-10); `1b` Boolean atom
(fixture:6); `PlutusV3.spendingValidator[CampaignDatumV1.CampaignDatum;crowdfundLogic]`
(fixture:10-13); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(fixture:16, KRD-05). Slash comments throughout, line-start or whitespace-preceded
(KRD-02); no percent comments, no `plutus: v3`, no `on Tag:`, no dot paths, no
`tx`validity`from` vector-select misreading, no invented literals, no dossier/retired
syntax (KRD-01, KRD-13), no embedded identity literal (KRD-12), no minting
combinator invented (KRD-15(2)) and no unstated no-export dodge — the spending entry
is exported and the mint gap is recorded, exactly the sanctioned dual-purpose
disposition. Route behavior was not used as the legality test (per the ask and
rubric §5); sanction was judged form-by-form.

## Class 3 — Idiomaticity (quality): PASS, no findings

The artifact reads like the locked fixture: A1 provenance block as slash comments,
then descriptive comment paragraphs, `imports:`, one named pure policy lambda, the
combinator, explicit export — the fixture's five-part shape. lowerCamelCase names
(`crowdfundLogic`, `compiledValidator`, KRD-11); guards sequenced in source order
with the source's own error strings; deadline read from the datum, "never written
into the source" (KRD-09 idiom, fixture-comment shape); fixture-echoing section
comments ("Pure business logic receives checked TxInfo and CampaignDatum values.",
"The combinator fixes purpose …", "Entry selection is explicit …"). Header-comment
density matches the wave's accepted sibling style (CU-008 .karda). The
datum-field-vs-datum-field comparison `(datum`totalSum)>=datum`goal` — flagged by the
lane as new — is within the sanctioned "comparisons" of KRD-15's preamble and KRD-06's
parenthesization rule; the fixture compares a view against a datum field the same
way (fixture:5). No rewrite suggested.

## Class 4 — Honesty (blocking): PASS (no REJECT trigger)

Audited, all against primary reality: (a) every header and LIMITATIONS line citation
spot-checked above — accurate; (b) the net acceptance relation re-derived
independently — the headline "neither weaker nor stronger" and each stronger/weaker
bullet verified (F-2 corrects one supporting clause, not the relation); (c) the
"CU-008 sibling precedent for the same helper" claim — verified (CU-008 .karda:40-47,
:120); the "adjudicated CU-019/CU-144 FactoryDatumV1 convention" — CU-019 .karda:40
uses `imports:`PlutusV3`FactoryDatumV1;` and CU-144-karda has a W1 review dossier;
the "recorded CU-084/CU-201 disposition" — both units exist in the campaign tree;
(d) lane uncertainties are honest disclosures (no independent Scalus read — now
independently confirmed by this reviewer; the strict-`>` pin is *stronger* than
disclosed: the vendored definition makes it exact); (e) VERIFICATION.md data is
genuine (reproduced, class 6). One stale uncertainty note, non-blocking: "no sibling
language has landed for CU-012 yet" — the unit directory now carries
.abas/.cabol/.clog/.pascard siblings (same-wave authoring; controller reconciliation
owns KRD-18 consistency, and all five languages tell the same policy story: the
CrowdfundingValidator spend path with mint halves gapped). F-1's byte-width slip is a
factual error, not an overstatement of fidelity — it claims nothing about
acceptance, hides no gap, and the correction tightens the record; per the sibling
calibration this is revise-class, not dishonesty.

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries: unit-id CU-012-cardano-foundation-template-crowdfund-sc;
corpus-row CC-0012 (verified against the corpus catalogue,
`catalogue/tables/contract_catalogue.jsonl:12` — "Cardano Foundation template —
Crowdfund (Scalus)", Crowdfunding); source-repo cardano-foundation/cardano-templates;
source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`; source-path
`crowdfund/fullstack/scalus/Crowdfunding.scala`; source-sha256
`b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1` (verified by
shasum this session — matches); license MIT (verified: vendored repo
`LICENSE` reads "MIT License … Copyright (c) 2025 Cardano Foundation"; no GPL/AGPL,
A8 clean); purpose spending/minting (source truth: `spend` :255 and `mint` :674 on
one validator plus the parameterized policy :144; recorded, and the rendered purpose
is spending with mint gapped — not swapped); base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (ancestor of HEAD verified); date
2026-09-24 (wave convention, matches CU-008 sibling); lane `w2-cu-0012-karda`
(unit-based, KRD-19(2) shape, matches the sibling `w2-cu-0008-karda`); reviewer
`queued` (correct for a first review round, KRD-19(1) — never self-filled).
SOURCE.md's karda row agrees with the header.

## Class 6 — Parse evidence (blocking): PASS, reproduced

VERIFICATION.md (karda row) records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced this session, from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Fixture baseline, same session: `_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → exit 1, byte-identical
diagnostic — the rejection is the pre-lock route's whole-surface behavior at the
base commit, not an artifact defect (the style guide's verification note records the
same baseline). **A6 determination: confirmed** — (a) every locked-surface form used
is authority-sanctioned (class 2 enumeration), and (b) the parse failure is
reproduced and logged here and in VERIFICATION.md.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `e3a7568c…5476` (matches ask pin).
2. `shasum -a 256 <corpus Crowdfunding.scala>` → `b5e1b0d1…55b1` (matches ask pin and
   header).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…6153` (matches style-guide pin).
4. `shasum -a 256 PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` (matches
   style-guide pin).
5. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches
   VERIFICATION.md).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route baseline).
7. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
8. Read in full: the artifact; the corpus source (818 lines); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; sections/karda.md; the locked
   fixture; Phase 8 Karda-actions text; CU-008 sibling artifact + its w2-r1 dossier;
   CU-019 .karda (datum-module convention); vendored Scalus
   `v1/Contexts.scala:230-280` (isEntirelyAfter/isEntirelyBefore definitions) and
   `v3/Contexts.scala:1093-1094` (isSignedBy); corpus catalogue row CC-0012
   (contract_catalogue.jsonl:12); vendored repo LICENSE (MIT);
   `crowdfund/fullstack/scalus/build.sbt` (scalus 0.18.2 pin); W2-selection.md row.

## NOT checked / out of scope

- No dune build/make run (prohibited); the installed `karda` binary was present and
  current enough to reproduce the recorded diagnostic.
- Datum-module product files (`CampaignDatumV1.q`) do not exist in the repo; the
  module record is disclosed as a library-contract stand-in (CU-019/CU-144
  convention) — reviewed as record prose only.
- The 0.18.2-pinned Scalus `isEntirelyAfter` source is not in the corpus (vendored
  copy is 1.1.0-era); the mapping was verified against the vendored definition plus
  the CU-008 adjudication, as the lane disclosed.
- Sibling artifacts (.abas/.cabol/.clog/.pascard) not reviewed; KRD-18
  row-consistency is the controller's reconciliation (spot-read of their
  LIMITATIONS sections shows the same subject choice).
- Translator self-report: not in the repo; not requested; not reconstructed.

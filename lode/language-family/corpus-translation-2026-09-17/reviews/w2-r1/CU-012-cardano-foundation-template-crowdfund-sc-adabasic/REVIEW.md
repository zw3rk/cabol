# VERDICT: REVISE — CU-012-cardano-foundation-template-crowdfund-sc × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-26 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to
  exist: `git cat-file -e 2c2700dcc…` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …", commit date 2026-09-26), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas`
  sha256 `326a60367f514956cab9e6b81714a1fd1babc6bf7ac8337cf829cf7ab28d3419` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for `accepted-pending-route`
  **once the two header corrections below are applied**; the corrections touch only apostrophe
  comment lines 10–11, so this A6 confirmation carries over to the corrected bytes provided the
  policy body (lines 83–154) is not otherwise changed.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-012-cardano-foundation-template-crowdfund-sc-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`cat-file`, `log`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  The campaign ledger (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`) was **read** only,
  to audit header↔ledger consistency per ABA-24(2) and the W1-r1/W2-r1 precedent.

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a sanctioned locked-surface
translation of the Cardano Foundation Scalus Crowdfund template's spending arm —
`Donate` failed closed (ABA-22 rung b) with every source leg of Crowdfunding.scala:262–283 and
:367–431 enumerated as a gap, `Withdraw` and `Reclaim` with their expressible regime legs rendered
exactly in source order (strict post-deadline lower bound grounded line-by-line against the pinned
Scalus library copy; goal reached / not reached with the source's exact `>=` / `<` operators;
recipient-signature membership) and then failed closed because neither kept pair bounds a payout,
`Create` rejected with the source's own message (:363–364), totality via `CASE ELSE` with the
LD-A4-byte-identical message, donation-UTxO validator runs honestly disclosed as rejecting at the
DIM, both mint surfaces recorded as purpose capability gaps per the campaign rule, and the net
acceptance relation ("strictly stronger — the artifact accepts no spends") stated accurately in
both the artifact header and LIMITATIONS.md. The parse gate reproduces byte-for-byte. The verdict
is REVISE **only** for two class-5 (license/provenance) header-data defects, the same wave-wide
pair the W2-r1 CU-008-adabasic review (same wave, same reviewer model, same shape) issued: (F-1)
the header lane id `w2-cu-0012-adabasic` does not match the coverage.jsonl lane
`w2-cu-012-adabasic` (ABA-24(2): lane ids match coverage.jsonl); (F-2) the header date
`2026-09-24` contradicts the unit's SOURCE.md (Translation date 2026-09-26), VERIFICATION.md
(date 2026-09-26), the coverage.jsonl row (`"date": "2026-09-26"`), and the W2 authoring commit
date (2026-09-26). Both are one-token comment-line edits (artifact lines 10–11); both are
wave-wide across W2 (my sweep: all 24 W2 adabasic headers carry the four-digit
`w2-cu-0NNN` lane shape and date 2026-09-24), so the controller may prefer one mechanical
sweep + re-gate — but per L-5 this artifact's correction goes to a fresh lane with these notes.
No body change is requested; any body "correction" would be wrong.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`…/cardano-templates/cbc86fc5d5a2/crowdfund/fullstack/scalus/Crowdfunding.scala` (818 lines),
sha256 `b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1` — my own
`shasum -a 256` matches the dispatch value, the artifact header (line 6), and SOURCE.md (line 9).

Every policy-bearing element of the source is either traceable in the artifact or recorded in
LIMITATIONS.md; nothing is silently simplified:

| Source element (Crowdfunding.scala line) | Disposition | Evidence |
|---|---|---|
| CampaignDatum declaration (:33–41: totalSum, goal, recipient, deadline, withdrawn, donationPolicyId) | rendered as the decoded datum via a stand-in schema module | `USES CampaignDatumV1` (artifact:85) + `DIM CampaignState AS CampaignDatum = Ctx.Datum` (artifact:94); schema note disclosed in header lines 75–81 and LIMITATIONS uncertainty 3; six-field shape and PascalCase field names match the source fields |
| DonationDatum (:60–64: donor, amount) | no artifact datum; donation-UTxO runs reject at the campaign decode | artifact comment lines 39–48 and 90–93; LIMITATIONS entry 8 — instance/trust deviation disclosed, net relation consequence stated |
| Action enum (:76–129: Create/Donate/Withdraw/Reclaim with payload fields) | constructor selection rendered; payload fields recorded gap | `SELECT CASE REDEEMER` with `CASE Donate/Withdraw/Reclaim/Create` + `CASE ELSE` (artifact:96–152); payload unreachability recorded in LIMITATIONS entry 3 (ABA-20 row 2 — verified against sections/adabasic.md:289) |
| spend() ignores its datum argument (@annotation.unused, :256) and re-reads the spent output's inline datum under a script-credential requirement (:266–274, :296–307, :335–346) | rendered at the sanctioned surface boundary | header comment lines 34–39; LD-A3 DIM semantics (presence + typed decode, reject on missing/malformed — verified verbatim in PHASE8-DESIGN-ACTIONS.html `id="ld-a3"`); the Spending context's datum IS the spent output's datum |
| Donate arm (:262–283) + handleDonateSpend (:367–431): input-index self-guard (:263–264), isEntirelyBefore fence (:376–379), amount > 0 (:382), continuing-datum equality totalSum+amount (:385–399), donation output at script address with lovelace/token (:402–421), inline DonationDatum amount (:424–431) | fail-closed `REJECT "donation cannot be verified"` (artifact:108), ABA-22 rung b; every leg enumerated in artifact comment lines 98–107 with per-leg line cites | each cited line verified against the source (self-guard :263–264 ✓, fence :376–379 ✓, amount :382 ✓, datum equality :385–399 ✓ incl. `totalSum + amount` at :392 ✓, donation output :402–421 ✓, DonationDatum :424–431 ✓); all touch inputs/outputs/values/mint/redeemer-payload/upper-bound/datum-arithmetic — none expressible (ABA-20 rows; ABA-08 sanctions only Signers/ValidityStart/Datum); LIMITATIONS entries 3–6 |
| Withdraw campaign run (:285–316) + handleWithdrawSpend (:434–505): isEntirelyAfter deadline (:443–446), totalSum >= goal (:449–452), isSignedBy recipient (:455–458) | **rendered exactly, in source order** | `REQUIRE Ctx.ValidityStart > CampaignState.Deadline` (artifact:115); `REQUIRE CampaignState.TotalSum >= CampaignState.Goal` (artifact:116) — operator `>=` exact; `REQUIRE CampaignState.Recipient IN Ctx.Signers` (artifact:117). Grounding **verified**: v3 Contexts.scala:1093–1094 is exactly `def isSignedBy(pubKeyHash)… = self.signatories.contains(pubKeyHash)`; v1 Contexts.scala:253–259 is exactly `isEntirelyAfter` (`Finite(fromTime)` → inclusive `time < fromTime`, exclusive `time <= fromTime`; non-finite → false); v3 Contexts.scala:15 is exactly `import scalus.cardano.onchain.plutus.v1.*`; exactly ONE `def isEntirelyAfter` exists in the pinned tree (my tree-wide grep). Under LD-A3's `Ctx.ValidityStart` (closed t′→t′, open t′→t′+1 ms, non-finite rejects) both finite arms reduce to `F > t` — hence `>` and not `>=`, the ABA-21 pinned-helper method |
| Withdraw dropped legs: campaign-NFT presence (:296–307, :612–618), strictly-ascending donationInputIndices (:461, helper :625–632), lovelace fold (:464–467), recipient payout output (:470–478), token burns (:481, :652–672), full-vs-partial continuation datum (:484–505) | recorded gaps; arm fails closed | artifact comment lines 118–126 (each line cite verified ✓); LIMITATIONS entries 4–5; fail-closed justification stated: "A recipient-signed post-goal spend could still move the pot anywhere, so the arm fails closed (ABA-22 rung b)" (artifact lines 124–126) |
| Withdraw donation-UTxO run (:317–322: membership in donationInputIndices) | rejects at the DIM; recorded | artifact comment lines 39–48; LIMITATIONS entry 8. Accurate: the surface exposes one typed decode (LD-A3), no way to distinguish run kinds, and the membership leg needs redeemer payload + input indexing (both unsanctioned) |
| Reclaim campaign run (:324–355) + handleReclaimSpend (:508–605): isEntirelyAfter deadline (:517–520), totalSum < goal (:523–526) | **rendered exactly, in source order — and no signer leg invented** | `REQUIRE Ctx.ValidityStart > CampaignState.Deadline` (artifact:132); `REQUIRE CampaignState.TotalSum < CampaignState.Goal` (artifact:133) — operator `<` exact. The source's Reclaim has NO signature requirement (its anti-theft property is the per-donor refund fold); the artifact correctly adds none |
| Reclaim dropped legs: ascending indices (:529), equal-length + distinct reclaimerOutputIndices (:544–548, helper :640–645), per-donation exact-lovelace donor refunds (:551–578, V009), burns (:581), continuation (:584–605) | recorded gaps; arm fails closed | artifact comment lines 134–143 (each line cite verified ✓ — :544–547 length require, :548 requireDistinct call, :640–645 helper def, :551–578 zip fold with `reclaimerOutput.value.getLovelace === utxoLovelace` at :572–575); LIMITATIONS entries 4–5; fail-closed justification stated (artifact lines 140–143) |
| Reclaim donation-UTxO run (:356–361) | rejects at the DIM; recorded | same disclosure as Withdraw donation run ✓ |
| Create as spend (:363–364: explicit fail) | **rendered exactly** | `REJECT "create action is only valid for minting"` (artifact:147) — message matches the source string "Create action is only valid for minting" |
| Redeemer decode totality (:261: `redeemer.to[Action]` fails on any other data) | rendered | `CASE ELSE REJECT "unsupported redeemer"` (artifact:148–151) — byte-identical to the LD-A4 supplemental example string |
| CrowdfundingValidator.mint arm (:674–776: Create→handleCreateMint :686–766 incl. blake2b_256(serialiseData(first input outRef)) campaign id :709–716, one-NFT census :719–722, one-token-type census :725–731, single script output :734–738, NFT-in-output :741–744, initial datum :747–766; other redeemers burn-only :768–776) | purpose capability gap, recorded | header comment lines 26–32 (line cites :674–684/:686–766/:768–776 all verified ✓); LIMITATIONS entry 1 (ABA-20 row 1 — only SPENDING CONTEXT sanctioned, verified at sections/adabasic.md:288) |
| DonationMintingPolicy script (:143–245: parameterized donation-token mint/burn) | purpose capability gap, recorded | header comment lines 30–32; LIMITATIONS entry 2 (cites :144–245 ✓) |
| Off-chain/blueprint scaffolding (CrowdfundingContract :784–797, DonationMintingContract :800–817) | not translated — host-language Contract/Blueprint metadata, no on-chain policy (A7) | consistent with the W2-selection note for this unit (waves/W2-selection.md:70: "Off-chain CrowdfundingEndpoints.scala is not translated") and with every accepted sibling unit; not a policy-bearing element |
| Net acceptance relation | **honestly stated, accurate** | header lines 64–73: "the artifact accepts no spends at all, while the source accepts correctly formed Donate, Withdraw and Reclaim transactions (and their donation-UTxO runs), so the artifact is strictly stronger than the source"; LIMITATIONS entry 9 repeats it. Verified against the trace above: every CASE path ends in REJECT |

Dual-purpose handling follows the campaign rule (expressible purpose rendered, mint surfaces
recorded as gaps — judge the recording, not the gap): the recording is thorough and accurate in
the header comment (lines 26–32), LIMITATIONS entries 1–2, and SOURCE.md line 20.
**No class-1 finding.**

## 2. Surface legality (blocking) — PASS (A6 forms all sanctioned)

Form-by-form sanction check (artifact read in full, 154 lines; authorities: locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` — sha256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified by me this
session, matching sections/adabasic.md line 9; Phase 8 authority LD-A2/LD-A3/LD-A4/FAM-1/FAM-2
sections extracted and read directly from `PHASE8-DESIGN-ACTIONS.html` via python html-unescape
this session):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyCrowdfunding` … `END CONTRACT` (:83, :154) | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` (:84) | fixture:2; LD-A3 table row verified verbatim; ABA-03 (locked spelling; the pre-lock route's rejection of it is the expected baseline behavior) |
| `USES CampaignDatumV1` (:85) | fixture:3 form (`USES VestingDatumV1`); module→type naming `CampaignDatumV1`→`CampaignDatum` mirrors fixture `VestingDatumV1`→`VestingDatum`; stand-in module disclosed in header lines 75–81 and LIMITATIONS uncertainty 3 (same accepted situation as CU-005's `AuctionDatumV1`, CU-007's `BetDatumV1`, CU-008's `ConfigV1` — no schema products resolve at base `2c2700d`). LD-A3: one module per line, no comma list — respected |
| `VALIDATOR Crowdfunding` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (:87–88, :153) | fixture:5–6,14; LD-A3; ABA-04 |
| `DIM CampaignState AS CampaignDatum = Ctx.Datum` (:94) | fixture:7; LD-A3 (`DIM … AS … = …` general typed-local form); ABA-07 |
| `SELECT CASE REDEEMER` / `CASE Donate` / `CASE Withdraw` / `CASE Reclaim` / `CASE Create` / `CASE ELSE` / `END SELECT` (:96–152) | LD-A4 supplemental example, verified verbatim in PHASE8-DESIGN-ACTIONS.html (`id="ld-a4"` block contains exactly `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12. Bare `REDEEMER` selection only — no payload binding attempted (ABA-20 row 2). Source constructor order preserved (Donate :262, Withdraw :285, Reclaim :324, Create :363) |
| `REQUIRE Ctx.ValidityStart > CampaignState.Deadline` (:115, :132) | fixture:11 form with `>`; ABA-21 strict-helper spelling; strictness grounded in pinned Scalus v1 Contexts.scala:253–259 (verified, §1) |
| `REQUIRE CampaignState.TotalSum >= CampaignState.Goal` (:116); `REQUIRE CampaignState.TotalSum < CampaignState.Goal` (:133) | **field-vs-field compare — adjudicated sanctioned (see below)** |
| `REQUIRE CampaignState.Recipient IN Ctx.Signers` (:117) | fixture:10 form; LD-A3 (`IN` ordinary typed membership; `Ctx.Signers` = `LIST OF PaymentKeyHash`); ABA-15 |
| `REJECT "donation cannot be verified"` (:108), `REJECT "withdraw cannot be verified"` (:127), `REJECT "reclaim cannot be verified"` (:144), `REJECT "create action is only valid for minting"` (:147), `REJECT "unsupported redeemer"` (:151) | LD-A4 supplemental (`REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"`); ABA-06 quoted message |
| apostrophe comments throughout (header lines 1–82, body rationale) | fixture:9; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected"); ABA-02/ABA-18 |

**Field-vs-field compare adjudication** (lane uncertainty 1 — the lane asked for reviewer
confirmation): `CampaignState.TotalSum >= CampaignState.Goal` / `<` compare two datum-bound
fields; my sweep of every campaign `.abas` confirms no sibling spells that exact shape (the lane's
disclosure is accurate). Sanction grounds: (a) the fixture's `REQUIRE` takes a typed Boolean
expression over a relational operator (`Ctx.ValidityStart >= ClaimDatum.Deadline`, fixture:11) and
the membership operator (fixture:10); (b) the Phase 8 authority's own supplemental example spells
a relational compare between two typed non-context names — `IF PAID_AMOUNT >= MINIMUM_PAID THEN`
(LD-A4 block, verified verbatim); (c) ABA-20's unsanctioned-construct table
(sections/adabasic.md:286–299) lists no relational-operator or operand-provenance restriction —
`>`, `>=`, `<` against datum fields are the ABA-14/ABA-21 spellings, and `<` has W1-accepted
precedent (CU-204 `.abas:71`); (d) the language plan the fixture was cut from sketches
datum-field-vs-datum-field compare as ordinary AdaBasic (`REQUIRE DATUM.Threshold <=
DATUM.Signers.Count`, dossier 08-ADABASIC-LANGUAGE-PLAN.md:503). Dropping the goal legs would
have been a silent fidelity break (source :450, :524 are policy-bearing); the spelling chosen is
the faithful expressible rendering. **Sanctioned; no finding.**

No invented syntax, no pre-lock/locked mixing, no cross-language leakage: my grep of the
artifact for `\*>`, `REM `, `MATCH `, `WHEN `, `WITH `, `TRANSACTION_`, `OUTPUT_PAID_TO`,
`FOR EACH`, `{`, `}`, `%`, `MINTING`, `ELSE REJECT`, `GOTO`, `IMPORT` returned zero hits
(exit 1). **No class-2 finding.**

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `FamilyCrowdfunding` follows the `Family<Unit><Phrase>` fixture pattern;
  `Crowdfunding`, `CampaignState`, `TotalSum`, `Goal`, `Recipient`, `Deadline`, `Donate`,
  `Withdraw`, `Reclaim`, `Create` all PascalCase; keywords uppercase; short context name `Ctx`.
  The schema note (header lines 75–81) deliberately distinguishes `CampaignDatumV1` from sibling
  CU-011's `CrowdfundDatumV1` (the aiken per-donor ledger-map shape) and names the source's own
  datum type — unit-consistent naming choice, disclosed.
- Layout per ABA-18: four-space indent per level verified (validator body 4 / CASE 8 /
  statements 12), one statement per line, apostrophe rationale comments — the fixture's house
  style.
- One `REQUIRE` per policy condition, in policy order, with rationale comments (ABA-10) —
  Withdraw :115–117 and Reclaim :132–133 keep the source's leg order (:443–458, :517–526) and
  read exactly like FC01's body shape.
- Redeemer dispatch per ABA-12 with explicit `CASE ELSE` totality; the ELSE message is
  byte-identical to the LD-A4 supplemental string.
- Posture ladder per ABA-22 with explicit rung citations in-artifact: all three policy arms at
  rung (b) with the CU-017-style one-message-per-inexpressible-leg fail-closed form; Create at the
  source's own fail; the whole-artifact net relation ("strictly stronger") stated in both the
  header (lines 64–73) and LIMITATIONS entry 9 — the net-relation law satisfied.
- Header key casing/order deviates from ABA-02's illustrative template but matches every
  accepted campaign artifact sampled (my sweep of all 58 campaign `.abas` headers; the W2-r1
  CU-008 sibling header identical in shape); ABA-02 itself classifies the keys as "campaign
  metadata convention … not language syntax".

**No class-3 finding.**

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality:

- provenance quintuple (repo, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `crowdfund/fullstack/scalus/Crowdfunding.scala`, sha256) — **verified**: the local corpus file
  at that path under `cbc86fc5d5a2/` hashes to the recorded value (my own `shasum -a 256`);
  `LICENSE` at the pinned tree root reads "MIT License … Copyright (c) 2025 Cardano Foundation"
  — license claim MIT **true** (my `head -5` of the pinned LICENSE).
- corpus row metadata — **verified**: catalogue row CC-0012
  (`catalogue/tables/contract_catalogue.jsonl:12` / `.csv:13`) reads "Cardano Foundation
  template — Crowdfund (Scalus)", canonical use case "Crowdfunding", script purpose "Spending";
  W2-selection.md:70 carries the unit with the same repo/path and license MIT.
- SOURCE.md adabasic row purpose statement ("spending") — **accurate** for the translated entry:
  the source declares `inline override def spend` (:255) and `inline override def mint` (:674)
  plus the separate `DonationMintingPolicy` (:143–245); the artifact header purpose token
  `spending` (line 8) matches, with both mint surfaces recorded as gaps (dual-purpose campaign
  rule).
- Boundary grounding claims (artifact header lines 50–62) — **verified line-by-line** against
  the pinned library copy `scalus3/scalus` `ea3f939bdc3b`: isSignedBy = signatories.contains at
  v3 Contexts.scala:1093–1094 ✓; isEntirelyAfter at v1 Contexts.scala:253–259 with exactly the
  stated inclusive/exclusive/non-finite arms ✓; isEntirelyBefore at v1 Contexts.scala:264–270
  matching on `self.to` (the upper bound) ✓; v3 Contexts.scala:15 is exactly
  `import scalus.cardano.onchain.plutus.v1.*` ✓. Only one `def isEntirelyAfter` exists in the
  whole pinned tree (my grep), so the resolution target is unambiguous; the derived "`>` and not
  `>=`" conclusion is correct under LD-A3's ValidityStart semantics. Corroborated independently
  by the unit's own off-chain driver (`test/CrowdfundingEmulatorTest.scala:462`
  `.validFrom(Instant.ofEpochMilli(currentDatum.deadline.toLong + 1000))` — scheduling strictly
  after the deadline) and by the W2-r1 CU-008-adabasic review, which verified the same mapping
  against the same pinned tree (its §1/:72, my read of that dossier).
- "no surface spelling for the validity upper bound", "only SPENDING CONTEXT sanctioned",
  "only constructor selection sanctioned for REDEEMER", "no iteration" — **verified** against
  sections/adabasic.md ABA-08/ABA-13/ABA-20 table rows and the LD-A4 supplemental form.
- "campaign datum-module stand-in … no schema products resolve at this base" (header lines
  75–81; LIMITATIONS uncertainty 3) — consistent with the accepted CU-005/CU-007 and the W2-r1
  CU-008 artifacts; not a fabricated schema claim — the stand-in nature is disclosed in the
  artifact itself.
- All LIMITATIONS adabasic line cites spot-verified against the source: mint surfaces (:674–684,
  :686–766, :768–776, :144–245) ✓; payload fields ✓; input/output/value/mint legs with cites
  (:263–264/:291–294/:330–333, :612–618, :385–399/:490–505/:589–605, :402–431, :470–478,
  :551–578, :481/:581/:652–672) ✓; iteration cites (:625–632, :640–645, :464–467, :551–578) ✓;
  isEntirelyBefore (:376–379; inside both mint surfaces at :195–198 and :703–706 — both
  verified) ✓; datum arithmetic (:392, :484, :584) ✓; donation-run membership (:317–322,
  :356–361) ✓.
- "Parse route not run — the lane ask forbids running parsers; the controller verifies"
  (LIMITATIONS uncertainty 4) — consistent with VERIFICATION.md, which records the
  controller-run gate (exit 1, diagnostic), which I reproduced byte-for-byte (§6); no fake
  verification data anywhere.
- Lane uncertainties (LIMITATIONS line 19) are flagged for review rather than asserted as
  settled — the disclosure mechanism working as intended. Unlike CU-008's round-1 LIMITATIONS,
  this unit's uncertainties carry NO stale date-justification sentence, so no companion
  honesty-hygiene edit is needed alongside F-2.
- Net acceptance relation stated in both places and accurate (§1 last row) — ABA-22's
  net-relation law satisfied.

Observation N-1 (non-blocking): the header schema note says the Scalus datum shape is "Recipient
PaymentKeyHash" (line 79) where the source declares `PubKeyHash` (:36). The coarsening is forced
by the surface (`Ctx.Signers` is `LIST OF PaymentKeyHash`, LD-A3) and follows the sibling-recorded
PubKeyHash→PaymentKeyHash precedent; the header discloses the shape it uses. Documentation note
only — not a fidelity or honesty defect (same disposition as CU-008's observation N-2).

Observation N-2 (non-blocking): the pinned vendored Scalus copy `ea3f939bdc3b` is post-1.1.1
(its v3 Contexts.scala carries a `@deprecated(..., "1.1.1")` annotation) while the template's own
build pins `scalusVersion = "0.18.2"` (build.sbt:6, my read). The strict `isEntirelyAfter` mapping
therefore rests on: the corpus-pinned definition (verified verbatim), the unit's own emulator
driver scheduling (deadline + 1000 ms, verified), and the W2-r1 CU-008 adjudication of the same
helper in the same pinned tree. The artifact's grounding text cites exactly the pinned copy it
means ("pinned library copy scalus3/scalus ea3f939bdc3b", header line 50) — no overclaim.
**No class-4 finding.**

## 5. License/provenance (blocking) — TWO FINDINGS (REVISE)

Header block (artifact lines 1–12) carries all A1-required fields — unit id, corpus row, repo,
pin, path, source sha256, license, purpose, base commit, date, lane, reviewer — and
`reviewer: queued` (line 12) is correct for an artifact not yet through review (ABA-24(1); my
sweep: 57/58 campaign `.abas` headers carry bare `queued`, one W1 artifact a longer queued
sentence). License MIT is hygienic (A8; no GPL/AGPL involved). Two fields are wrong against the
campaign ledger and the unit's own records:

- **F-1 (class 5): header lane id does not match coverage.jsonl.** Artifact line 11 reads
  `' lane: w2-cu-0012-adabasic` (four-digit). The coverage.jsonl row for this artifact
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` line 191, row `"unit_id":
  "CU-012-cardano-foundation-template-crowdfund-sc"`, `"language": "adabasic"`,
  `"artifact_sha256": "326a6036…8d3419"` — hash match verified) records `"lane":
  "w2-cu-012-adabasic"` (three-digit, matching the unit slug `CU-012`). ABA-24(2): "Lane ids are
  unit-based … matching coverage.jsonl". Ledger convention cross-checked on two other W2 units:
  `w2-cu-210-adabasic`, `w2-cu-011-adabasic` (no zero-padding). Identical defect class to the
  W2-r1 CU-008-adabasic finding F-1; wave-wide in W2 (my sweep: all 24 W2 adabasic headers carry
  the four-digit `w2-cu-0NNN` shape; the ledger rows carry the unpadded shape) — the same
  campaign-wide-mechanical-sweep situation the CU-008 reviewer noted.
  **Exact correction:** artifact line 11 → `' lane: w2-cu-012-adabasic`.
- **F-2 (class 5): header date contradicts the unit's own records and the ledger.** Artifact
  line 10 reads `' date: 2026-09-24`. SOURCE.md line 12: "Translation date: 2026-09-26";
  VERIFICATION.md line 3: "date: 2026-09-26 (W2 authoring gate)"; coverage.jsonl row: `"date":
  "2026-09-26"`; the W2 authoring commit `908fdbacc` is dated 2026-09-26 (`git log -1
  --format=%ci`). Same defect class as CU-008-F-2; wave-wide (all 24 W2 adabasic headers carry
  2026-09-24).
  **Exact correction:** artifact line 10 → `' date: 2026-09-26`.

Both corrections are apostrophe comment-line edits only; no policy body change. No companion
LIMITATIONS edit is required (this unit's lane-uncertainties paragraph contains no
date-justification sentence — verified by my full read of LIMITATIONS.md).

## 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md (lines 11–14) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…abas:84:1: [ABAS-E2101] TARGET requires a dotted target name`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit, identical to the diagnostic the dispatch ask named,
and identical to the coverage.jsonl row's recorded diagnostic. The rejection stems from the
locked-surface `TARGET PlutusV3` spelling (fixture:2) rejected by the pre-lock route — the
documented baseline behavior (sections/adabasic.md lines 29–33), not an artifact defect.
Combined with §2 (every locked-surface form sanctioned), **A6 is confirmed: a6_confirmed =
true**, and per rubric §5 the artifact qualifies as `accepted-pending-route` once F-1/F-2 land
(the re-gate of the corrected bytes must reproduce this same diagnostic at line 84 — line
numbers are unaffected by the one-token comment-line edits).

## Checks run (this session)

1. `shasum -a 256` artifact → `326a6036…8d3419` ✓ matches dispatch + coverage.jsonl row.
2. `shasum -a 256` corpus source Crowdfunding.scala → `b5e1b0d1…d5155b1` ✓ matches dispatch +
   header (line 6) + SOURCE.md (line 9).
3. Read Crowdfunding.scala in full (818 lines); policy trace table in §1 built from it; every
   line cite in the artifact comments and LIMITATIONS adabasic section spot-verified against it.
4. Read artifact in full (154 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `shasum -a 256` locked fixture → `964b9604…f649d9` ✓ matches sections/adabasic.md:9.
6. Read `sections/adabasic.md` (style rules ABA-01…ABA-24) in full; LD-A2/LD-A3/LD-A4/FAM-1/FAM-2
   sections of `PHASE8-DESIGN-ACTIONS.html` extracted via python html-unescape and verified
   verbatim (DIM/IN/ValidityStart semantics; SELECT CASE REDEEMER + REJECT supplemental examples;
   FAM-1 one-forward-surface; FAM-2 identity/literal law).
7. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic 84:1 ABAS-E2101
   (reproduced; §6).
8. Scalus grounding verification: `sed -n`/`grep -n` on pinned
   `scalus3/scalus/ea3f939bdc3b/…/v1/Contexts.scala` (:253–259 isEntirelyAfter, :264–270
   isEntirelyBefore) and `…/v3/Contexts.scala` (:15 v1 wildcard import, :1093–1094 isSignedBy);
   tree-wide grep confirming exactly one `def isEntirelyAfter`; v1/v3 file hashes match the
   CU-008 dossier's independent pins (1ed25168…, 4a55e6c7…).
9. Corpus license: `head -5` pinned-tree LICENSE (MIT, Cardano Foundation 2025).
10. Grep artifact for pre-lock/foreign markers (`\*>`, `REM `, `MATCH `, `WHEN `, `WITH `,
    `TRANSACTION_`, `OUTPUT_PAID_TO`, `FOR EACH`, `{}`, `%`, `MINTING`, `ELSE REJECT`, `GOTO`,
    `IMPORT`) → zero hits (exit 1).
11. Corpus catalogue: CC-0012 row read in `catalogue/tables/contract_catalogue.jsonl:12` and
    `.csv:13` (name, Crowdfunding category, Spending purpose) ✓; W2-selection.md:70 row read ✓.
12. Field-vs-field compare sweep: grep of every campaign `.abas` for non-context relational
    compares → CU-012's :116/:133 are the only datum-field-vs-datum-field spellings in the
    campaign (lane disclosure accurate); sanction adjudicated in §2. Operator precedents read:
    CU-204 `.abas:71,77` (`<`, `>`; W1 unit per W1-selection.md), CU-112 `.abas:37` (`>=`; W1,
    cited by ABA-21 as r1 ACCEPT), dossier 08 line 503 sketch.
13. Precedent audit: W2-r1 CU-008-adabasic REVIEW.md read in full (same wave, same reviewer
    model; identical F-1/F-2 defect class established; Scalus strict-mapping verification
    cross-confirmed); FC05 `port.abas` read (REJECT-message idiom reference).
14. Header-convention sweep: `grep -h "^' lane:/^' date:/^' reviewer:"` across all 58 campaign
    `.abas` files → all 24 W2 adabasic headers carry date 2026-09-24 + four-digit lane; 57/58
    carry bare `reviewer: queued`.
15. coverage.jsonl (READ ONLY): CU-012 rows for all five languages (adabasic row line 191: lane
    `w2-cu-012-adabasic`, date 2026-09-26, artifact sha256 match, recorded diagnostic match,
    `gate_verdict: OK`); lane-convention cross-check on CU-210/CU-011 rows.
16. `git cat-file -e 2c2700dcc…` + `git log -1` → base commit exists (2026-09-18); `git log -1`
    for HEAD (908fdbacc, dated 2026-09-26).
17. Driver/build corroboration: CrowdfundingEmulatorTest.scala:462 (`.validFrom(deadline +
    1000)`) and build.sbt:6 (`scalusVersion = "0.18.2"`) read.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it would dispatch to was invoked directly instead — same executable, per
  VERIFICATION.md's own parenthetical); no builds of any kind (`dune build`/`make` prohibited
  and not needed — the binary was present and reproduced the recorded gate).
- I did not execute or compile any corpus code (read/hash only, per law); the Scalus library
  files were read at the pinned commit `ea3f939bdc3b`, not compiled. The 0.18.2-vs-vendored
  version skew (observation N-2) was not independently adjudicated beyond the cited
  corroborations — it does not change the verified in-tree semantics the grounding cites.
- I did not verify the other four languages' artifacts of this unit (out of scope: this review
  is the adabasic cell only); where sibling LIMITATIONS sections were consulted, the claims used
  were only about the shared source, which I read myself.
- The aiken sibling CU-011's artifact was not read; the artifact header's comparative remark
  about CU-011 (lines 39–40) was treated as informational — its substantive half (donation UTxOs
  at the same script address, :402–406) was verified against the source.
- The FC00–FC07 canonical examples were relied on through the style guide's verbatim citations
  (tier-3 authorities for naming/layout only), except FC05 `port.abas` which I read directly;
  no artifact form rests solely on an FC precedent.
- The translator's self-report is not in the repo and was not sought or reconstructed (bias
  control, plan §9); SOURCE.md/LIMITATIONS.md were audited against reality, not credited.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## Exact corrections for the fresh revise lane (L-5)

1. Artifact line 10: `' date: 2026-09-24` → `' date: 2026-09-26` (match SOURCE.md:12,
   VERIFICATION.md:3, coverage.jsonl, W2 authoring commit date).
2. Artifact line 11: `' lane: w2-cu-0012-adabasic` → `' lane: w2-cu-012-adabasic` (match
   coverage.jsonl; ABA-24(2); W2-r1 CU-008 corrected-header convention).
3. Do NOT change the policy body (lines 83–154) — it is correct as written; re-gate must
   reproduce `…:84:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1.
   Optional, non-blocking: note the PubKeyHash→PaymentKeyHash nominal coarsening explicitly in
   LIMITATIONS (observation N-1).

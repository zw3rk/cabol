# Senior review (W3 round 1) — CU-016-cardano-foundation-template-editable-nft × karda

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking class-1 (fidelity)
finding, repairable in one line: the artifact header's datum-module paragraph
states the source's `Boolean` Data encoding **inverted** (`true = Constr 0,
false = Constr 1`; the Scalus library the source compiles against encodes
`true = Constr 1, false = Constr 0`, verified against vendored library source
— §2, F-1). Five non-blocking observations (§8) recorded for the controller,
none requiring an artifact change. The route rejects the artifact at the base
commit (`karda check` exit 1, diagnostic reproduced byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection), and
every locked-surface form the artifact uses is authority-sanctioned, so the
surface-legality posture is confirmed per rubric §5 / A6; after the F-1
correction lands in a fresh revise lane the controller-side recording is
**accepted-pending-route**. This is **not** a class-4 (honesty) case: the wrong
claim is disclosed in `LIMITATIONS.md` as "inferred, not attested", the
verification data is genuine (reproduced by me), and no fidelity overstatement
of the artifact's own behavior was found — the error is a correctable factual
mistake, not fabrication.

Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-27. Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1 (plan T-21).
Bias control honored: the translator self-report
(`corpus-idiomatic/cardano-2026-08-29/staging/w3-self-reports.jsonl`) was
**not** read; `SOURCE.md`/`LIMITATIONS.md` were audited against reality and
credited as proof of nothing.

## 1. Fidelity (blocking) — one finding (F-1)

Source read in full:
`…/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`
(199 lines; sha256 `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59`
verified by me, `shasum -a 256`, matching the ask, `SOURCE.md:9`, and the
artifact header `:6`).

The source is a dual-purpose `DataParameterizedValidator` (:49): a minting
policy (:58-112, redeemer `Mint(seedIndex, refNftOutIndex)` / `Burn`, :29-32)
and a spending validator (:118-173, redeemer `Spend(userNftInputIndex,
refNftOutputIndex)` / `Burn(userNftInputIndex)`, :34-37), parameterized by a
one-shot seed `TxOutRef` applied as `Data` (:59). The artifact states the
expressible purpose (spending) with the minting half recorded as a gap —
acceptable per the ask's dual-purpose rule, and the recording is the thing
judged here.

Every source obligation is traceable in the artifact or in `LIMITATIONS.md`:

- Datum-required decode (:125) and own-input identification (:126) — owned by
  the sanctioned combinator (artifact `:26-30`, `:131-139`; fixture comment
  `test/family/locked_fc01/family_vesting_claim.karda:9`).
- `SpendRedeemer` dispatch (:34-37, :135-136) — recorded inexpressible
  (artifact `:30-37`, LIMITATIONS karda §2; KRD-15(4)).
- Spend arm: user-token presence (:137-141), continuation output address +
  ref-NFT quantity (:143-148), continuation inline datum (:150-152),
  sealed/unsealed branch (:154-160) — all recorded (artifact `:39-51`,
  lambda comment `:116-127`; KRD-15(5)/(6), KRD-07).
- Burn arm: mint `quantityOf` exactly −1 for both token names (:162-170) —
  recorded (artifact `:53-55`; KRD-15(6)).
- CIP-67/68 name construction `000643b0`/`000de140` ++ tokenId (:175-180) —
  recorded (artifact `:56-60`; KRD-12 open-decision class).
- Minting endpoint obligations (:62-110) — kept as contract, not code
  (artifact `:71-90`): seed one-shot with fail-closed indexing (:67), inline
  ref datum (:73-75), script-credential/policy-id match + exactly one ref NFT
  (:80-88), exactly one ref + one user minted (:91-100, names derived :77-78),
  Burn forbids positive mint (:107-110) with the both-burned check living in
  the spend validator (source comment :105-106). All line citations checked
  against the source and accurate.
- Seed `TxOutRef` parameter — recorded as a gap with the KRD-19 no-relocation
  rationale (artifact `:92-100`, LIMITATIONS karda §7); verified the spend
  endpoint's `param` copy (:118-124) is never read in the body (:125-173).
- Datum shape `ReferenceNftDatum` (:13-18) — module contract with constructor
  tag 0 and fields `tokenId, data, isSealed` in source order (artifact
  `:102-110`); field order verified against :14-16.
- Net acceptance relation stated: strictly stronger, rejects every
  transaction (artifact `:66-69`, LIMITATIONS karda §9) — accurate for the
  constant-`0b` body; the claim that the source has no signer check to fall
  back on matches the source doc (:44-46: ownership proven by presenting the
  user NFT, not by signature).

**F-1 (class 1, blocking, repairable): inverted Boolean Data encoding in the
datum-module paragraph.** Artifact `:106-108` states: "isSealed mirrors the
source's Boolean (true = Constr 0, false = Constr 1)"; `LIMITATIONS.md` karda
lane-uncertainty repeats "(true = Constr 0, false = Constr 1) follows the
Plutus Data convention". Both are inverted against the library the source
compiles against:

- The template pins Scalus 0.18.2
  (`…/editable-nft/fullstack/scalus/build.sbt:6`, `val scalusVersion = "0.18.2"`).
- Vendored Scalus (`…/repositories/scalus3/scalus/ea3f939bdc3b`):
  `scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToData.scala:25` —
  `given ToData[Boolean] = (a: Boolean) => constrData(if a then 1 else 0, mkNilData())`;
  doc at `…/builtin/Data.scala:30` — "Boolean encodes as `Constr(0, [])` for
  `false`, `Constr(1, [])` for `true`".
- The encoding predates the pin: `CHANGELOG.md:956` lists "Boolean data
  representation compatibility with Plutus" as a fix in **0.13.0
  (2025-10-22)** (release header `CHANGELOG.md:897`), and 0.18.2 > 0.13.0.
- The Plutus convention it references: vendored Plutus
  (`…/repositories/IntersectMBO/plutus/c3077e3665ff/plutus-tx/src/PlutusTx/Bool.hs:1-7`)
  re-exports Haskell's Prelude `Bool` ("We export off-chain Haskell's Bool
  type as on-chain Plutus's Bool type since they are the same"), i.e.
  `data Bool = False | True` — **False = Constr 0, True = Constr 1**.

So the source's `isSealed` encodes `true = Constr 1, false = Constr 0`, the
opposite of the artifact's parenthetical, and the stated justification ("the
Plutus Data convention") is likewise backwards. The constructor tags are
policy-bearing literals of the source's datum ABI; rubric class 1 names
"inverted" literals a REVISE/REJECT defect, and the existing limitations entry
restates the same inverted mapping rather than curing it. No policy impact on
the artifact's enforceable surface (the policy reads no datum field — the
`0b` body stands either way), which is why this is a one-line repairable
REVISE, not a structural REJECT. The sibling cabol lane's note ("Scalus
Boolean encoding (true=Constr 1) was verified against library source",
`LIMITATIONS.md:19`) is the correct statement — my finding independently
confirms it.

**Exact corrections for the fresh revise lane:**

1. Artifact header `…karda:106-108`: change "isSealed mirrors the source's
   Boolean (true = Constr 0, false = Constr 1)" to "isSealed mirrors the
   source's Boolean (true = Constr 1, false = Constr 0)". Nothing else in the
   sentence needs to move (the "no single-tag constrType spelling" clause is
   true — a two-constructor sum cannot be one `constrType` constructor).
2. `LIMITATIONS.md` karda lane-uncertainty note: replace "(true = Constr 0,
   false = Constr 1) follows the Plutus Data convention" with "(true = Constr
   1, false = Constr 0), per Scalus `ToData[Boolean]` and the Plutus `Bool`
   encoding" — the claim is verifiable against library source (citations
   above), so it may be promoted from "inferred, not attested" to verified,
   matching the cabol sibling's note. (LIMITATIONS is controller-assembled;
   the revise lane supplies the corrected claim.)

## 2. Surface legality (blocking) — clean; A6 confirmed

Every code form in the artifact is fixture/authority-sanctioned:

- Slash-comment header and body comments (artifact `:1-110`, `:114`, `:131`,
  `:138`) — `family_vesting_claim.karda:1,9,15`; KRD-02.
- `imports:`PlutusV3`ReferenceNftDatumV1;` (`:112`) — fixture `:2` shape;
  KRD-03(1), KRD-14 (module-qualified datum type, no inline declaration).
- Named pure policy lambda `editableNftLogic:{[tx;datum] … 0b };` (`:115-129`)
  — fixture `:3-7` shape; KRD-03(2). The constant-`0b` body is the KRD-17(b)
  fail-closed rung, chosen and recorded with the net-relation sentence;
  identical posture in ACCEPTED precedent (CU-040/CU-042 w1-r1, CU-006 w2-r1,
  CU-017 pilot-r1 — all ACCEPT, §7).
- `compiledValidator:PlutusV3.spendingValidator[ReferenceNftDatumV1.ReferenceNftDatum; editableNftLogic ];`
  (`:133-136`) — fixture `:10-13` shape; KRD-03(3); purpose stated by the call
  site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (`:139`) —
  fixture `:16`; KRD-05.

No invented syntax, no dossier-only/retired forms (KRD-13), no glyph syntax,
no dot-path field reads, no pre-lock layer mixing (KRD-01 — the artifact cites
the locked layer at `:15`), no cross-language leakage, no pseudo-imports, no
embedded UPLC (A7). The frozen extension list the artifact relies on
(`module`, `imports:`, `constrType`, `cast`, `spendingValidator`,
`exportValidator` — artifact `:72-73`, KRD-15(2)) matches the Phase 8
authority (`PHASE8-DESIGN-ACTIONS.html:1265-1272`, Karda freeze list,
spot-checked) and the literal-spelling open decision matches authority
`:188-193` (spot-checked). W3-specific minting-route caution: not applicable —
the artifact states no minting entry and uses no FC04 forms, correctly
declining per KRD-15(2) (the recorded CU-084/CU-201 disposition, both pilot-r1
ACCEPT).

Route behavior (evidence, not defect): `_build/install/default/bin/karda check
examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.karda`
from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` —
byte-identical to `VERIFICATION.md:35` and to the fixture's own baseline
rejection (sections/karda.md verification note). A6 determination: **confirmed**
— every locked-surface form used is authority-sanctioned (above) AND the parse
failure is reproduced by me and logged in `VERIFICATION.md`.

## 3. Idiomaticity (quality) — clean

The artifact is structurally the accepted CU-006/CU-042 karda template for an
all-gapped Scalus validator: A1 provenance block as slash comments (KRD-02,
KRD-19(1) `reviewer: queued` — correct for round 1), four-part locked skeleton
(KRD-03), lowerCamelCase naming `editableNftLogic`/`compiledValidator`
(KRD-11), per-redeemer obligation ledger inside the lambda comment ending in
the `0b` atom (KRD-07/KRD-17(b), CU-042 `:76-93` pattern), mapping paragraphs
with source line citations, "kept as contract, not code" phrasing, and the
explicit net-acceptance sentence (KRD-17: "weaker / stronger / neither" law
satisfied). Purpose token `spending/minting` (`:8`) matches the accepted
CU-006 karda header (`:8`) for the identical dual-purpose shape — consistent
within the language; sibling languages vary (`minting+spending`, `spending`),
which the controller reconciles per unit (recorded in their own lane notes).
No deviation from any accepted same-language precedent found.

## 4. Honesty (blocking) — clean apart from the F-1 factual error (counted under class 1)

Audited claims and outcomes: (a) `VERIFICATION.md` karda gate data — genuine,
reproduced exactly (§2). (b) Source line citations in the artifact header —
all spot-checked accurate (:13-18, :34-37, :45-46, :51-112, :67, :73-75,
:77-78, :80-88, :91-100, :105-110, :114-173, :118-126, :137-169, :175-180).
(c) "Spend endpoint's param copy is never read" — verified (:125-173 contain
no `param` use). (d) "No accepted karda artifact attests a Boolean datum
field" — consistent with the six precedent artifacts I read (none declares
one). (e) Datum module `ReferenceNftDatumV1` is the campaign product-library
convention, not an in-repo file — `grep -rn 'ReferenceNftDatumV1' src/ test/`
returns nothing; matches the accepted CU-006/CU-042 module pattern.
(f) LIMITATIONS karda section exists, names every gap I found, and states the
net acceptance relation (A10 satisfied). (g) The F-1 error was disclosed as an
inference, not asserted as verified — an honest mistake, corrected via class 1
rather than punished as class 4. No fake verification data, no overstated
fidelity, no missing limitation other than the propagated F-1 mapping itself.

## 5. License/provenance (blocking) — clean

Artifact header (`:1-12`) carries unit-id, corpus-row CC-0016, source-repo,
pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source path, source
sha256 (verified, §1), license MIT (verified against
`…/cardano-templates/cbc86fc5d5a2/LICENSE:1-2`, "MIT License / Copyright (c)
2025 Cardano Foundation"), purpose, base commit (verified an ancestor of HEAD:
`git merge-base --is-ancestor 2c2700dc… HEAD` → true; `git cat-file -t` →
commit), date 2026-09-27, lane `w3-cu-0016-karda`, `reviewer: queued` (correct
for a first-round artifact per the ask and KRD-19(1)). `SOURCE.md` karda
section matches the header (artifact path, `spending/minting`). Row identity
cross-checked against `waves/W3-selection.md:87` (CU-016, Editable NFT
(Scalus), Mutable / editable NFT, MIT, same repo/path). A8: MIT — no GPL/AGPL
hygiene issue.

## 6. Parse evidence (blocking) — clean

`VERIFICATION.md` records the mechanical gate for karda: command (`dune exec
karda -- check <artifact>`, executed via the `_build/install/default/bin/karda`
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`, first
diagnostic line `karda syntax line 1, column 1-line 1, column 1: unexpected
character`. I reproduced it with the ask's named command (§2 for command and
output) — exit and diagnostic byte-identical. The karda binary was present and
ran; no build was needed or attempted. a6_confirmed: **true** (sanction
analysis §2 + reproduced-and-logged failure).

## 7. Precedent verification (cited by the artifact; all confirmed ACCEPT)

- CU-006 × karda (W2 r1): ACCEPT, a6 true — same repo/commit, same dual-purpose
  `DataParameterizedValidator` shape, same fail-closed + mint-as-contract +
  parameter-gap disposition (`reviews/w2-r1/CU-006-…-karda/REVIEW.md:1-8`).
- CU-040 × karda (W1 r1): ACCEPT, a6 true — constant-`0b` fail-closed posture
  endorsed. CU-042 × karda (W1 r1): ACCEPT, a6 true — KRD-17(b) precedent.
- CU-017 × karda (pilot r1): ACCEPT, a6 true. CU-084 × karda (pilot r1):
  ACCEPT accepted-pending-route — the no-export/no-minting-combinator
  disposition. CU-201 × karda (pilot r1): ACCEPT accepted-pending-route —
  minting-endpoint logic kept as contract.

## 8. Non-blocking observations (for the controller; no artifact change required)

- O-1: Lane-id zero-padding `w3-cu-0016-karda` (4-digit) matches the accepted
  CU-042 `w1-cu-0042-karda` form; the accepted CU-006 used `w2-cu-006-karda`
  (3-digit). Controller-side wave token; reconcile wave-wide as with the
  CU-042 r1 O-1 note.
- O-2: The mint-arm error strings (`MustSpendSeed`, `ReferenceNftMustBePreserved`,
  `MustMintOneRefNft`, `MustMintOneUserNft`, `BurnMustNotMint`,
  `ReferenceNftMustHaveInlineDatum`) are described functionally but not named,
  while all seven spend-arm strings are named in the lambda comment. The
  surface has no trace facility (CU-201 karda precedent); naming parity is
  presentation-only.
- O-3: `ExpectedScriptCredential` (:128-130) is not explicitly named; it is
  subsumed in the recorded own-input traversal view family (KRD-15(5)) whose
  only consumers are unsanctioned views. Adequate as recorded.
- O-4: `SOURCE.md:15` wave-wide "120/120 provenance_ok" is a controller claim
  I cannot verify per-cell; my own sha256 verification of this unit's source
  passed (§1).
- O-5: LIMITATIONS karda lane note "The unit directory also contains
  CU-016-...abas, written by the parallel adabasic lane at 15:24" — mtimes
  consistent (`ls -la`: `.abas` and `.karda` both Sep 27 15:24); authorship
  attribution not independently verifiable, harmless either way.

## 9. Checks run (all executed by me this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `00d4794a4c52bf46f964e10d312e4abd2f720660d8e9f2db74bb302d8a179cdf` (matches ask).
2. `shasum -a 256` on the corpus source → `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` (matches ask/SOURCE.md/header).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
4. `git cat-file -t 2c2700dc…` → commit; `git merge-base --is-ancestor 2c2700dc… HEAD` → true.
5. Read in full: corpus source (199 lines), artifact, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`, `sections/karda.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.karda`, precedent artifacts CU-006/CU-042/CU-084/CU-201 `.karda`, and the six precedent REVIEW.md verdict headers listed in §7.
6. Spot-checks: `PHASE8-DESIGN-ACTIONS.html:1265-1272` (Karda freeze list) and `:188-193` (literal-spelling open decision); `…/editable-nft/fullstack/scalus/build.sbt:6` (scalus 0.18.2 pin); vendored Scalus `ToData.scala:25`, `Data.scala:30`, `CHANGELOG.md:897,956`; vendored Plutus `plutus-tx/src/PlutusTx/Bool.hs:1-7`; `…/cardano-templates/cbc86fc5d5a2/LICENSE:1-2`; `waves/W3-selection.md:87`; `grep -rn 'ReferenceNftDatumV1' src/ test/` → no hits.

## 10. Not checked / not run

- The translator self-report (`corpus-idiomatic/cardano-2026-08-29/staging/w3-self-reports.jsonl`) — deliberately not read (bias control, plan §9).
- `coverage.jsonl` / `units.jsonl` / other campaign ledgers — not present under
  `lode/language-family/corpus-translation-2026-09-17/` at the paths the hard
  laws name; lane-id convention judged from precedent artifacts instead (O-1).
  No ledger was written or modified by me.
- The other four language artifacts in the unit directory — out of scope (this
  review is the karda cell only).
- No corpus code executed; no `dune build`/`make` run (forbidden); no builds
  were needed — the `karda` snapshot binary was present.
- The datum module's eventual product-library spelling — does not exist at the
  base commit (campaign convention); only the artifact's description of it was
  audited (F-1).

## 11. Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max. Review provider per the user's 2026-09-24 third substitution
(CLAUDE.md); reviewer never the author. Date 2026-09-27. Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1.

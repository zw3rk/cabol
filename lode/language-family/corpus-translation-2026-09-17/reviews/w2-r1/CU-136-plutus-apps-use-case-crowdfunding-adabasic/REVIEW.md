# VERDICT: REVISE — CU-136-plutus-apps-use-case-crowdfunding × adabasic (W2 review round 1 of max 2)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). The dispatch's identity
  block carries the boilerplate date 2026-09-22; the review was executed 2026-09-26 (host clock).
  This is the first review round for this cell; the artifact's `' reviewer: queued` (:12) is correct
  per ABA-24(1) and coverage.jsonl (`"review": "queued (W2 round 1)"`, my read).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120
  artifacts across 24 units…", my `git log -1`), branch
  `integration/corpus-idiomatic-translation-20260917`.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas`
  sha256 `29d660bae1ffc0f00488ea783a181586941d0855a1dfe062a2e961f40cd8ef6f` — **verified by my own
  `shasum -a 256` this session; equals the dispatch value and the coverage.jsonl row
  (`artifact_sha256`, my read of corpus-idiomatic/cardano-2026-08-29/coverage.jsonl)**.
- source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`
  sha256 `1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` — verified by my own
  `shasum -a 256`; equals the dispatch value, the artifact header (:6) and SOURCE.md:9. Read **in
  full** (280 lines).
- verdict: **REVISE** — one blocking, repairable class-1 finding (F-1): two provenance-comment
  phrases misstate the closure of the source's collection window. No behavioral defect; exact
  two-phrase correction in §8. After correction the cell records **accepted-pending-route**
  (`parse-rejected-route-prelock`, reproduced and logged — §6).
- a6_confirmed: **true** — both limbs: (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2 form inventory, form by form); (b) the route parse
  failure is reproduced by me byte-identical to VERIFICATION.md's adabasic entry (§6). F-1 touches
  comments only; the sanctioned-form inventory and the route diagnostic are unaffected by the
  correction (the revise lane re-runs the gate pro forma, A5).

Bias control honored: I never saw any translator self-report (none is in the repo; none was
requested or reconstructed). SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims;
every testable claim was audited against the pinned source and the repository (§1, §4); none was
credited as proof. Write-set law honored: my only writes are this REVIEW.md and SHA256SUMS inside
this dossier directory (created with `mkdir -p`; it did not exist before this session). No campaign
ledger, no `src/`, `test/`, `Makefile`, `examples/` file, no migration dossier was created, modified
or staged (ledgers and examples read only); the artifact was not modified; no corpus code executed;
git read-only (`log`, `show`, `merge-base`); no `dune build`/`make` (the pre-existing
`_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only, and it
emitted exactly the logged diagnostic — no stale-executable condition arose).

## 0. Verdict in one paragraph

The artifact is a faithful, fully-disclosed translation: the Refund arm (source `validRefund`,
Crowdfunding.hs:146-152) is expressed completely and decision-exactly (signer membership +
`Interval.from` containment as the inclusive `>=` family, grounded in the pinned
ValidityInterval.hs:73-76 doc "[a,+∞] … greater than or equal to" and the closed `toLowerBound`
:100-101, matching the W1-accepted CU-154 same-repo precedent); the Collect arm's inexpressible
upper fence (validity upper bound has no locked spelling — LD-A3, ABA-20) is recorded and the arm
fails closed per ABA-22 rung (b) with a true net-relation statement; the parameter→datum relocation
is the ABA-24(3) campaign default, disclosed with a correct trust-model analysis; off-chain legs are
correctly excluded and recorded. Every surface form is sanctioned (§2) and the parse evidence
reproduces byte-identically (§6). The single defect is in the fidelity *record*: two comment
phrases (.abas:48-49 and :107-108) call the source's collection window "the closed interval
[campaignDeadline, campaignCollectionDeadline]" — the pinned source's own documentation states
`interval a b` is `[a,b)` with an **exclusive** upper bound
(plutus-tx-constraints/…/ValidityInterval.hs:57-60, 68-70; on-chain via
`toUpperBound (Just v) = UpperBound (Finite v) False` :106-107, consumed by `toPlutusInterval`
:109-110 at Crowdfunding.hs:158). Behaviorally inert (the arm rejects regardless; the kept lower
fence is correctly inclusive; the strictly-stronger net relation is unchanged), but a positively
false statement about a policy-bearing source operator in the artifact's evidentiary record is
review-blocking under the campaign's documentation-integrity standard (t17-r3 B-1 as codified in
ABA-21's closing paragraph: record-vs-source contradictions must not stand, even when they do not
change acceptance). REVISE, repairable by the exact rewording in §8 — not REJECT: nothing is
fabricated, no fidelity is overstated, no limitation is missing, and the verification data is
genuine (§4).

## 1. Provenance verification (all my own runs this session)

| Check | Command / source | Result |
|---|---|---|
| Artifact sha256 | `shasum -a 256 …/CU-136-….abas` | `29d660ba…ef6f` = dispatch = coverage.jsonl ✓ |
| Source sha256 | `shasum -a 256 …/Crowdfunding.hs` | `1854906d…2e45` = dispatch = header :6 = SOURCE.md:9 ✓ |
| Fixture sha256 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` | `964b9604…49d9` = sections/adabasic.md:9 ✓ |
| Base commit | `git merge-base --is-ancestor 2c2700dcc… HEAD` | true; HEAD `908fdbacc…` ✓ |
| License | `head`/`grep -i apache` of `…/plutus-apps/dbafa0ffdc1b/LICENSE` | "Apache License Version 2.0" ✓ matches row license Apache-2.0 (SOURCE.md:10; sha `69ce9460…` in SHA256SUMS) |
| Ledger row | coverage.jsonl CU-136/adabasic (read-only) | sha/pin/exit 1/diagnostic all match my reproduction; `date: 2026-09-26`; `lane: w2-cu-136-adabasic`; `review: queued (W2 round 1)` (see §5 observations O-1/O-2) |
| Wave timeline | `git log -1 --format="%ci"` on `45887376e` (W2 selection) and `908fdbacc` (W2 authoring) | 2026-09-26 09:45:46 +0900 and 2026-09-26 13:48:55 +0900 |

## 2. Class 2 — surface legality: PASS (form inventory)

Every form in the artifact, checked against the locked fixture (read directly; reproduced verbatim
in sections/adabasic.md:37-53), the Phase 8 authority (my own text extraction of
PHASE8-DESIGN-ACTIONS.html — LD-A3 fixture exposition and LD-A4 supplemental block), and the
style-guide rule ids:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-12, :14-79, :87-89, :94-100, :104-105, :107-109, :113-114 | apostrophe comments (only comment form used; 78 top-level `'` lines, body comments indented) | fixture:9; ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected") |
| :81 / :118 | `CONTRACT FamilyPlutusAppsCrowdfunding` … `END CONTRACT` | fixture:1,15; ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase; same repo-phrase pattern as accepted CU-154 `FamilyPlutusAppsVesting`) |
| :82 | `TARGET PlutusV3` (undotted) | fixture:2; ABA-03 DO; the route's rejection of this spelling is exactly the A5/A6 situation (§6) |
| :83 | `USES CampaignV1` (one module per line) | fixture:3; ABA-03. Datum-module stand-in per the W1-accepted CU-154 pattern (`USES VestingParamsV1`; CU-154.abas:28, its r2-accepted bytes) — no schema products resolve at the base commit; disclosed in the artifact's schema note (:72-79) |
| :85-86 | `VALIDATOR Crowdfunding` + indented `SPENDING CONTEXT Ctx` | fixture:5-6; ABA-04; LD-A3 (only SPENDING sanctioned; purpose from the declaration, not the name) |
| :90 | `DIM CampaignDatum AS Campaign = Ctx.Datum` (decode once, typed local; module/type naming mirrors fixture `VestingDatumV1`→`VestingDatum` and CU-154 `VestingParamsV1`→`VestingParams`) | fixture:7; ABA-07; LD-A3 ("rejects Nothing or malformed data at that statement before policy execution") |
| :92, :116 | `SELECT CASE REDEEMER … END SELECT` with `CASE Refund` / `CASE Collect` / `CASE ELSE` | LD-A4 supplemental block, extracted verbatim by me: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`; ABA-12 DO; "SELECT CASE keeps an explicit CASE ELSE when totality requires it" (here: the source's untyped redeemer decode fails on any non-`Collect`/`Refund` data — Crowdfunding.hs:99,101,136,144) |
| :97, :106 | `REQUIRE <field> IN Ctx.Signers` | fixture:10; ABA-15; LD-A3 (`Signers` is TxInfo field 8, checked list of PaymentKeyHash; `IN` ordinary typed membership) |
| :101, :110 | `REQUIRE Ctx.ValidityStart >= <datum field>` | fixture:11; ABA-14; LD-A3 (closed `t`→`t`, open `t`→`t+1` ms; infinite/malformed rejects when evaluated) |
| :102 | `ACCEPT` | fixture:13; ABA-05 |
| :111, :115 | `REJECT "collection cannot be verified"` / `REJECT "unsupported redeemer"` (quoted messages; the latter verbatim the LD-A4 example's spelling) | ABA-06; LD-A4 supplemental `REJECT "refund is unavailable"`; the "… cannot be verified" idiom of accepted CU-017.abas:48,57,63 |
| :117-118 | `END VALIDATOR` / `END CONTRACT` | fixture:14-15 |

Negative sweep (my greps/reads): no `*>` / `REM` / `{…}` / `(*…*)` / `%` / `//` comment syntax (the
one `{` hit is inside an apostrophe comment quoting the source's `Campaign {…}` record, :21); no
dotted pre-lock TARGET; no `WITH` blocks, `TRANSACTION_*` builtins, in-file `TYPE` declarations,
`MATCH`/`WHEN`, loops, `CONST` literals, value/crypto predicates, or numeric REJECT codes (contrast
FC01 pre-lock `claim.abas`, via ABA-04/09/14 DON'Ts); no sibling-language syntax; no embedded UPLC
(A7); zero tab characters (`awk '/\t/'`), no trailing whitespace; one statement per line, 4/8/12
indentation matching fixture and accepted CU-017/CU-154. Purpose never swapped: the source is a
single-purpose spending validator (`Scripts.ValidatorTypes`, `V2.ScriptContext`, :134-137,170-175);
the artifact is `SPENDING CONTEXT` (:86) — A9 ✓.

## 3. Class 1 — fidelity: FAIL (F-1, blocking, repairable)

### 3.1 Source policy trace (Crowdfunding.hs, sha-verified, read in full)

On-chain policy (everything else is off-chain client code, correctly out of scope — see §4):

- `Campaign{campaignDeadline, campaignCollectionDeadline, campaignOwner}` (:83-91), lifted
  (`makeLift` :93) and applied as a validator parameter (`mkTypedValidatorParam` :139-142;
  `applyCode` per the source's own comment :162-169 — "the 'Campaign' definition is part of the
  script address").
- Datum type `PaymentPubKeyHash` (the contributor; :137); redeemer `CampaignAction = Collect |
  Refund` (:99, `unstableMakeIsData` :101 → two-constructor decode; anything else fails the untyped
  wrapper :144).
- `refundRange = ValidityInterval.from campaignCollectionDeadline` (:130-132); pinned
  ValidityInterval.hs:73-76: "`from a` … greater than or equal to `a`. In math. notation: [a,+∞]";
  `toLowerBound (Just v) = LowerBound (Finite v) True` (:100-101) — **inclusive** lower.
- `collectionRange = ValidityInterval.interval deadline collectionDeadline` (:124-127); pinned
  ValidityInterval.hs:57-60 field docs ("Inclusive lower bound or negative infinity" / "**Exclusive**
  upper bound or positive infinity") and :68-70: "`interval a b` includes all values that are greater
  than or equal to `a` and smaller than `b`. In math. notation: **[a,b)**"; on-chain conversion
  `toUpperBound (Just v) = UpperBound (Finite v) False` (:106-107) via `toPlutusInterval` (:109-110).
- `validRefund` (:146-152): `toPlutusInterval (refundRange c) `Interval.contains` txInfoValidRange`
  ∧ `txSignedBy contributor` (:150-152).
- `validCollection` (:154-160): `toPlutusInterval (collectionRange c) `Interval.contains`
  txInfoValidRange` ∧ `txSignedBy campaignOwner` (:158-160).
- `mkValidator` (:170-175): `case act of Refund → validRefund; Collect → validCollection`.

### 3.2 Disposition of every policy-bearing element (all line refs verified against my read)

| Source element | Artifact disposition | Evidence |
|---|---|---|
| Refund redeemer branch (:173) | **EXPRESSED, decision-exact**: contributor signature `REQUIRE CampaignDatum.Contributor IN Ctx.Signers` + `REQUIRE Ctx.ValidityStart >= CampaignDatum.CollectionDeadline` then `ACCEPT` | .abas:93-102; source :146-152 |
| `Interval.from collectionDeadline` containment (:130-132,150) | Correctly read as the **inclusive** `>=` family on `Ctx.ValidityStart` (LD-A3 bound normalization; the source helper's lower bound is closed — ValidityInterval.hs:73-76,100-101; W1-accepted CU-154.abas:64-65 spells the identical `>=` for the identical helper in this same repo) | .abas:37-44,98-101; my derivation below |
| Refund signer `txSignedBy (unPaymentPubKeyHash contributor)` (:152) | `IN Ctx.Signers` over the datum field (ABA-15; LD-A3: Signers is that projection) | .abas:97 |
| Collect redeemer branch (:175) | Fail-closed: expressible legs stated (owner signature, lower fence), then unconditional `REJECT "collection cannot be verified"` | .abas:103-111 |
| Collect owner signature (:160) | Kept as a leg (`REQUIRE CampaignDatum.Owner IN Ctx.Signers`); acceptance-neutral since the arm rejects | .abas:106 |
| Collect lower fence (range start ≥ deadline; :124-127,158) | Kept (`REQUIRE Ctx.ValidityStart >= CampaignDatum.Deadline`); lower bound is closed in the source (ValidityInterval.hs:57-58,100-101), so `>=` is the correct closure here | .abas:110 |
| Collect upper fence (range end **<** collectionDeadline; :124-127,158 via ValidityInterval.hs:106-110) | Recorded gap — no validity-upper-bound spelling (LD-A3 names a full-interval exposure without one; ABA-20 table "Full validity interval access … Gap"); fail-closed per ABA-22 rung (b) with correct rationale (without it an owner could collect inside the refund window) | .abas:46-56,107-111; LIMITATIONS.md:9 |
| Redeemer decode totality (:99,101,136,144) | `CASE ELSE → REJECT "unsupported redeemer"` — faithful: non-`Collect`/`Refund` data fails the source's untyped decode | .abas:112-115 |
| Datum decode (:137,144) | `DIM … = Ctx.Datum` rejects missing/malformed datum up front, as the source's untyped decode does | .abas:87-90; LD-A3 |
| `Campaign` script parameter (:83-93,139-142,162-169) | Relocated into the decoded datum (4-field record: Contributor + Deadline, CollectionDeadline, Owner) — ABA-24(3) campaign default; trust-model change disclosed with a correct safety argument (each spend validates against its own datum; the only accepting arm requires the declared contributor's own signature; collect fails closed → the relocation cannot reach another party's funds) | .abas:21-35,72-79; LIMITATIONS.md:10-11 |
| `theCampaign` sample values (:192-197), contribute/scheduleCollection endpoints (:203-254), traces (:258-279) | Off-chain client code; not translated; recorded | .abas:58-62; LIMITATIONS.md:13 |

Independent derivation of the Refund arm's exactness (why `>=` is right and where it differs):
source containment `[cd,+∞) ∋ range` reduces to `range.lowerBound ≥ cd` in the lower-bound ordering
(closed `L` ≥ cd iff `L ≥ cd`; open `(L,…]` is contained iff `L ≥ cd` as well —
`LowerBound(cd,True) ≤ LowerBound(cd,False)` holds). `Ctx.ValidityStart` yields `L` (closed) or
`L+1` ms (open) per LD-A3. Closed: identical to source. Open `L = cd−1`: source rejects
(cd ≤ cd−1 false), artifact accepts (cd−1+1 = cd ≥ cd) — exactly the **1 ms open-lower-bound band**
the artifact (:64-70) and LIMITATIONS (:12) disclose; in practice the source's own refund builder
(:222, `mustValidateInTimeRange (refundRange cmp)`) emits the closed bound, so the band is
ledger-inert. Disclosed correctly; net relation per arm stated and true: refund — neither weaker nor
stronger apart from the disclosed band; collect — strictly stronger (accepts nothing the source
accepts); overall incomparable = "neither weaker nor stronger", with the per-arm detail spelled out
immediately before the summary sentence (.abas:64-70; LIMITATIONS.md:12).

### 3.3 F-1 — the collection window's upper bound is mislabeled "closed" (blocking, repairable)

The artifact twice describes the source's collection window as closed-closed:

- .abas:48-49: "the lower fence of the closed interval [campaignDeadline,
  campaignCollectionDeadline] (:124-127,158)"
- .abas:107-108: "Lower fence of the closed [deadline, collectionDeadline] window (:124-127,158)"

The pinned source contradicts this: `ValidityInterval.interval a b` is documented "[a,b)" with an
"Exclusive upper bound" field doc (ValidityInterval.hs:57-60, 68-70, sha `6e95be23…`, my read), and
the on-chain conversion fixes `toUpperBound (Just v) = UpperBound (Finite v) False` (:106-107) —
open/exclusive. The window the source's `validCollection` enforces (Crowdfunding.hs:158) is
**[campaignDeadline, campaignCollectionDeadline)**: a validity range ending exactly at
`collectionDeadline` (closed) is *not* contained and rejects in the source.

Why this blocks despite being behaviorally inert: the artifact's provenance block is its A2
traceability record — where the fidelity argument lives — and it positively asserts a property of a
policy-bearing source operator (the collection window's upper closure) that the pinned source's own
documentation contradicts. The campaign's documentation-integrity standard (t17-r3 B-1, codified in
ABA-21's closing paragraph: a justification/record contradicted by the pinned bytes "must not stand
as the record of final disposition … even when it under-claims") makes record-vs-source
contradictions review-blocking independent of acceptance impact. This is a time-fence contract; the
window boundary is its central semantic. The failure direction is conservative (nothing in the
artifact accepts more because of it; the gapped fence is accurately recorded in LIMITATIONS.md:9,
which makes no closure claim), so it is a repairable class-1 correction, not a class-4 fabrication —
exact correction in §8 (C-1).

Everything else in the fidelity record checked out true (§3.2 table, §4).

## 4. Class 4 — honesty: PASS

Claims audited TRUE (each against my own reads/runs):

- Every source line citation in the artifact (:99,136 / :83-93 / :93 / :163-169 / :146-152 / :154-160
  / :171-175 / :130-132,150 / :124-127,158 / :152 / :160 / :137 / :203-212 / :214-230 / :235-254 /
  :192-197 / :258-279) — all verified against the sha-verified source file; all accurate (F-1's
  closure label excepted, scored in §3).
- "USES CampaignV1 … deliberately distinct from sibling CU-011's CrowdfundDatumV1 and CU-012's
  CampaignDatumV1" (:72-79) — my grep/read: CU-011….abas carries `CrowdfundDatumV1`,
  CU-012….abas:85 carries `USES CampaignDatumV1`; `CampaignV1` collides with neither ✓.
- "the CU-154/CU-135 pattern" and "CU-112 and CU-154 precedent" for relocation + inclusive `>=` —
  CU-154 (W1, review-log "ACCEPT (W1 round 2, FINAL)", my ledger read) spells `>=` for the same
  `Interval.from`-contains helper in this same repo (.abas:64-65) and uses the same USES-stand-in;
  CU-135 (W2 sibling) likewise ✓.
- "the source's own refund tx builder (:222) emits the same closed lower bound" — :222 is
  `Constraints.mustValidateInTimeRange (refundRange cmp)` ✓.
- Trust-model safety claim (:29-35) — verified by my own analysis (§3.2, parameter-relocation row) ✓.
- Net acceptance relation (:64-70; LIMITATIONS.md:12) — true per my derivation (§3.2) ✓.
- LIMITATIONS.md adabasic section (:9-16): upper-fence gap ✓, relocation disclosure ✓, datum
  flattening + module-naming disclosure ✓, 1 ms band ✓, off-chain exclusion ✓, "parse route NOT run
  by the lane; controller verifies (A5/A6)" ✓ consistent with VERIFICATION.md carrying the
  controller's 2026-09-26 gate run. The lane-uncertainties paragraph honestly flags both judgment
  calls (fail-closed spelling shape; `>=` grounding) for this review ✓.
- SOURCE.md (:3-15): every field verified against my own hashes and the ledger ✓; "Provenance
  verified by lane: yes" is consistent with the header sha matching the corpus file (I re-verified
  independently) ✓.
- VERIFICATION.md adabasic entry (:11-14): command, exit 1, state, diagnostic — **reproduced by me
  byte-identically** (§6). No fabricated verification data anywhere in the cell.
- F-1 itself is not an honesty defect: it does not overstate fidelity (the arm it describes is
  disclosed as fail-closed; nothing claims broader coverage), no limitation is missing, and the
  direction is conservative. Scored as a repairable class-1 record correction (§3.3).

## 5. Class 5 — license/provenance: PASS (two controller-reconciliation observations, not scored)

Header (:1-12) carries all A1 fields with verified values: unit-id ✓ (= coverage.jsonl `unit_id`),
corpus-row CC-0136 ✓, source-repo ✓, source-commit ✓ (= pin), source-path ✓, source-sha256 ✓ (my
hash), license Apache-2.0 ✓ (corpus LICENSE file, my read — permissive, no A8 issue), purpose
spending ✓ (single-purpose source), base-commit ✓ (= pin, ancestor-verified), reviewer `queued` ✓
(correct for a first-round artifact, ABA-24(1); ledger agrees). Header key casing (lowercase)
matches the campaign-normalized convention of accepted CU-154/CU-135 headers (my reads), not the
illustrative casing of ABA-02's DO block.

- **O-1 (observation, not scored) — date token.** Header :10 `' date: 2026-09-24`; SOURCE.md:12 says
  "Translation date: 2026-09-26"; VERIFICATION.md:3 dates the gate 2026-09-26; coverage.jsonl
  `"date": "2026-09-26"`; the W2 selection document itself is dated 2026-09-26 and first committed
  2026-09-26 09:45 (`45887376e`, my `git log`). The token is uniform across all 24 W2 adabasic
  headers (my sweep: 24 × `' date: 2026-09-24`), so it is a wave-level token, not a lane invention;
  2026-09-24 is also the campaign's T-22 normalization-stamp date (every W1 ledger row carries
  `"t22_normalized": "2026-09-24"`, my `git show f691684c1` read) and a documented campaign work day
  (the 2026-09-24 third substitution, CLAUDE.md), so a dispatch/brief-prep date origin is plausible
  and falsity is not demonstrable. The campaign's final-accepted corpus tolerates equivalent offsets
  (CU-001-adabasic stands accepted-final with header 2026-09-22 vs ledger 2026-09-23, my sweep +
  ledger read). STATUS.md routes "lane-id/date normalization" as controller-owned wave-systemic
  items ("Lanes correctly routed wave-systemic items … back", my read). Recorded for controller
  reconciliation (a wave sweep aligning headers to ledger dates, or a documented wave-token rule);
  **not** scored as wrong header data.
- **O-2 (observation, not scored) — lane token padding.** Header :11 `' lane: w2-cu-0136-adabasic`;
  coverage.jsonl's machine key is `w2-cu-136-adabasic` (unpadded; my read). The padded form is the
  controller-applied T-22 wave-integration normalization convention — commit `f691684c1` re-stamped
  146 headers (`' lane: w1-cc-0001-adabasic` → `' lane: w1-cu-0001-adabasic`, my `git show` of that
  diff) and all 24 W2 headers carry the same zero-padded form (my sweep); final-accepted W1 artifacts
  stand in the tree with the padded form (CU-001 et al.). ABA-24(2)'s substantive demand — unit-based
  `cu` ids, retired CC-row pilot pattern, matching the coverage row's unit — is satisfied; the
  padding offset between the human-facing header token and the ledger machine key is a documented,
  controller-tracked systemic convention. Recorded for controller reconciliation; not scored.

## 6. Class 6 — parse evidence: PASS; A6 both limbs → a6_confirmed = true

- VERIFICATION.md (:9-14) records: command `dune exec adabasic -- parse <artifact>` (executed via
  `_build/install/default/bin/adabasic`), exit 1, state `parse-rejected-route-prelock`, diagnostic
  `…abas:82:1: [ABAS-E2101] TARGET requires a dotted target name`, dated 2026-09-26 (W2 authoring
  gate), pinned at `2c2700dcc…`.
- My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas`
  → **exit 1**, single diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas:82:1: [ABAS-E2101] TARGET requires a dotted target name`
  — byte-identical to VERIFICATION.md:14 and to the coverage.jsonl `diagnostic` field (my read).
- Route-register confirmation: the same binary rejects the **locked fixture itself** —
  `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` →
  exit 1, `…/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` (my
  run). The artifact's failure at :82 (its `TARGET PlutusV3` line) is the pre-lock route rejecting
  the locked spelling — evidence, not a defect (rubric §5; ABA-19); the artifact must not be weakened
  to satisfy the route.
- A6: (a) every locked-surface form used is sanctioned (§2 inventory; the rejected form among them is
  the fixture's own `TARGET PlutusV3`); (b) the failure is reproduced by me and logged. →
  **a6_confirmed = true**. F-1's correction touches comments only (:48-49, :107-108), so the
  sanctioned-form inventory and the diagnostic are unaffected; the revise lane re-runs the gate pro
  forma (A5) and the round-2 reviewer re-confirms.

## 7. Idiomaticity (class 3): PASS

Reads like the canonical corpus: `CONTRACT FamilyPlutusAppsCrowdfunding` (ABA-17
`Family<Unit><Phrase>`; same phrase-shape as accepted CU-154 `FamilyPlutusAppsVesting`); PascalCase
validator/local/fields (`Crowdfunding`, `CampaignDatum`, `Contributor`/`Deadline`/
`CollectionDeadline`/`Owner`); short context `Ctx`; UPPERCASE keywords; 4-space-per-level layout;
one statement per line; sign-first gate order per the fixture idiom with the acceptance-neutral
conjunction noted (.abas:94-96 — same note as accepted CU-154.abas:41-42); per-condition `REQUIRE`
with rationale comments (ABA-10); `CASE ELSE` totality per LD-A4; the "… cannot be verified" REJECT
idiom of accepted CU-017; REQUIREs-then-REJECT on the fail-closed arm per the disclosed
CU-012/CU-135 spelling choice (both spellings evidenced in the corpus; the choice is honestly
flagged in LIMITATIONS.md:16 for this review). The 78-line provenance comment block is the
campaign's accepted gap-record shape (CU-154/CU-135/CU-012 all carry comparable blocks). No DON'T
from ABA-01..ABA-24 observed.

## 8. Exact corrections for the revise lane (round 1 of max 2, L-5)

- **C-1 (F-1; class 1; two comment phrases only — no statement changes).** Ground: pinned
  ValidityInterval.hs:57-60 ("Inclusive lower bound …" / "**Exclusive** upper bound …"), :68-70
  ("`interval a b` … In math. notation: [a,b)"), :106-107 (`toUpperBound (Just v) = UpperBound
  (Finite v) False`), consumed by `toPlutusInterval` (:109-110) at Crowdfunding.hs:158.
  - .abas:48-49: replace "the lower fence of the closed interval [campaignDeadline,
    campaignCollectionDeadline] (:124-127,158)" with "the lower fence of the half-open interval
    [campaignDeadline, campaignCollectionDeadline) (:124-127,158; ValidityInterval.interval is
    inclusive-lower / exclusive-upper — ValidityInterval.hs:57-60,68-70,106-110)".
  - .abas:107-108: replace "Lower fence of the closed [deadline, collectionDeadline] window
    (:124-127,158)" with "Lower fence of the [deadline, collectionDeadline) window (:124-127,158;
    upper bound exclusive per ValidityInterval.hs:68-70,106-110)".
  - Optional polish (not required): LIMITATIONS.md:9 may add "(exclusive per ValidityInterval.hs:
    68-70)" after "Collect upper fence inexpressible". The entry makes no closure claim today, so
    this is completeness, not correction.
  - Everything else in the artifact stands as-is, including `' reviewer: queued` (ABA-24(1): revise
    lanes never self-fill) and the `' date:`/`' lane:` tokens (O-1/O-2 are controller-owned
    wave-systemic reconciliation items, §5 — the revise lane must not hand-edit them per-cell
    unless the controller directs the sweep).
  - Re-run the mechanical gate (A5): the route rejection at the TARGET line reproduces identically
    (A6) — never weaken the artifact to satisfy the pre-lock route.

Per L-5 the corrections go to a **new** revise lane with these notes attached.

## 9. Checks run / not run

Run this session (commands and outputs as cited above): `shasum -a 256` on the artifact,
Crowdfunding.hs, ValidityInterval.hs, the corpus LICENSE, the locked fixture, and every repo file in
SHA256SUMS; `_build/install/default/bin/adabasic parse` on the artifact (exit 1, diagnostic quoted in
§6) and on the locked fixture (exit 1, same diagnostic at :2:1); `git merge-base --is-ancestor`,
`git log -1 --format="%ci %h %s"` (HEAD `908fdbacc`, `45887376e`, `f691684c1`), `git show f691684c1`
(T-22 header-normalization diff and coverage.jsonl re-stamp) — all read-only; foreign-comment-syntax
grep (one `{` inside an apostrophe comment); tab/trailing-whitespace checks (`awk`); header
`' date:`/`' lane:` sweeps across all 58 corpus `.abas` files; read-only ledger reads
(corpus-idiomatic/cardano-2026-08-29/coverage.jsonl CU-136/CU-135/CU-012/CU-154 adabasic rows and
the full adabasic lane/date/review listing; STATUS.md regions). Full reads: Crowdfunding.hs (280
lines), the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, sections/adabasic.md,
REVIEW-RUBRIC.md, the locked fixture, CU-154/CU-135/CU-012/CU-017 .abas (precedent artifacts),
ValidityInterval.hs (:55-110 region), my own extraction of PHASE8-DESIGN-ACTIONS.html (LD-A3 fixture
exposition incl. the `ValidityStart` normalization text, LD-A4 supplemental SELECT CASE/REJECT block,
FAM-1/FAM-2 regions); peer-dossier convention cross-check: w2-r1 CU-135-adabasic REVIEW.md (header +
§4/§5 regions incl. its date-token treatment) and w1-r1 CU-154-adabasic REVIEW.md (conventions,
F-3/F-4 precedent) — verdict derived independently.

Not run / not checked: no `dune build`, no `make` (forbidden; the pre-existing install binary was
used and emitted exactly the logged diagnostic — no stale-executable condition arose); no corpus
code executed (read and hashed only); the sibling `.cabol/.clog/.karda/.pascard` artifacts and their
gate entries were not reviewed or re-run (outside this ask — their VERIFICATION.md sections were
read only as part of the unit docs); the plutus `Interval.contains`/bound-ordering implementation
was not re-derived from the vendored plutus repo (the closure facts used here come from the pinned
plutus-apps ValidityInterval.hs's own doc comments and conversion functions, which suffice for F-1;
my refund-band derivation uses the standard bound ordering as documented in LD-A3/ABA-14 terms);
waves/W2-selection.md read only for its date line; the translator's self-report was never sought
(bias control).

## 10. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider
per the user's 2026-09-24 third substitution (CLAUDE.md); dispatch boilerplate date 2026-09-22,
session executed 2026-09-26; campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review
round 1 (campaign plan T-21). Reviewer is not the author (independent spawn; author lane
`w2-cu-0136-adabasic` per artifact header / `w2-cu-136-adabasic` per coverage.jsonl). Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-136-plutus-apps-use-case-crowdfunding-adabasic/`
(this file + SHA256SUMS).

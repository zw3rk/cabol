# VERDICT: ACCEPT — CU-135-plutus-apps-use-case-auction × adabasic (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed
  2026-09-26 (host date, my `date`-consistent session); the dispatch's identity block carried the
  boilerplate date 2026-09-22 — recorded here so provenance is not misstated. This is the first
  review round for this cell; the artifact's `reviewer: queued` token is correct per ABA-24(1).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120
  artifacts across 24 units…", my `git rev-parse HEAD`), branch
  `integration/corpus-idiomatic-translation-20260917`. The unit directory is clean at HEAD
  (`git status --porcelain -- <unit dir>` → empty, my run).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.abas`
  sha256 `99bb314836ad0e520922bd75179cc211333286ed2857efdd136d90bf442f0d17` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value.
- source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Auction.hs`
  sha256 `3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae` — verified by my own
  `shasum -a 256`; equals the dispatch value and the artifact header/SOURCE.md claim. Read **in
  full** (373 lines).
- verdict: **ACCEPT** — zero blocking findings in all six rubric classes; controller recording:
  **accepted-pending-route** (`parse-rejected-route-prelock`, reproduced and logged — §6).
- a6_confirmed: **true** — both limbs: (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2 form inventory, form by form); (b) the route parse
  failure is reproduced by me byte-identical to VERIFICATION.md's adabasic entry (§6).

Bias control: I never saw any translator self-report (none is in the repo and none was requested).
SOURCE.md/LIMITATIONS.md were controller-assembled from lane self-reports; every testable claim in
them was audited against the source and the repository (§4); none was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source on-chain policy (my full read of Auction.hs): the unit's subject is the state-machine
**spending** validator — `mkValidator = SM.mkValidator . auctionStateMachine` (:165-167) over
`auctionStateMachine (threadToken, params)` (:157-163) with step function `auctionTransition`
(:123-154). Datum `AuctionState = Ongoing HighestBid | Finished HighestBid` (:80-84) over
`HighestBid{highestBid :: Ada, highestBidder :: Address}` (:69-77); redeemer
`AuctionInput = Bid{newBid, newBidder} | Payout` (:111-117); parameters
`(ThreadToken, AuctionParams{apOwner, apAsset, apEndTime})` (:57-66, :158). Single purpose
(spending); the thread-token one-shot mint lives in the SM library, not this file — no
purpose-swap question arises.

Trace of every policy-bearing element (artifact ↔ source, all line refs verified against my read):

| Source element | Artifact disposition | Evidence |
|---|---|---|
| Bid guard `newBid > highestBid` (:131) | Recorded gap (redeemer payload binding unattested, ABA-20); leg fails closed | `.abas:34-47,91-95`; LIMITATIONS.md:9 |
| Refund conditional `highestBid == 0` (:132) | Recorded gap (no equality/numeric literal on locked surface) | `.abas:37-39`; LIMITATIONS.md:10 |
| Refund output `mustPayToAddress highestBidder …` (:133) | Recorded gap (output/value access) | `.abas:43-45`; LIMITATIONS.md:9 |
| Bid fence `mustValidateInTimeRange (Interval.lessThan $ 1 + apEndTime)` (:134) | Recorded gap (upper bound; only `Ctx.ValidityStart` exposed, full-interval spelling unattested, ABA-20) | `.abas:39-42`; LIMITATIONS.md:11 |
| Escrow accounting `noAdaValue / - highestBid / + newBid` (:138-140) and continuation datum (:137) | Recorded gap (value/output access) | `.abas:42-45`; LIMITATIONS.md:9 |
| Payout fence `mustValidateInTimeRange (Interval.from apEndTime)` (:146) | **EXPRESSED, decision-exact**: closed lower bound → LD-A3 "closed t becomes t" → `REQUIRE Ctx.ValidityStart >= AuctionDatum.EndTime` (inclusive `>=` family, CU-112/CU-154 precedent) | `.abas:96-99`; fixture :11; Phase 8 LD-A3 |
| Owner payout `mustPayToAddress apOwner (toValue highestBid)` (:147) | Recorded gap; leg fails closed after the time gate | `.abas:100-102`; LIMITATIONS.md:12 |
| Asset payout `mustPayToAddress highestBidder apAsset` (:148) | Recorded gap (apAsset is a multi-asset Value — untypeable) | `.abas:100-102`; LIMITATIONS.md:12,15 |
| Final state `Finished h`, `stateValue = mempty` (:149) | Recorded gap | `.abas:53-57`; LIMITATIONS.md:12 |
| Catch-all `_ -> Nothing` (:152-154) incl. all `(Finished, _)` inputs; `isFinal Finished` (:162-163) | Covered by the net relation: every artifact leg rejects unconditionally, so the class the source rejects is rejected here too — stated explicitly in the header | `.abas:58-61,103-104` |
| Thread-token continuity `SM.mkStateMachine (Just threadToken)` (:160) | Recorded gap (no token/value spelling) | `.abas:29-32`; LIMITATIONS.md:14 |
| Parameters apOwner/apEndTime (:57-66) | Relocated to the decoded datum (ABA-24(3) default; CU-154 pattern — verified: CU-154 `.abas:18-19,28,32` does the identical relocation); disclosed as instance/trust-model change | `.abas:21-28`; LIMITATIONS.md:15 |
| apAsset, ThreadToken | Not carried (untypeable Values); feed only gapped legs | `.abas:29-32`; LIMITATIONS.md:15 |
| `AuctionState` Ongoing/Finished discrimination | Flattened into the flat datum record (no in-file TYPE declarations, ABA-20); disclosed | `.abas:73-80`; LIMITATIONS.md:16 |
| `initialState` seller-self seeding (:105-106) | Datum-carried, disclosed | `.abas:26-29` |
| Off-chain clients `auctionSeller` (:218-238), `auctionBuyer` (:351-368), bid endpoint (:289), promise loop (:277-320) | Not rendered — off-chain contract code; disclosed | `.abas:63-66`; LIMITATIONS.md:17 |

Header line-ref audit (spot-verified against my source read): `:158-167` (SM+mkValidator) ✓,
`:69-84` ✓, `:111-117` ✓, `:123-154` ✓, `:57-66` ✓, `:105-106` ✓, `:131/:132/:134/:138-140` ✓,
`:144-150`, `:146/:147/:148/:149` ✓, `:152-154` ✓, `:162-163` ✓, `:218-238` ✓, `:351-368` ✓.

Posture: ABA-22 rung (b) fail-closed per leg, with the mandatory net-acceptance sentence present
and correct — "the artifact accepts no spends at all … strictly stronger than the source"
(`.abas:68-71`; LIMITATIONS.md:12). No silent simplification found. Source Payout requires no
signature (`Auction.hs:144-150`, my read) and the artifact adds none — LIMITATIONS.md:13 correctly
states the CU-005/CU-006 seller-signature tightening does not apply to this source (verified: this
source's Payout has no signer constraint, unlike the CU-005 aiken template).

**No finding.**

## 2. Surface legality (blocking) — PASS

Form-by-form inventory of the artifact body (`.abas:82-107`) against sanction:

| Form (line) | Sanction |
|---|---|
| `CONTRACT FamilyPlutusAppsAuction` (:82) | fixture :1; ABA-01/ABA-17 |
| `TARGET PlutusV3` (:83) | fixture :2; LD-A3 ("TARGET PlutusV3 selects the versioned ledger ABI", Phase 8 authority — my extraction); ABA-03 |
| `USES AuctionStateV1` (:84) | fixture :3 form; campaign datum-module stand-in disclosed (`.abas:73-80`), matching accepted precedents CU-005 (`USES AuctionDatumV1`) and CU-154 (`USES VestingParamsV1`) — both verified by my reads; no schema products resolve at base 2c2700d |
| `VALIDATOR Auction` + `SPENDING CONTEXT Ctx` (:86-87) | fixture :5-6; LD-A3; ABA-04 |
| `DIM AuctionDatum AS AuctionState = Ctx.Datum` (:88) | fixture :7; LD-A3; ABA-07 (module `AuctionStateV1` / type `AuctionState` naming mirrors the fixture's `VestingDatumV1` / `VestingDatum`) |
| `SELECT CASE REDEEMER` / `CASE Bid` / `CASE Payout` / `CASE ELSE` / `END SELECT` (:90-105) | LD-A4 supplemental form verbatim shape (my extraction of the Phase 8 authority: "SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT … CASE ELSE REJECT \"unsupported redeemer\" END SELECT"); ABA-12 |
| `REQUIRE Ctx.ValidityStart >= AuctionDatum.EndTime` (:99) | fixture :11 pattern; LD-A3 ValidityStart normalization; ABA-14 |
| `REJECT "…"` quoted messages (:95, :102, :104) | LD-A4 supplemental; ABA-06; FC05 `port.abas:25` attestation |
| Apostrophe comments throughout | LD-A3 ("comments start with apostrophe or REM"); ABA-02/ABA-18 |
| `END VALIDATOR` / `END CONTRACT` (:106-107) | fixture :14-15 |

No invented syntax, no pre-lock/locked mixing (ABA-19), no cross-language leakage, no
pseudo-imports, no embedded UPLC, no `CONST`/literal identity spelling (ABA-16 respected — Owner is
datum-carried, not fabricated). Route behavior was NOT used as the legality test (the pre-lock
route rejects the locked fixture itself; verified drift gate, §6).

**No finding.**

## 3. Idiomaticity (quality) — PASS

Naming follows ABA-17: `CONTRACT FamilyPlutusAppsAuction` (Family<Unit><Phrase>, PascalCase),
validator `Auction`, context `Ctx`, typed local `AuctionDatum`, datum fields
`HighestBid`/`HighestBidder`/`Owner`/`EndTime` PascalCase mirroring the source ABI names, keywords
UPPERCASE. Layout follows ABA-18: four-space indent per level, one statement per line, apostrophe
rationale comments. The `CASE`-body indentation (8/12 spaces) matches accepted CU-005's
`.abas:34-50` exactly (my read). REJECT messages are lower-case prose exactly as in LD-A4's
example; the Bid message "bid policy is not enforceable on this surface" is the same string as the
accepted CU-005's — consistent campaign idiom. Per-leg REQUIRE-then-REJECT ordering matches the
ABA-22(b) / CU-017 ladder precedent cited by the style guide.

**No finding.**

## 4. Honesty (blocking) — PASS

Audited every testable claim; none credited as proof:

- SOURCE.md: row CC-0135 ✓, repo IntersectMBO/plutus-apps ✓, pin dbafa0ff… ✓, path ✓, source
  sha256 ✓ (my shasum), license Apache-2.0 ✓ (LICENSE file at the pin reads "Apache License
  Version 2.0", my read; sha256 `69ce9460…` — identical to the pin's LICENSE hash recorded in the
  accepted CU-154 w1-r2 dossier), base commit ✓, purpose spending ✓, category Auction/W2 ✓.
- LIMITATIONS.md (adabasic section, :9-20): every entry verified against my source read and the
  style guide — see §1 table. The lane uncertainties (:20) are accurate: forms match accepted
  CU-005/CU-006/CU-154 precedent (CU-005 and CU-154 verified by my reads; CU-006 same-wave sibling
  posture consistent with its LIMITATIONS entry here), reviewer token `queued` per ABA-24(1) ✓
  (artifact :12), flat field set {HighestBid, HighestBidder, Owner, EndTime} matches the artifact's
  schema note ✓.
- VERIFICATION.md adabasic entry: reproduced byte-identically by me (§6) — exit 1,
  `…abas:83:1: [ABAS-E2101] TARGET requires a dotted target name`. Not fake.
- The artifact's own provenance comments claim nothing beyond what I traced (§1); the
  net-relation sentence ("strictly stronger") is true: the source accepts well-formed higher bids
  in-window (:131-142) and payouts at/after the deadline (:144-150); the artifact accepts nothing.
- Observation (non-blocking, not a fidelity overstatement): SOURCE.md:12 labels
  "Translation date: 2026-09-26" while the artifact header carries `date: 2026-09-24`. The header
  value matches the W2 wave sibling convention (CU-136/CU-138/CU-139/CU-144/CU-148/CU-149/CU-152
  adabasic headers all carry 2026-09-24 — my grep), i.e. the lane authoring date; SOURCE.md is
  controller-assembled at the wave gate (2026-09-26, matching VERIFICATION.md:3). Cosmetic
  metadata mismatch between companion and header; both dates are individually consistent with the
  wave's timeline (W2 authoring commit 908fdbacc exists at HEAD). Recorded for controller
  awareness; not scored as a defect.

**No finding.**

## 5. License/provenance (blocking) — PASS

Artifact header (`.abas:1-12`) carries all A1 fields with verified values: unit-id, corpus-row
CC-0135, source-repo, source-commit, source-path, source-sha256 (my shasum match), license
Apache-2.0 (permissive — no A8 issue), purpose spending, base-commit 2c2700dcc…, date 2026-09-24
(wave convention, §4), lane `w2-cu-0135-adabasic` (unit-based per ABA-24(2)), reviewer `queued`
(correct for a first-round artifact per ABA-24(1)). SOURCE.md corroborates each field. Header key
casing (lowercase) matches the campaign-normalized convention seen in accepted CU-005/CU-154
headers (my reads), not the illustrative casing of ABA-02's DO block.

**No finding.**

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md:11-14 records command `dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…abas:83:1: [ABAS-E2101] TARGET requires a dotted target name`.

My reproduction (run from /Users/angerman/Projects/zw3rk/cabol):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.abas:83:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Byte-identical to VERIFICATION.md. The rejected line 83 is `TARGET PlutusV3` — the **locked**
spelling (fixture :2, LD-A3), which the pre-lock route rejects because it still demands the old
dotted `TARGET Cardano.PlutusV3`. This is the expected A6 posture, not a defect. Corroborating
gate: `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the
Phase 8 authority", exit 0 (my run), confirming the route/fixture drift state at this base.

A6 determination: **a6_confirmed = true** — (a) every locked-surface form used is
fixture/LD-A3/LD-A4/style-guide sanctioned (§2 inventory); (b) the parse failure is reproduced and
logged (here and VERIFICATION.md). Controller recording: **accepted-pending-route**; the artifact
must not be weakened to satisfy the pre-lock route (rubric §5).

---

## Checks run (all by me, this session)

1. `shasum -a 256 <artifact>` → `99bb3148…0d17` = dispatch value.
2. `shasum -a 256 <corpus Auction.hs>` → `3fd231d2…05ae` = dispatch/header/SOURCE.md value.
3. Full read of Auction.hs (373 lines); full read of the artifact (107 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` = the style
   guide's pinned value.
5. `python3 scripts/test/family/check_locked_fc01_sources.py` → pass, exit 0.
6. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic at 83:1
   [ABAS-E2101] (reproduces VERIFICATION.md exactly).
7. Phase 8 authority HTML text extraction (LD-A3/LD-A4 bodies: TARGET/USES/DIM/ValidityStart
   normalization; SELECT CASE/REJECT supplemental form; "never manufactures a branch"; FAM-2 "never
   hashes a label").
8. Sibling precedent reads: CU-005 `.abas` (header convention, USES stand-in, fail-closed SELECT
   CASE, identical Bid REJECT string), CU-154 `.abas` (parameter-relocation pattern,
   `USES VestingParamsV1`), FC05 `port.abas` (`REJECT "unknown vault action"`); W2 sibling header
   date grep (2026-09-24 wave convention).
9. `git rev-parse HEAD` → 908fdbacc…; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes;
   `git status --porcelain -- <unit dir>` → clean; `git log --follow` on the artifact → introduced
   in the W2 authoring commit 908fdbacc.
10. Read of plutus-apps LICENSE at the pin → Apache License 2.0.
11. `shasum -a 256` on all dossier-recorded files (see SHA256SUMS).

## What I did NOT check

- The sibling-language artifacts in the unit directory (.cabol/.clog/.karda/.pascard) and their
  VERIFICATION.md sections — separate review cells; I neither ran their routes nor audited their
  LIMITATIONS entries (I read the full unit LIMITATIONS.md for context only).
- Compilation/lowering beyond the parse route (the campaign's A5/A6 mechanical gate is the parse
  route; no `dune build`/`make` was run, per the dispatch's hard law).
- Corpus execution of any kind (read-only per law).
- CU-006's accepted artifact bytes directly (cited by the lane as posture precedent); I verified
  the equivalent precedents CU-005 and CU-154 by direct read instead.
- The translator's self-report (not in the repo; never requested — bias control, plan §9).

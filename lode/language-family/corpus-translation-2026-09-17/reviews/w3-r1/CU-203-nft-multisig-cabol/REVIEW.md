# REVIEW — CU-203-nft-multisig × cabol (W3 review round 1)

**VERDICT: ACCEPT** — record coverage as **`accepted-pending-route`** (rubric §5 / plan A6:
**a6_confirmed = true** — every locked-surface form the artifact uses is
authority-sanctioned, and the pre-lock parse rejection is reproduced and logged).
Zero blocking findings in all six rubric classes. Two non-blocking observations are
recorded below (O-1, O-2); neither requires a revise round.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2);
  date 2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.cabol`
  (sha256 `72558ff0b67ffa91fadc7c6f231a0601a8e3aea36851c8ee4311a2f784f3d296` — re-verified
  by me, see checks).
- **Corpus source of record:** repo `lley154/helios-examples`, commit
  `186166e1a8dff66b1ddc6a064bc28f322e57150d`, path `nft-multisig/pages/index.tsx`,
  expected sha256 `a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758` —
  read in full (353 lines) and hash re-verified by me.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`;
  style authority `sections/cabol.md` (CBL-01..CBL-30), LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol`, FC00–FC07 canonical set,
  Phase 8 authority. Bias control: no translator self-report was read, requested, or
  reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality and
  credited only where independently confirmed.

---

## 1. Fidelity — PASS

The row's on-chain policy is the Helios `mintScript` template string embedded in the
page (`index.tsx:168-196`, compiled at `:201`); everything else is off-chain driver.
Verified line-by-line against my full read of the source:

- **Subject choice** — embedded minting policy, off-chain driver dropped and disclosed
  with correct ranges (wallet connect 86-128, tx assembly 162-256, CIP-721 metadata
  241-251, signing flow 262-307 — all match the source I read). Row defines an on-chain
  validator, so CBL-29 subject arbitration is not needed; sibling sections of
  LIMITATIONS.md record the same subject across the unit.
- **NFT1 (`index.tsx:188`, exact `value_minted == Value::new(assetclass, 1)`)** —
  spelled `.cabol:174-203` as the CU-201 four-guard conjunction:
  `PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE` census
  (policy-count = 1 at :180, foreign-count = 0 at :183), `INSPECT MINT-VALUE TALLYING
  WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID` = 1 (:188-193), and
  `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-NFT-NAME RETURNING WS-MINT-QTY`
  = 1 (:198-203). The conjunction is exact for the source's single-entry Value: one
  policy entry that is the current policy, exactly one token name under it, and that
  name at quantity 1 — the pilot-accepted CU-201 decomposition, unchanged.
- **NFT2 (`index.tsx:189-191`, `tx.inputs.any(... == outputId)`)** —
  `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` + `IF WS-AUTH-COUNT IS
  LESS THAN 1 → REJECT` (:208-212): at-least-one semantics preserved (`.any`), not
  FC04's exactly-once spelling — the correct direction for this source.
- **NFT3-5 (`index.tsx:192-194`, three `tx.is_signed_by`)** — three
  `VALIDATE SIGNATURE OF WS-{BUYER,SELLER,ADMIN}-PKH USING TX-INFO OF SCRIPT-CONTEXT`
  statements (:217-222), conjunction as in the source.
- **ADMIN literal** — source `index.tsx:144`
  `PubKeyHash.fromHex("b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682")`
  vs artifact `.cabol:110-111` `VALUE x"b9abcf…c27682"` — byte-compare run: identical
  (56 hex chars = 28 bytes → PIC X(28)).
- **Parameters** — TX_ID/utxoIdx (:170-172), BUYER/SELLER (:173-174), token name (:183)
  are mint-time injections with no source literal; translated as disclosed deployment
  placeholders (`SELECT … UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` :95-96;
  `PIC X(28) VALUE SPACES` ×2 :108-109; `PIC X(32) VALUE SPACES` :107) with the
  trust-model change recorded (LIMITATIONS.md cabol section, CBL-30(3)).
- **Redeemer** — source sends `ConstrData(0, [])` (:212) and never inspects it;
  artifact declares `02 REDEEMER USAGE DATA.` (:152) and never inspects it. Faithful.
- **Trace labels** `NFT1:`..`NFT5:` (:188-194) dropped as non-policy diagnostics —
  disclosed (CU-205 DN1..DN5 precedent).
- **Net acceptance relation** (CBL-28) — stated with direction in banner (:66-77) and
  LIMITATIONS: exact on all five legs with placeholders resolved; fail-closed while
  unresolved (different name reads 0 at the probe; unfilled signer matches no real
  signatory; placeholder ref matches no spent input). Direction is correct.
- **Purpose preserved** — minting throughout (header `purpose: minting`,
  `MINTING-POLICY-OF`, `MINTING-INFO USAGE DATA TAG 0`); never swapped.

## 2. Surface legality — PASS (A3/A7)

Every form is sanctioned by LOCK, the FC00–FC07 canonical set, the style guide, or an
accepted same-language precedent (artifact line → authority):

- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (:83) → FC04:5, CU-201:17 (CBL-04).
- No `SCRIPT-PURPOSE.` on the locked tagged LINKAGE; purpose in banner (:8) → CBL-04
  locked-surface rule (LD-C3); identical shape in accepted CU-201.
- `COMPILER-TARGET. CARDANO-UPLC-V3.` (:87) → FC01:11/all FC (CBL-05).
- `ON-CHAIN-IO SECTION. / REFERENCE-INPUT-CONTROL. / SELECT … ASSIGN TO UTXO-REFERENCE`
  (:88-96) → FC04:18-22, CU-201:44-49, CU-092:120-121 (placeholder spelling).
- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` + 16-field positional TxInfo with `FILLER
  USAGE DATA. *>` skippers (:125-146) → LOCK:10-29 verbatim forms (CBL-09); field
  count/order matches LOCK exactly (mint at position 4, signatories at 8).
- `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (:137-139) →
  LOCK:20-22 verbatim.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (:133) → CU-201:71 (accepted
  pilot precedent).
- `02 MINTING-INFO USAGE DATA TAG 0. / 03 POLICY-SYMBOL USAGE DATA.` (:160-161) →
  CU-201:89-90.
- `PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE … END-PERFORM` (:174-179) →
  CU-201:100-106.
- `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` (:188-190) → CU-201:115-117,
  FC04:58-60.
- `CALL "value-of-mint-asset" … RETURNING` (:198-200) → CU-201:127-128; the builtin
  exists in the compiler (`src/cps/transform.ml:2715` at HEAD, `:2676` at the pinned
  base commit `2c2700dcc`, registered `:3568`/`:3611` respectively) and takes
  (policy, name) with both operands lifted to Data — matching the LIMITATIONS claim.
  The period-less `CALL … RETURNING` followed by `IF` (:200-201) is sanctioned by the
  parse-verified canonical FC06:48-49.
- `INSPECT TX-INPUT TALLYING … FOR MINT-AUTH-UTXO` (:208-209) → FC04:50-51,
  CU-201:137-138.
- `VALIDATE SIGNATURE OF <WS-item> USING TX-INFO OF SCRIPT-CONTEXT` (:217-222) →
  LOCK:48-49 (qualified form), CU-205:169-170 (qualified WS-subject, W2-r2 ACCEPT),
  CU-147:171 (WS-subject). The lane's uncertainty #1 (minting-LINKAGE route for this
  shape unexercised) is honestly recorded and is a route question, not a sanction
  question — A3 is judged by sanction.
- `VALUE x"<56-hex>"` into `PIC X(28)` (:110-111) → CU-205:102-103 (same hash, W2-r2
  ACCEPT).
- `PIC X(32)/X(28) VALUE SPACES` placeholders (:107-109) → CBL-30(3) (CU-084 DO),
  CU-092:132, CU-147:113.
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language spellings
  (no `==`, no `tx.inputs`, no camelCase — mechanically scanned during my read).
- W3 mint-route note (ask): not applicable to this artifact — it uses the CU-201
  locked-surface mint idiom family, not the teaching route's
  MintsExactlyOne/AuthoritySpent forms, and composes no pragma+teaching-forms mix.

## 3. Idiomaticity — PASS (A4)

Reads like FC04/CU-201: numbered policy steps as column-7 comments (CBL-23), five
distinct `REJECT BECAUSE` literals (CBL-07), verb-noun paragraph `VALIDATE-MULTISIG-MINT`
(CBL-20), `WS-` scratch prefixes (CBL-21), PIC conventions per CBL-22 (key hashes
X(28), token name X(32), qty `S9(18) COMP-5`, counters `9(2)`), word relationals
(CBL-13), `ACCEPT.` last (CBL-07), `END CONTRACT` closer (CBL-01). Column discipline
mechanically verified (CBL-02): 0 tabs, 0 misaligned comment flags, division/section/
01-level/paragraph names all at Area A col 8, sentences in Area B. Lane id
`w3-cu-0203-cabol` matches the accepted-sibling convention (`w3-cu-0092-cabol`,
`w3-cu-0147-cabol`, `w2-cu-0205-cabol` — checked). Deviations from CU-201 (SIGNATORY
declared instead of FILLER; name operand a WS item instead of `x""`) are source-driven
and correctly directed.

## 4. Honesty — PASS (A2/A10)

- SOURCE.md: provenance fields match my independent verification (both sha256s);
  purpose `minting` matches the artifact header.
- LIMITATIONS.md cabol section: every entry audited — line ranges against the source
  (all correct), gap recordings against the artifact (all accurate), net-relation
  sentence present with correct direction. The lane-uncertainty citation
  `src/cps/transform.ml:2676-2688` for `value-of-mint-asset` is exact **at the pinned
  base commit** (`git show 2c2700dcc:src/cps/transform.ml` → `:2676 and
  value_of_mint_asset`; HEAD drift to :2715 is post-base). The semantic claim (operand
  lifted to Data, exact map lookup) matches the code I read.
- VERIFICATION.md data is genuine: I reproduced exit 1 and the identical diagnostic
  (below). Parse/compile honestly recorded as not run by the lane, controller-owned.
- All banner cross-references spot-verified exact: CU-092:121 (`SELECT …
  UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER".`), CU-092:132 (`05 WS-CARD-NAME PIC X(32)
  VALUE SPACES.`), CU-147:113 (`05 WS-AUTHORITY-KEY PIC X(28) VALUE SPACES.`),
  CU-147:171 (`VALIDATE SIGNATURE OF WS-HOLDER-KEY`), CU-205:102-103 (WS-ADMIN-PKH
  hex VALUE), CU-205:169-170, CU-201:137-141, and the source-side ranges
  (168-196/201, 142-144, 170-175, 181-184, 188-194, 212).

## 5. License/provenance — PASS (A1/A8)

Header block `.cabol:1-12` carries every A1 field: unit-id CU-203-nft-multisig,
corpus-row CC-0203, repo `lley154/helios-examples`, pin
`186166e1a8dff66b1ddc6a064bc28f322e57150d`, path `nft-multisig/pages/index.tsx`,
source-sha256 (verified), license MIT (row license; not GPL/AGPL, no A8 hook),
purpose minting, base-commit `2c2700dcc…`, date 2026-09-27, lane `w3-cu-0203-cabol`,
reviewer `queued` — correct for a first-round artifact (no earlier round exists;
no CU-203-cabol dossier preceded this one). SOURCE.md mirrors all fields.

## 6. Parse evidence — PASS (A5/A6)

VERIFICATION.md records command (`dune exec cabol -- parse`, executed via
`_build/install/default/bin/cabol` snapshot), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line matching the reproduction. My
own reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.cabol:125:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.cabol:125:36: Syntax error
 125 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Matches the recorded exit, state, and diagnostic (the recorded line is the truncated
`…:125:36: Sy` prefix of the identical first line). The rejected form is the
LOCK-sanctioned `USAGE DATA TAG 0` tagged-LINKAGE declaration (LOCK:10) — the same
pre-lock rejection the style guide documents for LOCK itself (`Unknown keyword '0'`).
Evidence, not a defect (A6).

**A6 determination: confirmed.** (a) every locked-surface form in the artifact is
authority-sanctioned (section 2 above); (b) the parse failure is reproduced and logged
(VERIFICATION.md + this review). The artifact is eligible for `accepted-pending-route`.

---

## Non-blocking observations (no revise round required)

- **O-1 (informational, fidelity-recording completeness).** The disclosed width caveat
  (banner :73-77, LIMITATIONS) names the padded-shorter-name failure; names **longer**
  than 32 bytes are unrepresentable in `PIC X(32)` and would read 0 at the probe
  (fail-closed vs the source, which can configure any UTF-8 length). This direction is
  covered by the recorded "a minted name other than the configured bytes reads 0"
  sentence; recording it more explicitly would be nice-to-have only.
- **O-2 (informational, citation precision).** Banner :50 cites `LOCK:48` for "the
  declared TxInfo SIGNATORY view"; LOCK:48 is the `VALIDATE SIGNATURE … USING TX-INFO`
  idiom line — the view declaration itself is LOCK:20-22. The idiom citation is
  accurate as written; no correction required.

## Checks run (this session)

1. `shasum -a 256` on the artifact → `72558ff0b67ffa91fadc7c6f231a0601a8e3aea36851c8ee4311a2f784f3d296` (matches ask).
2. `shasum -a 256` on the corpus source `…/186166e1a8df/nft-multisig/pages/index.tsx` → `a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758` (matches corpus row), then read the file in full (353 lines).
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.cabol` from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, diagnostic above (A5/A6 reproduction).
4. Byte-compare of the ADMIN hex literal between source `index.tsx:144` and artifact `:110-111` → identical.
5. Style-authority reads: rubric, `sections/cabol.md`, LOCK, FC04 `ref.cabol`, FC06 `ref.cabol` (CALL termination), CU-201 `.cabol` (full), targeted line reads of CU-092 (:115-135), CU-147 (:108-118, :168-175), CU-205 (:94-106, :165-172) verifying every precedent citation in the banner/LIMITATIONS.
6. `grep`/`awk` column-discipline scan of the artifact: 0 tabs, 0 misaligned column-7 comment flags, Area-A/Area-B placement verified.
7. `src/cps/transform.ml` read at HEAD (:2705-2740) and at the pinned base commit (`git show 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/cps/transform.ml | grep -n …`) confirming `value-of-mint-asset` exists, is registered, takes (policy, name), lifts operands to Data.
8. Precedent-status reads (read-only): W3-r1/W2-r1/W2-r2 REVIEW.md verdict headers for CU-092/CU-104/CU-108/CU-147/CU-205/CU-201-adjacent cells, and lane-id header comparison across CU-201/CU-092/CU-147/CU-205.

## What I did NOT check

- The sibling `.pascard/.abas/.karda/.clog` artifacts of this unit (out of scope for
  this cabol cell; their own dossiers exist under w3-r1).
- Any compiler execution beyond the `parse` gate (dune build/make forbidden by the ask;
  the pre-lock route rejects the locked surface at :125 regardless, so no semantic
  execution is possible at this pin). The runtime semantics of `INSPECT … TALLYING`,
  `value-of-mint-asset`, and minting-LINKAGE `VALIDATE SIGNATURE` rest on the accepted
  CU-201/CU-205/CU-147 precedents and the transform.ml source read, not on execution.
- The translator's self-report (not in the repo; must not be requested or reconstructed
  — none was).
- The sha256 pins of LOCK and the Phase 8 authority HTML (the style guide re-verified
  them 2026-09-22; I read both files but did not re-hash them).
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — read
  only where they exist as review dossiers; never written.

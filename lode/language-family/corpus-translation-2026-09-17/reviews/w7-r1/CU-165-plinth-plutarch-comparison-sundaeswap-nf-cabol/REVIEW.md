# REVIEW — CU-165-plinth-plutarch-comparison-sundaeswap-nf × cabol (W7 round 1)

- verdict: **ACCEPT** (accepted-pending-route per plan §8 A6 — every locked-surface form
  authority-sanctioned and the pre-lock route rejection reproduced and logged)
- a6_confirmed: **true**
- reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30 recorded per the review packet
  (review executed 2026-10-02); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
  W7 round 1 (campaign plan T-21).
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.cabol

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The rendered subject is the minting entry of the dual-purpose `mkSettingsValidator`
(Settings.hs:408-422: PSpendingScript arm 412-418, PMintingScript arm 419-421,
else perror 422); the row is CC-0165 "Protocol NFT minting", so the mint leg is the
row subject. Per the review-packet rule I judged the recording of the dropped
spending alternative, not the gap: the drop is recorded in the banner (artifact
lines 54-80), LIMITATIONS.md:10-13, and the net-relation paragraph (artifact
147-160) — thorough, purpose never swapped.

All three minting legs verified against the source:

- Leg 1 (pmintsExactlyOneToken, Settings.hs:329-358, applied 384-388): census
  `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID`
  with LESS THAN 1 / GREATER THAN 1 (artifact 247-255) + `CALL "value-of-mint-asset"`
  qty == 1 (artifact 256-261). Exact on the own-policy half: single entry, name
  "settings" (8 bytes, PIC X(8) VALUE "settings", artifact 189 = Settings.hs:387),
  quantity 1. The cross-policy half (source rejects any second mint entry,
  Settings.hs:333-337 outer pelimList) is unconstrained by the census and is
  disclosed as the weaker half in banner 122-129 and LIMITATIONS.md:9.
- Leg 2 (spendsBootUtxo, Settings.hs:389-396, plistAnyInput = at least one):
  `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` + `IS LESS THAN 1`
  (artifact 267-271) — correctly "at least one", matching this source (not FC04's
  `IS NOT EQUAL TO 1`, whose source differed).
- Leg 3 (pfindSettingsOutput, Settings.hs:360-380): `count-tx-outputs-at-script
  (WS-OWN-HASH)` ≥ 1 + `read-output-datum-field-data (WS-OWN-HASH, 0)`
  (artifact 282-288). I verified the walker semantics in
  src/cps/transform_v3_helpers.ml:4769-4793: it recurses only past non-script
  credentials and hash mismatches (`TIf is_script, check_hash, recurse_tail`;
  `TIf hash_eq, on_match, recurse_tail`) and errors on a hash-matched output whose
  datum is not inline ("matched output lacks inline datum"). The source has the
  same stop-at-first-match semantics (Settings.hs:367-377: hash-matched output
  with non-OutputDatum returns `pconstant False`, no recursion) — no undisclosed
  divergence. The one real stronger corner (field-0 read requires the inline
  payload to be a Constr with ≥1 field where the source's punsafeCoerce accepts
  any payload, Settings.hs:372) is disclosed as such (banner 130-133,
  LIMITATIONS.md:15).

Cross-file datum/type pins audited against the sibling
src/Settings/Types/SettingsState.hs at the same commit — sha256
cfe2642dd2a7a85a782445c531ad16cbc35b4109b4cb63fac0e07f0d8592a3ca verified by my
own run: MultisigScript tags Signature=0..ScriptWit=6 (SettingsState.hs:37-45),
SettingsDatum = Constr 0 (line 69) with the 12 fields in exactly the banner's
order (Plinth record lines 53-68 and Plutarch PSettingsDatum lines 181-195 agree),
SettingsRedeemer SettingsAdminUpdate=0 / TreasuryAdminUpdate=1 (lines 80-83).

### 2. Surface legality (blocking) — PASS

Every form is sanctioned; no invented syntax, no cross-language leakage:

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  `02 REDEEMER USAGE DATA.` / FILLER positions — LOCK:10-31 byte-identical spellings
  (test/family/locked_fc01/family_vesting_claim.cabol).
- `02 MINTING-INFO USAGE DATA TAG 0.` + `03 POLICY-SYMBOL USAGE DATA.` — CU-092:172-173
  (ACCEPT, W3 round 2 FINAL per coverage.jsonl); MintingScript = Constr 0 consistent
  with Phase 8 LD-C3 (TAG forms confirmed in PHASE8-DESIGN-ACTIONS.html).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — correct per CBL-04; purpose stated in
  the banner (`* purpose: spending+minting`, source dispatch order: PSpendingScript
  at 412 precedes PMintingScript at 419; same convention as accepted CU-092's
  `minting+spending` in its source's order).
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — FC04:5; CU-092:17.
- `SELECT MINT-AUTH-UTXO ASSIGN TO UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER".` —
  FC04:21-22; CU-092:120-121 (accepted W3 FINAL).
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC.` and `03 MINT-VALUE USAGE DATA MAP-OF
  BYTESTRING TO DATA.` — CU-092:145,152 (accepted W3 FINAL).
- `INSPECT ... TALLYING ... FOR ANY ASSET OF CURRENT-POLICY-ID` — FC04:38-40;
  CU-092:183-185. `INSPECT TX-INPUT TALLYING ... FOR MINT-AUTH-UTXO` — FC04:30-31;
  CU-201:137-139 (ACCEPT, pilot round 2 FINAL).
- `CALL "value-of-mint-asset"` / `"count-tx-outputs-at-script"` /
  `"read-output-datum-field-data"` — all present in the shipped dispatch table
  (src/cps/transform.ml:3611, 3618, 3628; definitions at 2715-2731, 3082-3097,
  3396-3416 — the banner's line cites 2719/3611/3088/3396 are accurate). The
  integer-literal CALL operand (`USING WS-OWN-HASH 0`) is attested by CU-007:229-230
  (`USING WS-OWN-HASH 1`) and required by the substrate (field-index must be
  `OpInteger`, transform.ml:3399-3403).
- `WS-OWN-SCRIPT` / `WS-OWN-HASH PIC X(28) VALUE SPACES` — CU-007:122-123 (ACCEPT
  W2 r1) and CU-064:156-157 (ACCEPT W5 r1); CBL-30(3) placeholder convention.
- WORKING-STORAGE `USAGE DATA` item (`WS-SETTINGS-DATUM`) — CU-012:184 (ACCEPT W2
  round 1).
- Reviewer header token `queued` — correct for a first-round artifact (CBL-30(1);
  coverage.jsonl shows CU-165 cabol `queued (W7 r1)`).

### 3. Idiomaticity (quality) — PASS

Reads like the accepted house style: numbered policy-step comments (artifact
241-281, FC04:49-70 pattern), WS- prefixed scratch (CBL-21), verb-noun paragraph
`VALIDATE-SETTINGS-MINT` (CBL-20), five distinct REJECT reason literals (CBL-07),
`ACCEPT.` last (artifact 290), COBOL word relationals (CBL-13), column discipline
matching LOCK byte-for-byte (verified: division headers and 01/02/03 items at the
LOCK columns; all `*` comments at col 7). One minor observation, not revise-worthy:
`WS-SETTINGS-DATUM` (artifact 199) is a read-but-unused probe result — the CALL at
287-288 exists for its error path (non-inline / fieldless payload → error →
reject), which the banner discloses; no existence-only datum probe exists in the
CALL table, so this is the sanctioned spelling of that check.

### 4. Honesty (blocking) — PASS

Every testable claim audited, none overstated: both provenance sha256s re-verified
by my own runs; sibling SettingsState.hs hash and all constructor-tag/field-order
pins verified (see class 1); every substrate line cite checked accurate
(transform.ml 2719/3088/3396/3611-3628, transform_validate.ml 1280 "INSPECT target
TALLYING counter FOR ANY ASSET OF policy_id", transform.ml 5604-5612 SELECT-UTXO
collection with TxInInfo field-0 projection, transform_v3_helpers.ml 4759-4772
tag-2 inline-datum envelope check); the CU-201:137-141 attestation verified;
the CU-161 observation verified true (TX-REF-INPUTS used at CU-161:363 against a
FILLER declared at :263 and never declared itself — CU-165 correctly declares
`03 TX-INPUT` at :208 instead); the fail-closed-as-shipped claim verified by
reasoning over the placeholders (SPACES hash → count 0 → reject at 284-285;
placeholder UTxO literal → tally 0 → reject at 269-270). LIMITATIONS.md exists
with a per-language cabol section including the net-relation facts (weaker:
LIMITATIONS.md:9; stronger: :15; fail-closed: :16) — the full net-relation
sentence lives in the banner (artifact 147-160). One precision note, non-blocking:
the recorded stronger corner "inline datum with no fields" is the Constr-0-fields
case; the same field-0 mechanism (PUnConstrData + field access,
transform_v3_helpers.ml:4764-4767) also rejects a non-Constr inline payload the
source's punsafeCoerce would accept — same disclosed family and direction,
policy-irrelevant on the real protocol (the settings datum is Constr 0 [12 fields]),
but the enumeration is marginally narrower than the mechanism's full reach.

### 5. License/provenance (blocking) — PASS

The 12-key header block (artifact lines 1-12) carries unit id, row id, repo, pin,
path, source sha256 (verified), license BSD-3-Clause (matches the corpus row
record as given in the review packet; the W7 user-ruling-promotion caveat is
disclosed in LIMITATIONS.md:19 rather than misstated as file-verified), base
commit, date 2026-09-30, lane w7-cu-0165-cabol (matches the campaign lane-id
pattern of accepted w3-cu-0092-cabol), reviewer `queued` (correct — first round).
SOURCE.md carries the same provenance block and per-language entries.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records the mechanical gate: command
`_build/install/default/bin/cabol parse <artifact>`, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaesw`.
I reproduced the run myself from /Users/angerman/Projects/zw3rk/cabol: exit 1,
identical first diagnostic line (continuing `...wap-nf.cabol:203:36`), failing at
artifact line 203 col 36 on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` with
`Error: Unknown keyword '0'` — the same rejection signature the style guide
documents for LOCK at 10:36 (sections/cabol.md A6 caveat). Evidence, not a defect.

## A6 determination

a6_confirmed = true: (a) every locked-surface form the artifact uses is sanctioned
by LOCK, the FC set, the Phase 8 authority, and accepted prior-wave artifacts
(CU-092 W3 r2 FINAL, CU-201 pilot r2 FINAL, CU-007 W2 r1, CU-064 W5 r1, CU-012
W2 r1 — acceptance statuses read from corpus-idiomatic/cardano-2026-08-29/coverage.jsonl);
(b) the parse failure is reproduced (my run above) and logged in VERIFICATION.md.

## Reconciliation item (not a per-cell defect, per the review packet)

Unit-level posture divergence: the cabol cell renders the minting entry (the row's
NFT-minting subject) while the adabasic cell built as spending (ABA-20: only
SPENDING CONTEXT sanctioned there); both disclosures sit in SOURCE.md. The other
three languages declare both purposes with minting or spending renders per their
own surface rulings. Controller reconciles per unit; no action for this cell.

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → f895f7d80869587411663c5f533cdadad2871203a8f03957ca3e846aa3eb1978 (matches ask).
2. `shasum -a 256` corpus source Settings.hs → b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34 (matches ask).
3. Read Settings.hs in full (423 lines) and the artifact in full (293 lines).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above (A6 reproduction).
5. `shasum -a 256` sibling src/Settings/Types/SettingsState.hs → cfe2642dd2a7… (matches banner pin); grep of its constructor tags and field orders (lines 37-45, 53-69, 76-83, 146-195).
6. grep src/cps/transform.ml for the three probe spellings (dispatch table 3611/3618/3628; definitions 2715-2731, 3082-3097, 3392-3416); sed of cited ranges.
7. grep src/cps/transform_validate.ml:1134-1280 (ANY ASSET census guard at 1280); sed transform.ml:5600-5615 (SELECT-UTXO tally projection); sed transform_v3_helpers.ml:4690-4830 (first-match walker + inline-datum arm).
8. Read test/family/locked_fc01/family_vesting_claim.cabol (LOCK) in full; read FC04 ref.cabol in full; listed the FC00-FC07 set.
9. Read REVIEW-RUBRIC.md and sections/cabol.md (style guide) in full; grep of PHASE8-DESIGN-ACTIONS.html for LD-C3/TAG forms.
10. Read CU-092-mesh-gift-card.cabol in full (accepted minting precedent); sed CU-201:130-145; grep CU-007/CU-064 for the WS-OWN-HASH convention and CALL forms; grep CU-012 for WORKING-STORAGE `USAGE DATA`; grep CU-161 for TX-REF-INPUTS (:263 FILLER, :363 use, never declared).
11. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; read coverage.jsonl (read-only) for precedent acceptance statuses and CU-165's queued state.
12. awk column-discipline scan of artifact lines 13-292 (all flagged lines are col-7 comments and Area-A level items; layout matches LOCK).

## What I did NOT check

- Did not run dune/make or rebuild anything (per the review packet; the parse used
  the existing _build/install/default/bin/cabol binary).
- Did not verify the controller-side claims I cannot test from the repo: the "5/5
  provenance_ok" controller pre-resolution (SOURCE.md:15-16), the pascard r1 gate
  note's comment-position edit (VERIFICATION.md:23-26), and the non-cabol cells'
  own gates (recorded, not re-run — out of scope for this cabol cell).
- Did not read the upstream repo beyond the pinned Settings.hs and the sibling
  SettingsState.hs; the banner's README-based subject citation (README.md:15, per
  the pascard notes) was not re-verified against the README.
- Did not judge the underlying W7 license ruling (user-settled 2026-09-30 per the
  review packet; only the disclosure was judged).
- Did not execute any corpus code (corpus root treated read-only throughout).

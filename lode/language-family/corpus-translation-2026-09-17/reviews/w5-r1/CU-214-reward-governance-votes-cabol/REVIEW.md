# Senior review — W5 r1 — CU-214-reward-governance-votes x cabol

- **Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed = true)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present:
  `git log --oneline -1 2c2700dcc` → "review(stage0): accept finite R4 exit correction";
  working-tree HEAD during review: b9ff498f2).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.cabol`
  — sha256 verified `49c50e1daa158702952333985ec5cb030914e39d43ea8bf8d7c2e3c8dc8e3fa6` (matches the ask).
- **Corpus source of record:** `…/repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`
  — read in full (26 lines); sha256 verified myself:
  `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00` (matches the ask and the artifact header).
- **Bias control:** the translator's self-report was not in the repo, not requested, and not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit;
  none credited as proof. Every claim I could test was tested (below).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source legs (index.pebble, read in full) → artifact, decision-for-decision:

| Source | Artifact | Status |
|---|---|---|
| `spend rewardVote()` redeemer = Constr 0 [] (README.md:49; `emulated/rewardVote.ts:59` `new DataConstr( 0, [] )` — both read) | `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 ()` (artifact 235-236) | exact |
| `spend recoverExpired()` redeemer = Constr 1 [] (README.md:50; `emulated/recoverExpired.ts:59` — read) | `WHEN CONSTR 1 ()` (256) | exact |
| datum `Some{ value: expectedVoter as Voter }` required (index.pebble:11) | `IF EXPECTED-VOTER IS OMITTED / REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (244-246) | exact |
| vote-presence lookup `tx.votes.lookup(expectedVoter)!.lookup(this.govActionId)` else "missing vote" (:14-15) | keyed fail-closed `REJECT BECAUSE "GOVERNANCE VOTE LOOKUP NOT EXPRESSIBLE"` (254-255) after the full expressible prefix — CBL-28(b) | gap, honestly recorded (LIMITATIONS.md cabol bullet 1); I verified the gap is real: `grep -n votes src/cps/transform.ml` (HEAD) → no hits in the CALL catalogue, and the base-pin dispatch table (`git show 2c2700dcc:src/cps/transform.ml`, table at 3512-3614) contains no votes probe; no map-lookup primitive exists (CU-137 accepted precedent) |
| expiry fence `validityInterval.from.boundary.finite() > expiry` strict (:21) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER WS-EXPIRY` (266-267) | strict family `IS AFTER` (CBL-27 spelling; CU-005/CU-041 accepted precedent; CU-040:418 same verb form). One-tick open-lower-bound divergence (verb honors closure b→b+1, source reads raw n) disclosed in banner (111-116) and LIMITATIONS bullet 4; I verified the verb semantics in `src/cps/transform_validate.ml` (ValidateTimeAfter arm, HEAD ~358-400: `bound_effective_endpoint`, `PLt` on effective start) and that the pinned recovery driver sets a closed `invalidBefore` (`emulated/recoverExpired.ts:63` `invalidBefore: txBuilder.posixToSlot( Date.now() )` — read). The corner class is dominated by the arm's terminal reject. |
| exactly one output `tx.outputs.length() === 1` (:22) | keyed fail-closed `REJECT BECAUSE "SINGLE RECOVERY OUTPUT NOT EXPRESSIBLE"` (289-290) | gap, honestly recorded (LIMITATIONS bullet 2); verified real: output counts exist only as `count-tx-outputs-at-script` / `count-tx-outputs-at-address-with-lovelace-at-least` (transform.ml dispatch, both pins; `transform_v3_helpers.ml:3222-3229` — "intentionally compares complete addresses rather than only payment credentials"), no total count, no list length (CBL-25) |
| owner payment `tx.outputs[0].address.payment.hash() === ownerPkh` (:23) | `CALL "value-paid-to-pubkey" USING WS-OWNER-PKH WS-ADA-POL WS-ADA-NAME RETURNING WS-PAID / IF WS-PAID IS LESS THAN 1 REJECT` (276-282) | partial, disclosed: probe matches PubKeyCredential payment hashes exactly (verified `transform.ml` value_paid_to_pubkey comment at HEAD 2777-2783: "folds over txInfo.outputs … whose address has a PubKeyCredential matching pkh") but folds all outputs rather than output[0]; at-least-1 bound implied by the source's own conjunction; dominated by the count-gap terminal reject. LIMITATIONS bullet 3 records exactly this |
| params `govActionId: TxOutRef; expiry: int; ownerPkh: PubKeyHash` (:4-6), applied at deployment (`getAppliedValidator.ts:20-31` — read: three `Application` nodes over `program.body`) | WS-EXPIRY `PIC S9(18) COMP-5 VALUE 0` + WS-OWNER-PKH `PIC X(28) VALUE SPACES` disclosed deployment placeholders (179-180); govActionId undeclared with recorded justification (its only consumer is the gapped lookup — "placeholder needs an expressible consumer", the CU-145/CU-060 convention CU-143 also follows) | honest disposition, no fabricated source constants (constants.ts:3-10 values deliberately not inlined — verified the file); unresolved-placeholder states disclosed as dominated by the terminal rejects (banner 49-52) — true: the rewardVote arm never reads WS-EXPIRY, and the recoverExpired arm always terminates in the count-gap REJECT |
| purpose `spend` ×2 (single purpose, no dual-purpose issue) | spending via locked TAG 1 LINKAGE, no SCRIPT-PURPOSE (CBL-04 locked rule), purpose in banner `* purpose: spending` (line 8) | correct |

Net acceptance relation stated per CBL-28 (LIMITATIONS bullet 5): artifact acceptance set is
empty, strictly stronger than the source — consistent with my leg-by-leg trace (both arms reject
everything). The no-ACCEPT shape matches the accepted accept-nothing precedent set (verified
no `^ *ACCEPT` sentence in accepted CU-042 W1, CU-051/052/055/060, CU-137 W3), and the banner's
reasoning why the CU-143/CU-145 vestigial-ACCEPT shape is impossible here (recoverExpired does
not require the datum, so there is no enclosing datum-required IF) is sound — source :19
destructures only `{ tx }`.

Off-chain drivers dropped per the on-chain subject rule, disclosed (banner 148-155) — verified
the named files exist in the pinned repo (`src/offchain/emulated/*.ts`, `sendToScript.ts`,
`fundContract.ts`, `deployRefScript.ts`, `provider/*`, `dreps_mainnet.json`).

### 2. Surface legality (blocking) — PASS

Every construct sanctioned:

- Locked tagged LINKAGE mirror of LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
  sha256 re-verified `e04afa5e…e379e3c`): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` / `03 FILLER USAGE DATA. *> …` × all 16 TxInfo slots in
  wire order / `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` / `02 REDEEMER USAGE DATA.` /
  `02 SPENDING-INFO USAGE DATA TAG 1.` with `SPENDING-REF/TX-ID/TX-INDEX` (artifact 193-221
  ≡ LOCK 10-37, CBL-09).
- `03 EXPECTED-VOTER USAGE DATA OPTIONAL.` (no TAG, payload opaque) — attested in accepted
  artifacts CU-017 (pilot), CU-135 (W2), CU-142 (W4) (`grep -l 'USAGE DATA OPTIONAL\.'`).
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER / END-EVALUATE` — CBL-15/FC05;
  empty bind lists attested in accepted CU-005/006/007/008/011…; dispatch on a USAGE DATA
  redeemer attested in accepted CU-005/006/007/008/010/011…
- `IF … IS OMITTED` positive omission guard — attested accepted CU-010:280, CU-011:206,
  CU-085:211, CU-124 (LOCK:47 has the negated form; both sanctioned).
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER <operand>` — LOCK:50-51 qualified
  form; `IS AFTER` strict family CBL-27 (CU-005 r1 ACCEPT); WORKING-STORAGE operand attested
  accepted CU-135:356-357 (`IS AT OR AFTER WS-AUCTION-END`) and CU-040:418.
- `CALL "value-paid-to-pubkey" USING pkh policy name RETURNING n` — shipped catalogue
  (transform.ml dispatch, both pins); accepted CU-040:266+, CU-135.
- `PIC X(1) VALUE x""` lovelace-selection idiom — accepted CU-040:157-158 (identical).
- `PIC X(28) VALUE SPACES` disclosed placeholder — CBL-30(3) DO spelling (CU-084 r2-verified).
- No forbidden forms: sweep for `PROGRAM-ID|REMARKS|FILE SECTION|TRANSACTION SECTION|GO TO|
  GOBACK|STOP RUN|NEXT SENTENCE|==|!=|&&|\|\||^ COPY |SCRIPT-PURPOSE` over the artifact →
  only hit is banner line 144, a comment *explaining* the CBL-04 locked absence of
  SCRIPT-PURPOSE. No minting FC04 forms, no v3-pragma composition issue (N/A — spending unit).
- Fixed columns LOCK-conform (python audit: 0 tabs, 0 CRs, Area A col 8 for divisions/
  paragraphs, Area B col 12+ sentences, 02/05-level children at col 11 as LOCK, nothing past
  col 72); balanced IF/END-IF, EVALUATE/END-EVALUATE; four divisions in order closed by
  `END CONTRACT CU-214-REWARD-VOTES.` (CBL-01/02).

Route behavior is not the legality test: the artifact exits nonzero exactly as LOCK does
(below), on the same locked form — pre-lock evidence, not a defect (A6).

### 3. Idiomaticity (quality) — PASS

Reads like LOCK + the accepted corpus set: verb-shaped named paragraph `VALIDATE-REWARD-VOTES.`
(CBL-20), numbered policy-step comments in the FC04:49-70 style (CBL-23), distinct REJECT
reason literals ×5 (CBL-07), WS- prefixes (CBL-21), PIC conventions per exemplars (CBL-22),
banner documenting wire shapes in the FC05 long-form style (CBL-03). Lane id
`wave-cu-214-reward-governance-votes-cabal` is the CBL-30(2) rule-text form (consistent with
CU-063's; CU-143's `w5-cu-0143-cabol` is the sibling's deviation, not this artifact's).
No non-idiomatic-but-legal construct found requiring a rewrite suggestion.

### 4. Honesty (blocking) — PASS

Every auditable claim tested; none overstated, none fabricated:

- Source sha256 (LIMITATIONS bullet 7 "matches 6871382b…") — re-verified by me ✓.
- "Phase 8 HTML hash (matches 454ed2ab pin)" — re-verified:
  `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` ✓.
- "0 tabs/CRs, LOCK-conform columns, balanced IF/EVALUATE, 5 distinct REJECT literals" —
  re-verified by my python audit ✓.
- No votes probe in the shipped CALL catalogue — verified at HEAD (`grep -n votes
  src/cps/transform.ml` → no catalogue hit) and at the base pin (`git show
  2c2700dcc:src/cps/transform.ml`, dispatch table 3512-3614: value-of-*, count-/sum-at-script/
  at-address, tx-valid-from/to, read-*-datum-field-*, count-signatures-in, data-constr-*,
  data-equals, get-current-time — no votes) ✓.
- Output-count probes only at-script/at-complete-Address — verified dispatch entries +
  `transform_v3_helpers.ml:3222-3229` comment "intentionally compares complete addresses
  rather than only payment credentials" ✓; no Address construction from a bare pkh (CBL-25) ✓.
- value-paid-to-pubkey semantics (PubKeyCredential hash match, folds all outputs) — verified
  `transform.ml` value_paid_to_pubkey (HEAD 2777-2790 comment + code) ✓.
- Fence verb reads lower bound only, honors closure, faults non-Finite — verified
  `src/cps/transform_validate.ml` ValidateTimeAfter (HEAD ~358-400: `bound_effective_endpoint`,
  effective start, `TError "Transaction not valid yet"`) ✓.
- Pinned driver sets closed invalidBefore — verified `emulated/recoverExpired.ts:63` ✓.
- Redeemer encodings Constr 0/1 — verified README:49-50 and both emulated drivers :59 ✓.
- Datum = bare Voter value — verified `sendToScript.ts:44-48` and `emulated/rewardVote.ts:40`
  (`datum: userVoter.toData()`) ✓.
- wrongUserVote failure = the lookup's miss — verified `emulated/wrongUserVote.ts:64`
  (reward-vote redeemer) + :70 (`voter: wrongUserVoter`) ✓.
- "buildooor Voter type is not vendored in the corpus snapshot" — verified: no buildooor
  source in the pinned tree (file listing); Voter arrives only as an npm import ✓ — hence no
  invented TAG on EXPECTED-VOTER, honestly unmapped.
- All banner substrate citations spot-checked real (see F-1 for one line-number precision note).

### 5. License/provenance (blocking) — PASS

Header banner carries every A1 field, all correct against the corpus row and my own hash runs:
unit-id CU-214-reward-governance-votes, corpus-row CC-0214, repo HarmonicLabs/reward-gov-votes,
pin 84b7c677d4c7e31f06b0f7010519b2c656addcb2, path src/index.pebble, source-sha256 (verified),
license MIT (matches corpus row; LICENSE present in pinned repo), base-commit 2c2700dcc…,
date 2026-09-29, lane wave-cu-214-reward-governance-votes-cabol, reviewer `queued` — correct
for a W5-r1 artifact not yet through an earlier review round (the queued-plus-reviewer-id form
is for later rounds only). SOURCE.md consistent with the artifact and the row.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the gate (command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line). I reproduced it myself, exactly as the
ask names it, from /Users/angerman/Projects/zw3rk/cabol with the existing binary (no build run):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.cabol:193:36
… 193 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Exit 1 and the diagnostic line match VERIFICATION.md verbatim. Line 193:36 is the locked
`USAGE DATA TAG 0` form — the identical rejection class the style guide's A6 baseline records
for LOCK itself (`Unknown keyword '0'` at 10:36). This is pre-lock route evidence, correctly
logged; per A6 the artifact is accepted-pending-route.

**a6_confirmed = true**: every locked-surface form used is authority-sanctioned (class 2 above)
AND the parse failure is reproduced and logged (class 6).

## Findings

No blocking findings. Two non-blocking observations for the record:

- **F-1 (observation, no action required): citation line-number drift on "read at the base
  pin".** The banner cites "the transform.ml dispatch table 3608-3646, read at the base pin"
  and "transform.ml 3617-3620"; those ranges match the working-tree HEAD (b9ff498f2) reads
  (V3 probe entries at HEAD 3608-3646, count-tx-outputs-at-script/address at HEAD 3617-3620),
  while at the base pin 2c2700dcc the dispatch table sits at 3512-3614 with the count entries
  at 3575-3577. The substantive claims are true at BOTH pins — I verified the catalogue has no
  votes probe and only at-script/at-address output counts at each — so this is citation
  precision, not an honesty or fidelity break. Sibling CU-143's equivalent citation says "read
  at HEAD", the more accurate phrasing.
- **F-2 (observation, no action required): WS-EXPIRY `VALUE 0` is fail-open on its leg if
  deployed unsubstituted.** Disclosed in the banner (49-52) and dominated: the rewardVote arm
  never reads it and the recoverExpired arm terminates in the count-gap REJECT regardless of
  the fence outcome, so the net acceptance set stays empty in every placeholder state. The
  numeric VALUE 0 spelling for COMP-5 (no SPACES form exists) is consistent with accepted
  scratch spellings; ownerPkh uses the CU-084 `VALUE SPACES` form exactly.

## Checks run (all executed in this session)

1. `shasum -a 256` on the corpus source and the artifact — both match the ask.
2. Read `src/index.pebble` in full; read README.md, constants.ts, emulated/rewardVote.ts,
   emulated/recoverExpired.ts, emulated/wrongUserVote.ts (cited regions), sendToScript.ts:40-52,
   getAppliedValidator.ts:18-32/55-64, fundContract.ts:38-48; full file listing of the pinned repo.
3. `_build/install/default/bin/cabol parse <artifact>` — exit 1, diagnostic 193:36 (above).
4. Substrate verification: transform.ml dispatch table at HEAD and at base pin
   (`git show 2c2700dcc:src/cps/transform.ml`), value_paid_to_pubkey, transform_v3_helpers.ml
   3218-3235 and 1010-1020, transform_validate.ml 355-400.
5. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol` for
   `USAGE DATA OPTIONAL`, `WHEN CONSTR n ()`, `IS OMITTED`, `VALUE x""`,
   `EVALUATE MATCHING REDEEMER`, WS-operand `VALIDATE TIME-RANGE`, no-ACCEPT set; read LOCK
   and CU-143 in full; header/lane/date classification of CU-005/040/063/084/089/135/137/145.
6. Python mechanical audit of the artifact: tabs/CRs, Area A/B columns, col-72 overflow,
   IF/EVALUATE balance, REJECT literal count and distinctness, forbidden-form sweep.
7. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html (454ed2ab…f9bf4 ✓) and LOCK (e04afa5e…e379e3c ✓).

## What I did NOT check

- No dune/make builds (forbidden by the ask); I used the pre-existing
  `_build/install/default/bin/cabol` binary as-is. Had it been missing or stale, that would
  have been recorded as a finding; it ran.
- No corpus code executed (corpus read-only law); the pebble compiler's raw-bound-vs-effective
  reading of `.finite()` was taken from the artifact's own disclosure and judged under both
  readings (the divergence class is dominated either way) — the pebble repo is not vendored in
  the corpus snapshot, so no primary verification was possible.
- The unit's four non-cabol artifacts (pascard/adabasic/karda/cardalog) — separate reviews;
  their SOURCE/LIMITATIONS sections were not audited beyond confirming the cabol section.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read (hard law); reviewer-token state judged from the
  artifact header alone.
- Controller-side W5 selection/provenance pre-resolution claims in SOURCE.md ("70/70
  provenance_ok") — not independently recomputable here; the cabol-relevant provenance (repo,
  pin, path, sha256, license) was independently re-verified instead.
- No other compiler routes or versions beyond the named binary at the named pin state.

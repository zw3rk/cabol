# REVIEW — CU-124-plinth-faucet-validator × cabol (W3 round 2, FINAL per L-5)

**VERDICT: ACCEPT** (accepted-pending-route recording: `a6_confirmed: true` and the
base-commit route rejects the locked surface, reproduced below). Zero blocking
findings in all six rubric classes; both round-1 corrections verified applied
exactly and independently re-verified against reality. This is the second and
final revise round — no further loop.

- Reviewer identity (per directive): model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 direction after the Kimi allowance
  was exhausted (fourth substitution, CLAUDE.md); dossier date 2026-09-28.
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W3 review
  round 2 (campaign plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.cabol`
  (336 lines; sha256 `08145706580ce6676dcd0b7667edc0ffb169fe45e585f417a11732f30d746466`
  — verified this session, unchanged from round 1).
- Corpus source of record: `repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs`
  (on-disk pin dir is the 12-char prefix of commit `3ee4607dc51bd63524238d81b42c38cb1d513dbe`;
  sha256 `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` —
  verified this session), read in full (197 lines). Row CC-0124, Faucet /
  controlled distribution, Apache-2.0.
- Bias control: translator/reviser self-reports neither requested nor
  reconstructed; SOURCE.md/LIMITATIONS.md are controller-assembled and every
  testable claim in them was audited against reality; none credited as proof.
- Round-1 dossier read in full (`reviews/w3-r1/CU-124-plinth-faucet-validator-cabol/REVIEW.md`,
  REVISE with two exact corrections; artifact body required no change).

---

## 1. Round-1 corrections — verification on current bytes

**C-1 (round-1 F-1, false precedent claim): applied-exactly.**
LIMITATIONS.md:20 now reads "data-equals (src/cps/transform.ml:3601 at the base
pin) is exercised by prior-wave artifacts (CU-040 .cabol:321 W1; CU-023
.cabol:260-299 and CU-007 .cabol:220-308 W2), so the unbounded-TokenName
equality form is precedent-backed; CU-123's TokenName was left unchecked, this
unit checks it." — the round-1 §2.1 replacement text verbatim. Every factual
element independently re-verified this session:
- `git show 2c2700dcc…:src/cps/transform.ml | grep -n` → `("data-equals", data_equals);`
  at exactly :3601; all nine probe spellings at :3569/:3570/:3574/:3575/:3582/:3583/:3584/:3585.
- `grep -n 'CALL "data-equals"'` → CU-040 `.cabol:321`; CU-023 at :260/:267/:292/:299
  (within the claimed 260-299, and more beyond); CU-007 at :220/:248/:255/:291/:302/:308
  (within the claimed 220-308).
- CU-123 TokenName unchecked: CU-123 `.cabol:218` declares `04 TOKEN-NAME USAGE DATA.`
  with banner notes at :105 and :125 ("unchecked TOKEN-NAME"); CU-124 checks it at
  `.cabol:302-312` (read-output-datum-field-data + data-equals + `IS NOT EQUAL TO 1` reject).

**C-2 (round-1 F-2, missing CBL-28 net-relation sentence): applied-exactly.**
LIMITATIONS.md:18 carries the sentence verbatim per round-1 §2.2: "Net
acceptance relation (CBL-28): neither weaker nor stronger — weaker only on the
multi-input conservation corner; stronger on the pairwise leg-1 probe, the
unresolved WS-OWN-HASH placeholder, the probe runtime aborts, and the boundary
decode of the relocated datum shape; exact on legs 2-3, the census under a
resolved placeholder, and the field-wise datum equality." Accuracy re-derived
in the class-1 audit below — each direction holds.

**C-3 (round-1 §2.3, recommended, non-blocking, controller-level): not applicable
to the artifact** — round-1 explicitly ordered it not charged to this unit. The
controller-level shared probe-proxy convention note (stake-credential corner)
is not verifiable from this reviewer's position (campaign ledgers are
forbidden territory); recorded as open at controller level in §4.

The revision itself introduced no new defects: the unit directory timestamps
and hashes show only LIMITATIONS.md (Sep 28 14:01) and VERIFICATION.md
(Sep 28 14:02) changed; the `.cabol` and SOURCE.md bytes are identical to
round 1 (same sha256). Both revised companions were re-audited in full (§3).

---

## 2. Six-class scoring (fresh eyes)

### Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `faucetTypedValidator` (FaucetValidator.hs:117-175)
plus the untyped wrapper's datum/redeemer gates (:178-192) is present or recorded:

| Source | Artifact | Direction |
|---|---|---|
| getDatum "No datum found" (:182-186) | `IF FAUCET-DATUM IS OMITTED REJECT "NO SPENDING DATUM FOUND"` (.cabol:210-212) | exact (hashed datum ⇒ OMITTED ⇒ reject; source traceError) |
| redeemer `unsafeFromBuiltinData` (:188-190, :105-108) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (WS-R-PKH, WS-R-NAME) … WHEN OTHER REJECT` (:217-218, 331-332) | exact (abort = reject direction; disclosed LIMITATIONS:20) |
| inputHasAccessToken (:122-126) | `CALL "value-spent-of-asset"` pairwise ≥ 1 (:222-229) | stronger on the different-name corner, never weaker; disclosed (banner :62-71, LIMITATIONS:10) — direction logic holds: pairwise total > 0 ⇒ symbol ∈ symbols(valueSpent) |
| outputHasAccessToken (:128-132) | `CALL "value-paid-to-pubkey"` ≥ 1 (:233-241) | exact — probe walker (transform_v3_helpers.ml:1000-1084 at base pin, read this session) matches payment credential Constr 0 + hash, staking ignored; equals Plutus `valuePaidTo` (WebFetch of PlutusLedgerApi.V3.Contexts.hs this session: `pubKeyOutputsAt` binds the staking part to `_`) |
| outputHasFaucetToken (:134-135) | same probe, `IS LESS THAN WITHDRAWAL-AMOUNT` reject (:245-254) | exact |
| findOwnInput defensive arm (:137-140) | not restated | disclosed unreachable (banner :79-82, LIMITATIONS:15) — TAG 1 SPENDING-INFO guarantees the own input |
| getContinuingOutputs census (:143-146) | `CALL "count-tx-outputs-at-script"` ≠ 1 reject (:259-265) | placeholder-gated; disclosed fail-closed (banner :83-88, LIMITATIONS:11) |
| faucetContractGetsRemainingTokens (:148-157) | `sum-input-value-at-script` − withdrawal `=` `sum-output-value-at-script` (:270-287) | operators exact; input-side fold corner disclosed (banner :89-99, LIMITATIONS:12) |
| checkDatum + FaucetDatum Eq (:99-101, :159-169) | field-wise 4-field restatement via `read-output-datum-field-{int,data,bytes}` + `data-equals`/`EQUALS-BYTES` (:294-330) | exact modulo disclosed X(28) width corner and relocation (LIMITATIONS:9, :14); probes read the FIRST output at the hash and assert inline datum — matches the implementations read at the base pin |
| FaucetParams (:82-85, applied :194-197) | relocated into datum fields 2-3 | CBL-30(3) default; disclosed instance/trust-model change (LIMITATIONS:9) — CU-123 accepted precedent |
| no signature check in source (:129, :142) | none invented; signatories FILLER | honest (LIMITATIONS:16) — verified |
| no time policy in source | no `VALIDATE TIME-RANGE` | honest (LIMITATIONS:17) — verified |

Leg order follows the source conjunction (:171-175). `traceIfFalse`/`traceError`
strings paraphrased into distinct `REJECT` literals — off-chain diagnostics,
non-policy; consistent with campaign treatment.

**Residual corner (non-blocking, unchanged from round 1):** the probe family
matches outputs by script **payment credential** (base-pin doc comments:
"entries whose payment credential is a ScriptCredential matching script-hash"),
while Plutus V3 `getContinuingOutputs` filters by **full-address equality**
against the own input's address (WebFetch-verified this session). A
stake-bearing output at the faucet hash counts for the probes but not for the
source, so banner :97-99 ("the output side is exact under the census gate")
and LIMITATIONS:13 ("which the source's getContinuingOutputs check imposes
identically") slightly overstate on that corner. The accepted W2 precedent
CU-123 carries the identical probes and the identical characterization with no
stake-corner note (CU-123 banner :80-95, read this session); round-1
adjudicated this to the controller's shared probe-proxy convention note
(correction C-3) and explicitly declined to charge it per-artifact. I concur:
the limitation entries are present, directionally correct for stake-free
addresses (the standard shape for a script UTxO at its own hash), and charging
it now would deviate from accepted precedent and from round-1's disposition
without new evidence. Flagged again in §4 for controller action.

### Class 2 — Surface legality (blocking): PASS

- LINKAGE is the byte-pattern LOCK shape (`.cabol:163-203` vs
  `test/family/locked_fc01/family_vesting_claim.cabol:10-43`, read this session):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  `TAG 1` / `OPTIONAL` / typed children (`PIC X(32) USAGE BYTE-STRING`,
  `USAGE INTEGER`) / `FILLER USAGE DATA.` + `*>` comments — CBL-09. Unused
  TIME-RANGE/SIGNATORY slots are FILLER-commented (LOCK types them only because
  it uses them).
- No `SCRIPT-PURPOSE.` with the tagged LINKAGE — CBL-04/LD-C3 correct; purpose
  in the A1 banner (`* purpose: spending`, :8).
- All nine `CALL` spellings are in the shipped dispatch table **at the base
  pin** (verified `git show 2c2700dcc…:src/cps/transform.ml` this session):
  `value-spent-of-asset` :3569, `value-paid-to-pubkey` :3570,
  `sum-input-value-at-script` :3574, `count-tx-outputs-at-script` :3575,
  `sum-output-value-at-script` :3582, `read-output-datum-field-{int,bytes,data}`
  :3583-3585, `data-equals` :3601 — arities/orders match the implementation doc
  comments read at those regions ((policy,name); (pkh,policy,name);
  (script-hash); (script-hash,policy,name) ×2; (script-hash,field-index) ×3;
  (left,right)).
- `FUNCTION EQUALS-BYTES` is in the FUNCTION registry at the base pin
  (`git show 2c2700dcc…:src/cps/transform_expr.ml` → :877
  `| "EQUALS-BYTES" | "EQUALS_BYTES" -> binary_fn PEqualsByteString "eq_bs"`).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE.` —
  FC05:68-88 (read this session); on REDEEMER per accepted CU-123:232-233
  (read this session). Mixed bind targets (`PIC X(28)` + `USAGE DATA`) =
  FC05's PIC binds (:69) composed with CU-123's USAGE-DATA target idiom —
  sanctioned by composition; the lane flagged it as an uncertainty
  (LIMITATIONS:20) and the composition resolves cleanly.
- `IF FAUCET-DATUM IS OMITTED` (positive form) — LOCK:47 exercises the
  negation; positive form in accepted artifacts' bodies (CU-011:206, verified
  by grep this session; CU-105/CU-107 banner references).
- `MOVE` (FC05:78, read this session), `COMPUTE … = … - …` (body usage verified
  by grep in accepted CU-007/CU-023 this session; GRAMMAR §143 per style
  guide), COBOL word relationals (CBL-13), `REJECT BECAUSE`/final `ACCEPT.`
  (CBL-07, nine distinct reason literals).
- W3 minting-route concern N/A: spending purpose, no FC04 minting forms, no
  v3-pragma composition.
- Layout (checked this session): no tabs; all comment lines have `*` at col 7;
  all non-comment code starts col ≥ 8; non-ASCII is em-dashes in comments only
  (11 lines) — same as FC05/CU-123/CU-084.

### Class 3 — Idiomaticity (quality): PASS

Reads like the canonical family: verb-noun paragraph `VALIDATE-FAUCET.`
(CBL-20), `CONTRACT-ID. CU-124-PLINTH-FAUCET-VALIDATOR.` derived from the unit
id, `AUTHOR.`/`DATE-WRITTEN.` matching CU-123's accepted header convention
(CBL-03), `WS-` scratch groups (CBL-21), `PIC S9(18) USAGE COMP-5` amounts and
`PIC X(28)` hashes / `PIC X(32)` tx-id (CBL-22), numbered leg comments
(CBL-23, FC04 style), qualified `OF` accesses (CBL-12), leg order following
the source conjunction. No findings; no rewrite suggestions.

### Class 4 — Honesty (blocking): PASS this round

Every testable companion claim audited against reality (none credited on trust):
- Both sha256s re-verified this session (artifact and corpus source).
- `transform.ml:3601` and `:3569` at the base pin re-verified via `git show`;
  CU-035's `:3569` cross-citation confirmed (CU-035 `.cabol:52`).
- Corrected data-equals precedent claims all true (§1 C-1). The prior false
  clause is gone; no new false clause introduced — the paragraph's remaining
  statements ("Git commands were forbidden… I did not hash the pinned blob";
  "I ran no parser/compiler (controller-owned)") are accurate disclosures of
  what the lane did not do.
- CBL-28 net-relation sentence present (§1 C-2) and accurate per the class-1
  audit.
- CU-123 TokenName-unchecked claim verified; no-signature/no-time claims
  verified against the source; placeholder fail-closed claim sound (SPACES
  hash matches no ScriptCredential ⇒ census 0 ⇒ reject at :262-265 before the
  dependent legs).
- Parse-gate claims reproduced (class 6); the "re-gated post w3-r1-revise
  2026-09-28" note in VERIFICATION.md:13 is consistent with my reproduction.
- Residual stake-corner looseness in banner :97-99 / LIMITATIONS:13 is the one
  overstatement present — judged non-blocking per precedent and round-1
  adjudication (recorded above, routed to controller), not a rubric REJECT
  trio item (fidelity is not overstated in the accept-claiming sense;
  limitations are present; no verification data is fabricated).

### Class 5 — License/provenance (blocking): PASS

Header (`.cabol:1-12`) carries all A1 fields, each verified: unit-id, corpus-row
CC-0124, repo `lley154/cardano-plinth-examples`, pin
`3ee4607dc51bd63524238d81b42c38cb1d513dbe` (matches the on-disk corpus pin
dir `3ee4607dc51b` and the ask), path `src/FaucetValidator.hs`, source sha256
(verified), license Apache-2.0 (matches corpus row; permissive — no A8 issue),
purpose spending (matches the source's untyped wrapper), base commit (matches
campaign pin), date 2026-09-27, lane `w3-cu-0124-cabol` (CBL-30(2) unit-based
convention, consistent with accepted `w1-cu-0040-cabol`/`w2-cu-123-cabol`
family), reviewer `queued (a senior review is pending; you never self-accept)`
— correct for an unaccepted artifact at this round per the ask; the ledger
records the review. SOURCE.md cabol facts (artifact path, purpose spending)
match the artifact.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post w3-r1-revise 2026-09-28), first
diagnostic (truncated). I reproduced it myself this session:
`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.cabol`
(from /Users/angerman/Projects/zw3rk/cabol) → **exit 1**; first diagnostic
line `…CU-124-plinth-faucet-validator.cabol:164:36: …CU-124-plinth-faucet-validator.cabol:164:36: Syntax error`
with `Error: Unknown keyword '0'` at the locked
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the recorded string is an exact
prefix of my reproduced first line, and the failure is the same pre-lock
rejection the style guide documents for LOCK itself (LOCK:10:36, same error
kind). Evidence, not a defect.

### A6 determination

`a6_confirmed: true` — every locked-surface form the artifact uses is
authority-sanctioned (class 2: LOCK pattern, CBL-09/12/13/22/30, FC05
exercise, accepted CU-123/CU-011 precedent, LD-C4 registry spellings at the
base pin) AND the parse failure is reproduced and logged (class 6). With
verdict ACCEPT and the route rejecting, the artifact is recorded
**accepted-pending-route** — FINAL at this round.

---

## 3. Findings

- **F-1 (verification): round-1 correction 1 applied-exactly** — evidence in §1
  (LIMITATIONS.md:20; base-pin :3601; CU-040:321; CU-023:260/267/292/299;
  CU-007:220/248/255/291/302/308; CU-123:105/125/218).
- **F-2 (verification): round-1 correction 2 applied-exactly** — evidence in §1
  (LIMITATIONS.md:18, sentence accurate per class-1 audit).
- **F-3 (non-blocking, controller-level, carried from round 1):** the probe
  family's script-payment-credential matching vs `getContinuingOutputs`
  full-address equality stake corner is still unrecorded in a shared campaign
  convention note (banner :97-99 / LIMITATIONS:13 say "exact…/imposes
  identically", which holds only for stake-free addresses). Identical
  characterization in accepted CU-123; round-1 correction 3 routed it to the
  controller and declined to charge the artifact; I concur and re-flag for
  controller action alongside this ACCEPT.
- **F-4 (process note, no defect):** the ask's corpus source path spells the
  full commit as the directory name; the on-disk corpus pin dir is the 12-char
  prefix `3ee4607dc51b`. The file there hashes to the expected sha256, so
  provenance is fully verified; nothing in the artifact or companions is wrong.

---

## 4. Checks run (all executed in this session)

1. `shasum -a 256` artifact → `08145706580ce6676dcd0b7667edc0ffb169fe45e585f417a11732f30d746466`
   (matches ask; identical to round 1 — the revise touched only companions per
   directory mtimes: LIMITATIONS.md Sep 28 14:01, VERIFICATION.md Sep 28 14:02,
   `.cabol` Sep 27 19:29).
2. `shasum -a 256` corpus source (at `repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs`)
   → `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` (matches ask);
   read FaucetValidator.hs in full.
3. Read in full: artifact (336 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   REVIEW-RUBRIC.md, sections/cabol.md, LOCK fixture, FC05 ref.cabol, round-1
   REVIEW.md.
4. `_build/install/default/bin/cabol parse <artifact>` from
   /Users/angerman/Projects/zw3rk/cabol → exit 1; first diagnostic
   `…cabol:164:36: …cabol:164:36: Syntax error` / `Error: Unknown keyword '0'`
   at the locked TAG-0 line; VERIFICATION.md's recorded diagnostic verified as
   exact prefix of the reproduced first line.
5. `git show 2c2700dcc…:src/cps/transform.ml` → nine probe spellings at
   :3569/:3570/:3574/:3575/:3582/:3583/:3584/:3585/:3601; implementation doc
   comments read for arities and for first-output/inline-datum/payment-credential
   semantics (regions 2715-2760, 3039-3060, 3190-3230, 3230-3375).
6. `git show 2c2700dcc…:src/cps/transform_expr.ml` → `EQUALS-BYTES` in the
   FUNCTION registry (`binary_fn PEqualsByteString`).
7. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` (lines 1000-1084) →
   value-paid-to-pubkey walker: payment credential Constr 0 (PubKey) + hash
   equality, staking ignored.
8. WebFetch of PlutusLedgerApi.V3.Contexts.hs (IntersectMBO/plutus master) →
   `valuePaidTo`/`pubKeyOutputsAt` payment-credential-only (staking bound to
   `_`); `getContinuingOutputs` full-address equality including staking.
9. Precedent greps this session: `CALL "data-equals"` in CU-040/CU-023/CU-007
   (line numbers above); CU-123 forms (MATCHING REDEEMER :232-233, VALUE
   SPACES :145, EQUALS-BYTES :322, unchecked TOKEN-NAME :105/:125/:218,
   net-relation LIMITATIONS:39, probe banner :80-95); `COMPUTE` body usage in
   CU-007/CU-023; positive `IS OMITTED` body usage CU-011:206; CU-035:52
   `:3569` citation.
10. Layout (awk/grep): no tabs; comment `*` at col 7; all non-comment code
    starts col ≥ 8; non-ASCII = em-dashes on 11 comment lines only.

## 5. Not checked (stated, not guessed)

- The unit's pascard/adabasic/karda/cardalog artifacts and their parse gates in
  VERIFICATION.md — out of scope for this one-artifact (cabol) review; their
  LIMITATIONS sections were read only as context for the round-1 convention
  comparison.
- SOURCE.md's wave-level claims ("T-19 selection", "120/120 provenance_ok") —
  unverifiable without campaign ledgers, which this reviewer is forbidden to
  touch.
- review-log.jsonl / coverage.jsonl verdict records — forbidden; accepted
  status of W1/W2 units rests on the ask's own statement plus their on-disk
  accepted-shape conventions.
- Runtime/compiled behavior of the artifact (no builds allowed; artifact
  execution forbidden).
- Whether the controller has actioned round-1's recommended shared probe-proxy
  convention note (F-3) — not verifiable without ledger access; recorded open.
- The boundary-decode claim that non-spending purposes reject at the TAG 1
  boundary (LD-C3) — accepted on LOCK/authority semantics, not executed.
- CU-154 (the other cited relocation precedent) — not read; CU-123 suffices as
  accepted precedent.

## 6. Verdict law note

ACCEPT per rubric §2 (zero findings in all six classes). Both round-1
corrections applied exactly and re-verified; the revision introduced no new
defects. `a6_confirmed: true` with the route rejecting → recorded
**accepted-pending-route**; the controller records the verdict in
review-log.jsonl (A12) and sets the coverage row (A11). F-3 (stake-corner
convention note) is re-flagged to the controller as a campaign-level action,
explicitly not charged to this artifact, consistent with the round-1
adjudication and accepted CU-123 precedent.

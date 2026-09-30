# T-31 final closure spot-audit — sample W5 (two accepted artifacts, deterministic hash-ordered sample)

**SAMPLE VERDICT: ACCEPT** — both sampled cells hold on a fresh six-class
re-score; no campaign-level revise sweep opens from this sample.

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; task T-31 final independent senior
review (campaign plan Stage 4, closure review before user acceptance). The
working tree is at final HEAD (controller bookkeeping commits past the base);
per the ask, parse reproduction uses the HEAD binaries deliberately — every
reproduction below matched the recorded state, so no fresh drift finding arose.

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
(sha256 `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45`).
Prior W5 verdicts (`reviews/w5-r1/`, `reviews/w5-r2/`) were read as context
only; no credit was taken from them — every scored claim below rests on a check
run in this session.

---

## Cell 1 — CU-214-reward-governance-votes × cabol — **ACCEPT** (all six classes pass)

### Provenance checks (run 2026-09-30)

- Artifact sha256 `49c50e1daa158702952333985ec5cb030914e39d43ea8bf8d7c2e3c8dc8e3fa6`
  — verified by `shasum -a 256` (matches the ask and the coverage.jsonl row).
- Source sha256 `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00`
  on `…/repositories/HarmonicLabs/reward-gov-votes/84b7c677d4c7/src/index.pebble`
  — verified by `shasum -a 256` (matches ask, header line 6, LIMITATIONS).
- License MIT — confirmed: repo `LICENSE` head reads "MIT License / Copyright
  (c) 2026 Harmonic Laboratories LTD". Header line 7 matches.
- Phase 8 authority pin — `PHASE8-DESIGN-ACTIONS.html` sha256
  `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (matches
  the style-guide pin; also re-asserted by the lane's LIMITATIONS).
- LOCK fixture pin — `test/family/locked_fc01/family_vesting_claim.cabol` sha256
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (matches
  style-guide pin).
- coverage.jsonl row: sha, lane `wave-cu-214-reward-governance-votes-cabol`,
  parse_exit 1, diagnostic `…cabol:193:36`, state accepted-pending-route — all
  consistent with the artifact header and the gate below.

### Mechanical gate (reproduced)

Command: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.cabol`
→ exit 1, first diagnostic
`error: [CABOL-SYNTAX-ERROR] …CU-214-reward-governance-votes.cabol:193:36`
(`Unknown keyword '0'` on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`) — byte-identical
to the state of record (`parse-rejected-route-prelock`; VERIFICATION.md "cabol"
section, exit 1, 193:36). The rejected form is the locked fixture's own line
(LOCK:10), so per A6 and the style-guide surface-baseline caveat this is
evidence, not a defect.

### Six-class re-score (fresh)

**1. Fidelity — pass.** Source (`index.pebble`, 26 lines, read in full):
`rewardVote` requires the Some-datum (line 11) and
`tx.votes[expectedVoter][govActionId]` presence (14-15); `recoverExpired`
requires finite lower bound `> expiry` (21), exactly one output (22), and
`outputs[0].address.payment.hash() === ownerPkh` (23). Artifact:
CONSTR 0 arm checks `EXPECTED-VOTER IS OMITTED` (exact Some-destructure
counterpart) then keyed-fail-closed REJECT on the vote lookup; CONSTR 1 arm
spells the fence `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
WS-EXPIRY` (strict `>` per CBL-27; verb semantics independently verified —
see class 4), the owner leg as `CALL "value-paid-to-pubkey" … IF WS-PAID IS
LESS THAN 1` (payment-credential comparison; the all-outputs fold instead of
output[0] is disclosed and dominated by the terminal count-gap REJECT), then
the keyed REJECT for the exactly-one-output gap; WHEN OTHER rejects. Leg
reordering (source: expiry→count→owner; artifact: expiry→owner→count-gap) is
disclosed and decision-neutral (every recovery rejects either way). The
one-tick open-bound divergence is disclosed (banner; LIMITATIONS line 12) and
dominated. Parameters: expiry/ownerPkh disclosed deployment placeholders
(CBL-30(3)); govActionId undeclared under the pinned CU-143/CU-145/CU-063
"placeholder needs an expressible consumer" law — all recorded in
LIMITATIONS.md line 14. No policy literal missing, altered, or inverted; every
gap has a limitations entry.

**2. Surface legality — pass.** The tagged LINKAGE is LOCK's own surface
(TAG 0/TAG 1, `TIME-RANGE USAGE POSIX-TIME-RANGE` = LOCK:19, `SPENDING-REF
USAGE DATA TAG 0` with `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE
INTEGER` = LOCK:35-37; sixteen TxInfo positions all present). `USAGE DATA
OPTIONAL` without TAG is the CU-143 GOV-STATE spelling (CU-143 `.cabol:396`,
verbatim `03 GOV-STATE USAGE DATA OPTIONAL.`) and 27 accepted artifacts carry
it; the Phase 8 ledger states OPTIONAL is an independent clause that does not
replace USAGE or TAG, and `IS OMITTED` reads the Maybe wrapper — inventing a
TAG for the un-vendored buildooor Voter would fabricate wire facts, which the
banner correctly refuses. `WHEN CONSTR 0 ()` empty binds are grammar-legal
(`when_constr_arm` uses `separated_list(COMMA_DELIM, constr_bind)`,
`src/parser/parser.mly:1637-1641`) and campaign-precedented (8+ accepted
artifacts). `IS OMITTED` = LOCK:47 family; `IS AFTER` = CBL-18/CBL-27;
`CALL … RETURNING` = FC05:70 form with a real builtin (class 4 below); word
relational `IS LESS THAN` = CBL-13; no SCRIPT-PURPOSE on the tagged LINKAGE =
CBL-04 (purpose in banner line 8). Five distinct REJECT literals — counted.

**3. Idiomaticity — pass.** Reads like LOCK/FC05: verb-noun paragraph
`VALIDATE-REWARD-VOTES` (CBL-20), `WS-` scratch groups (CBL-21), column-7
banner with wire shapes and numbered policy steps (CBL-23), `OF`-qualified
access (CBL-12). No rewrite suggestions.

**4. Honesty — pass.** Every banner claim I audited reproduced against
reality: `emulated/rewardVote.ts:59` = `redeemer: new DataConstr( 0, [] )`;
`emulated/recoverExpired.ts:59` = `DataConstr( 1, [] )` and `:63` =
`invalidBefore: txBuilder.posixToSlot( Date.now() )` (closed bound);
`sendToScript.ts:45-48` attaches `datum: new Voter({…}).toData()` (bare Voter —
pins the datum wire against parameter relocation); `constants.ts:3-6,8,10`
(govActionId TxOutRef / expiry POSIX-ms int / ownerPkh pkh);
`getAppliedValidator.ts:20-31,58-62` (three params applied at deployment);
README spend-endpoints table (`rewardVote Constr(0,[])`, `recoverExpired
Constr(1,[])`); `wrongUserVote.ts` located at `src/offchain/emulated/` with
the wrong-voter voting procedure (the lookup-miss failure class). Compiler
claims: no votes probe in the V3 CALL catalogue — verified by reading the
dispatch table (`src/cps/transform.ml:3611-3647`: value-of-*-asset, tx-valid-*,
count/sum-*-at-script, *-at-address-with-lovelace-at-least, read-*-datum-field,
count-signatures-in, data-constr-*, data-equals — no votes entry); output
counting only at-script or at-complete-Address — verified
(`count-tx-outputs-at-script` / `count-tx-outputs-at-address-with-lovelace-at-least`;
`transform_v3_helpers.ml:3223-3229` comment: "intentionally compares complete
addresses rather than only payment credentials"); `value-paid-to-pubkey` folds
outputs matching payment credential Constr 0 (PubKey) with the given hash over
(policy,name) — verified (`transform_v3_helpers.ml:994-1025`); `IS AFTER`
reads the lower bound, honors closure (strict → value+1), and faults on
non-Finite bounds — verified (`transform_validate.ml:359-400`, `ValidateTimeAfter`).
LIMITATIONS.md carries the full gap record with the CBL-28 net-acceptance
sentence ("strictly stronger … acceptance set is empty"). No overstatement
found.

**5. License/provenance — pass.** Complete 12-key header (lines 1-12), all
fields verified against the corpus snapshot and coverage.jsonl; lane id is the
CBL-30(2) unit-based form and matches the coverage row exactly.

**6. Parse evidence — pass.** VERIFICATION.md records command, exit 1, state,
and the 193:36 diagnostic; I reproduced the gate byte-identically at HEAD (see
above). No unlogged failure.

### Notes (non-blocking, for the record)

- Banner lines 6 (87 cols, the pinned sha256) and 12 (76 cols, reviewer token)
  exceed the traditional 72-column reference width. This shape is
  campaign-precedented (CU-086/CU-143/CU-164/CU-063 all measured maxcols=87
  this session) and CBL-02 as written mandates Area A/B columns and col-7
  comments (both conform), not a width cap. No correction demanded.
- The banner's `transform.ml` citations were read at the base pin and drift by
  a few lines at HEAD (dispatch table ≈3611-3647 vs cited 3608-3646); the
  content claims are intact at HEAD (verified above). Immaterial bookkeeping
  drift, honestly labeled "read at the base pin" in the banner.

---

## Cell 2 — CU-162-plinth-plutarch-comparison-guardrail-pro × cabol — **ACCEPT** (all six classes pass)

### Provenance checks (run 2026-09-30)

- Artifact sha256 `b07e020d6958ca57059cff27cfe77cda72e6c9670dbb2365c7e224b29eec9f57`
  — verified by `shasum -a 256` (matches the ask and the coverage.jsonl row).
- Source sha256 `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc`
  on `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Constitution/Contracts/ConstitutionSorted.hs`
  — verified by `shasum -a 256` (matches ask and header line 6).
- License BSD-3-Clause — confirmed via `plinth-plutarch-paper-code.cabal`
  (`license: BSD-3-Clause`; no LICENSE file ships in the snapshot). Header
  line 7 matches the corpus row.
- Sibling-module hashes re-verified: `ConstitutionConfig.hs`
  `77615f26ce3caac216592a0f54da79853190cac465f17b99a324c74d5422f5b4` (banner
  cites 77615f26…); `ConstitutionSortedPlinth.hs`
  `cc221c36ba672e3f84f8bb001722f18127be0bde252d9775753bae531840ea7` (LIMITATIONS
  karda cites cc221c36).
- coverage.jsonl row: sha, lane `w5-cu-0162-cabol` (matches the artifact
  header's short-form lane id — the controller reconciled the two W5 lane-id
  spellings), parse_exit 1, diagnostic 161:36, revision `w5-r1-revise
  (2026-09-30)`, review `ACCEPT (W5 round 2, FINAL)`, state
  accepted-pending-route — all consistent.

### Mechanical gate (reproduced)

Command: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.cabol`
→ exit 1, first diagnostic
`error: [CABOL-SYNTAX-ERROR] …CU-162-plinth-plutarch-comparison-guardrail-pro.cabol:161:36`
(`Unknown keyword '0'` on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`) — matches the
recorded state (VERIFICATION.md "cabol" section, exit 1, 161:36, re-gated post
w5-r1-revise 2026-09-30). Again the locked fixture's own line, so A6 applies.

### Six-class re-score (fresh)

**1. Fidelity — pass.** Source (read in full, 277 lines): the validator takes
the config as its first Data argument (273-275) and acts only on
`PProposingScript` (247-248; `_ -> perror` 266); it decodes the governance
action as a raw constr (250-252) and dispatches: tag 0 runs the sorted
merge-join over changed params at field 1 (255-262), tag 2 is `pconstant True`
(263), any other tag errors (265). Artifact: the TAG 5 LINKAGE boundary
realizes the proposing-only narrowing; `EVALUATE MATCHING GOV-ACTION` dispatches
tag 0 → keyed fail-closed REJECT (the join needs map reads, dynamic-list
recursion, and list length — none exist on this surface, CBL-25 and the
verified CALL catalogue), tag 2 → ACCEPT (the source's own unconditional arm),
WHEN OTHER → REJECT (perror). Decision-exact on every expressed leg; the
guardrail join, its int/rational predicate loops, and the ParamList recursion
are recorded, not half-spelled (the CU-164 "no dead arithmetic" law); the
config parameter has no carrier on the one-argument USING boundary and no
datum exists on a ProposingScript — recorded in LIMITATIONS, not silenced. Net
acceptance relation stated (strictly stronger; accepts exactly the tag-2
proposals the source accepts). No missing/altered/inverted policy literal.

**2. Surface legality — pass.** TAG 5 ProposingScript boundary is a PHASE8
wire fact (grep of the authority: `ProposingScript = Constr 5 [ProposalIndex,
ProposalProcedure]`); PROPOSAL TAG 0 with three 04 children matches the
verified wire shape (test builder `ProposalProcedure 0 (PubKeyCredential "")
govAction`; `ParameterChange Nothing changedParams Nothing`;
`TreasuryWithdrawals Map.empty Nothing`). Nested 04-under-tagged-03 is LOCK's
own shape (LOCK:35-37). Multi-arm EVALUATE MATCHING (0, 2, OTHER) is FC05's
shape (FC05 dispatches three CONSTR arms). The round-1 blocking finding (zero-
statement `WHEN CONSTR 2` arm) is fixed in the current artifact: the arm
carries `ACCEPT` (line 224) and there is no trailing `ACCEPT.` after
END-EVALUATE — exactly the r1-recommended correction, and `nonempty_list(statement)`
(`src/parser/parser.mly:1642`) is now satisfied on every arm. Bind targets
declared in WORKING-STORAGE per FC05:43-55; `USAGE DATA` opaque scrutinee per
CU-143:407-408; no SCRIPT-PURPOSE on the tagged LINKAGE (purpose `proposing`
in banner line 8); sixteen TxInfo positions all present.

**3. Idiomaticity — pass.** FC05 pattern throughout (per-arm WS bind groups,
banner-documented constr tags, WHEN OTHER with distinct reason literal). No
rewrite suggestions.

**4. Honesty — pass.** Banner citations verified against reality:
`ConstitutionConfig.hs` PredKey tags 0/1/2 and ParamValue tags 0/1/2/3 via
`makeIsDataIndexed` (read directly); ConfigEntry = two-field (pceParamId,
pceParamValue) record (≈158-164); `Test/ConstitutionSorted.hs:33-43` builders,
`:108-110` pos5 = `TreasuryWithdrawals Map.empty Nothing` ("always accepted"),
`:213` neg12 = `mkFakeContextFromGovAction InfoAction` (the non-PC/TW class);
source line pins 248 (`PProposingScript _ pp`), 263, 265, 266, 272-276,
197-232, 156-187, 50-66, 103-121, 169-186 all match my read of
ConstitutionSorted.hs. The variant record (Plinth twin, unselected) and the
outside-the-row-pinned-hash reads are disclosed. LIMITATIONS.md carries the
full gap record including the CU-164 no-dead-arithmetic law and the net
relation. No overstatement found.

**5. License/provenance — pass.** Complete 12-key header; hashes and license
verified; lane id matches the coverage.jsonl row exactly (the short form and
its Area-B-overflow justification are self-disclosed in LIMITATIONS and were
reconciled by the controller).

**6. Parse evidence — pass.** VERIFICATION.md records command, exit 1, state,
161:36 diagnostic, and the post-revise re-gate; reproduced byte-identically at
HEAD. No unlogged failure.

### Notes (non-blocking, for the record)

- Same two over-width banner lines as CU-214 (87-col sha256, 76-col reviewer);
  same campaign precedent; no correction demanded.
- The lane's flagged composition ("no locked precedent declares a LINKAGE item
  with two accepted tags") is resolved by FC05's three-arm EVALUATE MATCHING —
  the dispatch is on the MATCHING arms, not on a TAG declaration, so no
  finding.

---

## Sample-level conclusion

Both sampled W5 cells independently survive a fresh, evidence-first re-score
of all six rubric classes at final HEAD. Provenance pins, mechanical gates,
corpus citations, compiler-source claims, style authorities, and campaign
ledger consistency were all re-verified in this session (command outputs in
the session record; hashes in SHA256SUMS). No finding rises to REVISE or
REJECT in either cell; the three notes recorded above are non-blocking
observations already disclosed or precedented inside the campaign. The
sample verdict is **ACCEPT** — the W5 accepted population holds at closure
for this sample; no revise sweep opens.

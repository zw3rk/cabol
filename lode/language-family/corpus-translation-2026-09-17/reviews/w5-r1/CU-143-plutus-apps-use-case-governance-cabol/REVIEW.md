# REVIEW — CU-143-plutus-apps-use-case-governance x cabol (W5 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's first locked-surface form, the
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line 359 — the same rejection class the
byte-locked fixture LOCK itself takes (`10:36`, `Unknown keyword '0'`); the
failure is reproduced and logged — §6, and every form the artifact uses is
authority-sanctioned — §2). Remaining notes are non-blocking observations
(O-1..O-3); none consumes a revise round.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution direction (CLAUDE.md), after the Kimi allowance was
exhausted. Review date 2026-09-29; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W5 review round 1 (campaign plan
T-21). Reviewer is not the author lane (lane `w5-cu-0143-cabol`); no
translator self-report was requested, reconstructed, or consulted (bias
control, plan §9) — the unit companions (SOURCE.md / LIMITATIONS.md /
VERIFICATION.md, controller-assembled) were audited claim-by-claim and none
of their claims was credited as proof (per the review ask).

---

## 0. Objects of review and hash verification (run this session)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.cabol`
  — `shasum -a 256` → `bbec514df78e1366d178b9c1414d3fa90ff1f419a257478a4b2b4bd8b9ed734b`
  (matches the ask's expected hash; recorded in SHA256SUMS).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Governance.hs`
  — `shasum -a 256` → `82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b`
  (matches the corpus row's expected hash and the artifact header line 6).
  Read in full (263 lines) before scoring.

## 1. Fidelity (blocking) — PASS

Source policy inventory (Governance.hs, cited by source line) vs artifact:

- **Machine shape.** `mkStateMachine Nothing (transition params) isFinal` with
  `isFinal _ = False` (152-154): no S3 whole-value tail and no thread-token S2
  leg appear in the artifact — correct, and the banner (artifact 27-37,
  122-128) states exactly this reading, which I verified against the vendored
  framework `plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs`:
  line 94 `smCheck = \_ _ _ -> True`, line 118 `findOwnInput`, lines 129-139
  the S3/S5 split, line 140 `Nothing -> trace "S6" ... False` (sed output
  reproduced in session).
- **Transition dispatch (185-208).** The five GovInput constructors
  (104-111, unstableMakeIsData order MintTokens=0/ProposeChange=1/AddVote=2/
  FinishVoting=3/Check=4) map to the artifact's redeemer `EVALUATE MATCHING`
  with the same tags (455-472 closed, 481-497 open). State gating is
  decision-exact: `GovState{mph}` record-wildcard (187) → MINT dispatches
  from BOTH voting arms (456-457, 482-483); `ProposeChange` requires
  `Nothing` (193) → performed from closed (458-459), rejected from open
  (484-486); `AddVote`/`FinishVoting` require `Just` (197, 204) → performed
  from open (487-490), rejected from closed (460-465); `Check` and the
  catch-all `_ -> Nothing` (208) reject everywhere (466-471, 491-496). Every
  reject carries a distinct reason literal (CBL-07).
- **MINT arm (187-191).** Continuation is `State s stateValue` — the artifact
  checks all three GovState fields unchanged (law data-equals 531-537, mph
  EQUALS-BYTES 538-543, voting data-equals 544-550) plus the ada re-lock
  (551-559); the two inexpressible legs (per-asset L9 mint equalities over
  the redeemer's runtime token-name list; the zip(initialHolders, tns)
  payments — no runtime list scan CBL-25, no arbitrary-Address payment probe)
  key the fail-close (560-561). L9/La semantics verified at
  `plutus-tx-constraints/.../OnChain/V2.hs` 105-107 (`Value.valueOf ...
  == v`) and 108-125 (`vl `leq` valuePaidTo ...`).
- **PROPOSE arm (193-195).** `ownsVotingToken owner mph tokenName` with the
  PROPOSAL's tokenName (194) — artifact drills field 1 of the redeemer's
  Proposal (595-596) and pays ≥1 of (mph, prop-tn) to the owner
  (597-618, PubKeyCredential branch); continuation opens voting with the
  same proposal (tag 0 + payload data-equals, 637-652) = `Just (Voting
  proposal AssocMap.empty)` minus the empty-map leg, which keys the
  fail-close (665-666) and is recorded.
- **VOTE arm (197-202).** Fence `Interval.lessThan $ votingDeadline p - 1`
  (199): I verified `lessThan s = ValidityInterval Nothing (Just s)` =
  `[-∞,s)` at the vendored `ValidityInterval.hs` 78-82 and the containment
  direction (`toPlutusInterval interval `contains` txInfoValidRange`) at
  V2.hs 82-84 — the artifact's operand is the STATE's in-flight proposal
  deadline (WS-PROPOSAL field 2, 704-705), `SUBTRACT 1` (707), then
  `VALIDATE TIME-RANGE ... IS BEFORE WS-VOTE-BY` (708-709) — the exact
  strict-upper-bound reading, and the identical composition accepted as
  CU-145:566-571. Token delivery uses the VOTER's redeemer tokenName
  (WS-V-TN, 714-716) = source line 200. Continuation keeps law/mph and the
  in-flight proposal (737-765) = `Voting p newMap` minus the map leg, which
  keys the fail-close (778-779) and is recorded.
- **FINISH arm (204-206).** Voting reset to Nothing checked decision-exact
  (tag 1, 818-824); mph unchanged (812-817); the ayes tally /
  `ayes >= requiredVotes` / newLaw-vs-oldLaw law write is the recorded gap
  keying the fail-close (834-835) — `requiredVotes` (130-131) rides on it and
  its non-relocation is recorded (banner 166-181, CBL-30(3) disposition, no
  placeholder invented).
- **Dual purpose (A9).** The module's on-chain subject is the spending
  state-machine validator; the forwarding minting policy (223) is library
  machinery — purpose recorded `spending` (header line 8) with the other
  half disclosed (banner 36-45), the CU-142/CU-145 convention. Not a swap.
- **Off-chain scope** (schema 120-122, contract 211-226, proposalContract
  229-244, client 167-168, mkTokenName 171-172, getLaw, GovError, covIdx)
  dropped and itemized (banner 264-271; LIMITATIONS line 15).
- **Net acceptance relation.** Reject-all — all four arm paragraphs end in
  `REJECT BECAUSE` (560-561, 665-666, 778-779, 834-835), the single `ACCEPT`
  (444) is unreachable, matching the disclosed "strictly stronger" relation
  (LIMITATIONS line 16). Fail-closed rung (CBL-28(b)) is the right rung here
  — the keyed legs are state-write verifications (votes map, law swap) whose
  acceptance would authorize unverified transitions — and matches both
  accepted same-repo precedents.

## 2. Surface legality (blocking) — PASS (A3/A7)

Every construct is sanctioned by LOCK, the Phase 8 authority, the style
guide, or an accepted prior-wave artifact; I found no invented syntax and no
cross-language leakage.

- Tagged LINKAGE is field-for-field the LOCK shape (LOCK:10-43 vs artifact
  359-396): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO ... TAG 0.`
  with all 16 positional slots as `FILLER USAGE DATA` + `TIME-RANGE USAGE
  POSIX-TIME-RANGE` / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO ...
  TAG 1.` with `SPENDING-REF TAG 0`, `TX-ID PIC X(32) USAGE BYTE-STRING`,
  `TX-INDEX USAGE INTEGER` (CBL-09). `*>` inline tails per CBL-23/LOCK:12.
- `03 GOV-STATE USAGE DATA OPTIONAL.` without TAG — the accepted CU-142:268
  / CU-145:315 spelling, banner-justified (391-395).
- No `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04 correction record);
  purpose stated in the banner (line 8) ✓. No FC04 minting-shell forms, no
  v3-pragma composition — the wave-relevant mint-form failure mode does not
  arise (pure spending artifact).
- `EVALUATE MATCHING` — CBL-15/FC05:68-88; nested inside WHEN branches incl.
  on WORKING-STORAGE bind targets: CU-142:280-315 (state→redeemer) and
  CU-142:424-445 (`EVALUATE MATCHING WS-RECIPIENT`/`WS-CRED`, a WS bind
  target). `WHEN CONSTR 1 ()` empty bind lists: CU-142:285/299/309. All 9
  EVALUATEs close with WHEN OTHER (CBL-14).
- CALL probes — every name the artifact uses
  (`count-tx-inputs-at-script`, `count-tx-outputs-at-script`,
  `read-output-datum-field-{data,bytes}`, `data-equals`, `data-constr-tag`,
  `data-constr-field-{data,bytes,int}`, `value-paid-to-pubkey`,
  `sum-{input,output}-value-at-script`) is in the shipped dispatch table at
  `src/cps/transform.ml:3611-3641` (grep run this session); `FUNCTION
  EQUALS-BYTES` is a sanctioned intrinsic (`src/cps/transform_expr.ml:1150`)
  and used by both accepted precedents.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE <WS operand>`
  — CBL-18's locked qualified form with the IS BEFORE spelling; CU-145:570-571
  is the identical sentence. `MOVE`/`SUBTRACT` — CU-145:568-569, FC05:78.
- `PIC X(28) VALUE SPACES` own-hash placeholder (CBL-30(3) disclosed-
  placeholder spelling; CU-142:188, CU-145:234); `PIC X(1) VALUE x""` ada
  selectors (CU-142:244-245); `PIC X(64)` nominal token-name width
  (CU-142:220); `PIC S9(18) USAGE COMP-5` times/amounts, `PIC X(28)`/`X(32)`
  hashes (CBL-22). No undeclared temporaries (all WS items declared,
  CBL-21).
- Fixed columns (CBL-02): divisions/paragraphs in Area A, sentences Area B,
  `*` col 7 banner/comments — verified by reading the full file; no tabs,
  no trailing whitespace, ASCII-only (§4).

## 3. Idiomaticity (quality) — PASS (A4)

The artifact reads exactly like the accepted W4 same-repo register
(CU-142/CU-145): same top-level `IF <datum> IS NOT OMITTED … ACCEPT / ELSE
REJECT "SPENDING DATUM IS REQUIRED" END-IF.` shell (LOCK:47-55,
CU-142:279-319), same census → expressible prefix → keyed fail-close arm
decomposition, same numbered policy-step comments (CBL-23, FC04 style),
word relationals (`IS NOT EQUAL TO`, `IS LESS THAN`, CBL-13), verb-noun
paragraph names (CBL-20), `WS-` scratch groups (CBL-21), FC05-style per-arm
bind-target groups, CONTRACT-ID derived from the unit id
(`CU-143-GOVERNANCE`, CBL-20), AUTHOR/DATE-WRITTEN matching the wave
convention (`AUTHOR. "W5-CU-0143-CABOL".` — CU-142/CU-145 use the same
lane-author spelling). Lane id `w5-cu-0143-cabol` follows the accepted
`w4-cu-NNNN-cabol`/`w5-cu-NNNN-cabol` wave convention (surveyed across the
corpus-idiomatic tree this session; only the pilot used the `wave-` prefix)
— CBL-30(2)'s unit-based intent is honored. No deviations from accepted
precedent without justification; no rewrite suggestions needed.

## 4. Honesty (blocking) — PASS (A2/A10)

Every companion claim I could test was tested:

- sha256 claims: artifact and source hashes both match (§0).
- Parse record: VERIFICATION.md cabol (exit 1, `parse-rejected-route-prelock`,
  diagnostic `...cabol:359:36`) reproduces exactly under my own run (§6).
- Byte-level self-checks (LIMITATIONS line 18): tabs 0 (awk `/\t/` count),
  trailing whitespace 0 (`grep -cE ' +$'`), non-ASCII 0 (`LC_ALL=C grep -c
  '[^ -~]'`), `9/9 EVALUATE` (9 EVALUATE / 9 END-EVALUATE), `28/28 IF`
  (28/28), single ACCEPT (1) — all verified. One numeric imprecision: the
  claimed "line-length ceiling matching CU-145's 76" — measured ceilings are
  75 (code lines) / 87 (any line) for CU-143 vs 78 / 87 for CU-145, so the
  invariant "within CU-145's ceiling" holds but the quoted number 76 matches
  neither file (observation O-1, non-blocking: the underlying property is
  true; this is a self-check note, not a fidelity claim).
- Probe-table claim ("all CALL names in the dispatch table", verified at
  working-tree HEAD not base pin — honestly flagged): confirmed by my grep
  of `src/cps/transform.ml` at the current tree.
- Framework citations spot-checked against the vendored corpus tree and all
  accurate at the cited lines (OnChain.hs 94/118/129-139/140; V2.hs 63-74
  (own-output), 82-84 (L3 containment), 105-107 (L9), 108-125 (La);
  ValidityInterval.hs 56-61 (bound closures) and 78-82 (`lessThan` =
  `[-∞,a)`)). The VOTE-fence reading derived from them is exact (§1).
- Net acceptance relation claim ("strictly stronger - every arm enforces its
  expressible prefix then rejects"): verified against the code — every arm
  paragraph terminates in REJECT; no accept-anything path exists.
- Uncertainty disclosures are honest, not confidence-inflating: the mph
  encoding note (raw-28-bytes read per CU-142/CU-145 convention; Constr-
  wrapped alternative errors the probe → reject either way) and the
  probe-table-at-HEAD caveat are both stated as uncertainties for the
  reviewer (LIMITATIONS line 18), and both check out.
- SOURCE.md per-lane claims for the cabol cell ("Provenance verified by
  lane: yes", purpose spending) verify against the artifact header and the
  hash run. The controller-census "70/70 provenance_ok" figure is not
  auditable from this cell (O-3, not tested).

## 5. License / provenance (blocking) — PASS (A1/A8)

Artifact header lines 1-12 carry every A1 field: unit-id, corpus-row CC-0143,
source-repo IntersectMBO/plutus-apps, source-commit dbafa0ffd…, source-path,
source-sha256 (hash-verified), license Apache-2.0 (matches the corpus row;
permissive, no GPL/AGPL hygiene issue), purpose spending, base-commit
2c2700dd…, date 2026-09-29, lane w5-cu-0143-cabol. Reviewer token reads
`queued (a senior review is pending; you never self-accept)` — this is round
1 (no earlier round on this artifact), so `queued` is correct per the ask;
never self-filled (CBL-30(1)). CONTRACT-ID/AUTHOR/DATE-WRITTEN present and
conventional (CBL-03). SOURCE.md mirrors the header data consistently.

## 6. Parse evidence (blocking) — PASS (A5/A6)

Reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`, the ask's
exact command):

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-143-plutus-apps-use-case-governance/CU-143-plutus-apps-use-case-governance.cabol:359:36
... Error: Unknown keyword '0'
EXIT=1
```

- Exit 1 and the first diagnostic line match VERIFICATION.md's cabol entry
  byte-for-byte.
- The rejected position is line 359 col 36 = `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` — the exact locked-surface form LOCK itself is rejected on
  (style-guide baseline: LOCK parse → exit 1, `Unknown keyword '0'` at
  10:36). Per plan A6 and the rubric §5 this is evidence, not a defect.
- **A6 determination: confirmed.** (a) Every locked-surface form the artifact
  uses is authority-sanctioned (§2: LOCK/CBL-09/12/13/15/18/22/23, FC05,
  and accepted W4 precedents CU-142/CU-145 for every composition the lane
  itself flagged — nested EVALUATE MATCHING on OPTIONAL datum and bind
  targets, data-constr-tag on probe-returned field Data, chained
  data-constr-field-data drills, field-{bytes,int} on bind targets, USAGE
  DATA bind targets, PIC X(64) nominal width, IS BEFORE on a WS operand).
  (b) The parse failure is reproduced and logged (above; VERIFICATION.md).

## Observations (non-blocking)

- **O-1** — LIMITATIONS.md (cabol, line 18) self-check note says
  "line-length ceiling matching CU-145's 76"; measured ceilings are 75/87
  (CU-143) vs 78/87 (CU-145). The invariant holds; the number is imprecise.
  No action required for ACCEPT; future lanes should quote measured numbers.
- **O-2** — The continuation datum's GovState constructor tag is not read
  (fields 0/1/2 are checked positionally; the policy-relevant Maybe tag IS
  read via data-constr-tag at 639-643/752-756/820-824). CU-142 disclosed its
  continuation-tag gap because its state had three constructors; GovState is
  single-constructor, the banner claims only field-wise equality ("no weaker
  whole-datum form is claimed", 230-233), and the reject-all posture makes
  the unread tag moot. Not a missing-limitations entry.
- **O-3** — SOURCE.md's "each lane re-verified independently (70/70
  provenance_ok)" controller-census figure could not be audited from this
  cell; the cabol cell's own provenance claims all verify (§0, §5).

## Checks run (this session)

1. `shasum -a 256` on artifact and corpus source — both match expected.
2. Full read of Governance.hs (263 lines), artifact (838 lines), SOURCE.md,
   VERIFICATION.md, LIMITATIONS.md.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   `[CABOL-SYNTAX-ERROR] ...:359:36` (reproduced; matches VERIFICATION.md).
4. Byte checks: tabs 0, trailing WS 0, non-ASCII 0, EVALUATE 9/9 END-EVALUATE,
   IF 28/28 END-IF, ACCEPT 1, REJECT BECAUSE 48; line-length max 75 (code) /
   87 (any) vs CU-145's 78/87 (awk/grep).
5. `grep` of all 12 CALL probe names against `src/cps/transform.ml`
   dispatch table (3611-3641) — all present; `EQUALS-BYTES` at
   `src/cps/transform_expr.ml:1150`.
6. Spot-check of vendored framework citations: OnChain.hs 90-96/114-141,
   V2.hs 63-74/82-84/105-125, ValidityInterval.hs 56-82 (sed reads).
7. Precedent comparison reads: LOCK, FC05 ref.cabol, CU-142 cabol (full
   procedure division), CU-145 cabol (fence + probe sections); lane-id and
   AUTHOR conventions surveyed across the corpus-idiomatic tree.
8. Style-guide rule-by-rule pass (CBL-01..CBL-30) over the artifact.

## What I did NOT check

- The other four language artifacts of CU-143 (pascard/adabasic/karda/
  cardalog) — out of scope for this per-artifact review.
- The controller's 70/70 provenance census and the campaign ledgers
  (read-only law; not needed for this verdict).
- The translator's self-report — not requested, not reconstructed (bias
  control, plan §9).
- Any compile/semantics gate beyond `parse` — none exists for the locked
  surface at the base pin (the route rejects it by design), and builds are
  forbidden to this reviewer; no build was run.
- The vendored plutus `c3077e3665ff` TokenName/POSIXTime ToData instances
  cited for datum transparency (not re-read directly; the artifact's
  fail-closed-either-way note covers the alternative encoding, and the same
  reading is the accepted CU-142/CU-145 convention).
- The older CU-017/CU-135/CU-088/CU-008 precedent citations — verified via
  the CU-142/CU-145 dossiers' artifacts directly rather than reopening those
  units.

## Verdict

**ACCEPT** (record as **accepted-pending-route**: a6_confirmed = true, route
rejects on the LOCK-sanctioned tagged-LINKAGE line). Zero blocking findings
in fidelity, surface legality, idiomaticity, honesty, license/provenance,
parse evidence. Observations O-1..O-3 are informational.

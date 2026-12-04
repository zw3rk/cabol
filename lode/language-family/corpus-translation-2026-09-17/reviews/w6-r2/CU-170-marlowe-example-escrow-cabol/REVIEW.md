# REVIEW — CU-170-marlowe-example-escrow × cabol (W6 round 2 — FINAL)

VERDICT: ACCEPT (accepted-pending-route) — the round-1 blocking finding F-1 is
repaired by the preferred correction (a), applied exactly, with the companions
mirrored; all six rubric classes now pass on a fresh, full re-trace; no new
defect introduced by the revision. a6_confirmed: true.

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 2 (campaign plan
T-21/L-5 — second and final revise round). Reviewer is not the author lane;
per plan §9 bias control the translator/reviser/controller notes were treated
as claims to audit, never as proof.

Artifact under review:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol`
sha256 `d00f9c2ad8070271c76832a9d5a166664c2a1306e500382e982ea23810bfa54a`
(reproduced by me this session; differs from round-1's reviewed bytes
`7e606da2…` because the revise lane applied the round-1 corrections — the ask's
pin is the current bytes and they match).

Corpus source of record: `marlowe-cli/test/inline/role-based/cli/escrow.yaml`
at marlowe-lang/marlowe-cardano `99f432d8ef9dbd1b52b7fa089254de15913b490f`
(corpus row CC-0170, Escrow, Apache-2.0), read in full this session; sha256
`5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc`
reproduced by me.

## Corrections verification (round-1 findings → current bytes)

- **F-1 (blocking, honesty/CBL-28): applied-exactly — preferred correction
  (a).** The round-1 review prescribed inserting into `CHECK-TIMEOUT-1`, before
  the outputs census, the CU-146 census idiom with reason literal
  "STATE INPUT NOT FOUND". Current artifact lines 411-415 are exactly that
  five-line block (`CALL "count-tx-inputs-at-script" / USING WS-OWN-HASH
  RETURNING WS-IN-COUNT / IF WS-IN-COUNT IS NOT EQUAL TO 1 / REJECT BECAUSE
  "STATE INPUT NOT FOUND" / END-IF`), placed before the outputs census
  (416-420), character-matching the round-1 code block and CU-146:300-303
  (same idiom, same literal — my grep of CU-146). The paragraph's comment
  (399-405) was updated to describe the state-UTxO input census. The banner
  sentences (134-136, 210-211) and LIMITATIONS.md:13 were kept — now TRUE,
  which I verified semantically, not just textually: my own as-shipped trace
  of every arm under `VALUE SPACES` placeholders (arm-by-arm, below, class 1)
  confirms every path rejects — the stage-1 timeout arm now rejects at the
  inserted `WS-IN-COUNT IS NOT EQUAL TO 1` leg (a SPACES hash matches no real
  script, census reads 0), where before the revision it accepted vacuously.
  LIMITATIONS.md:15 was mirrored: new counts 41/41 IF/END-IF and 40/40 REJECT
  BECAUSE (both reproduced by my greps), an explicit note that the round-1
  revise "added the CHECK-STEP state-UTxO input census to the stage-1 timeout
  arm - the leg that makes the as-shipped fail-closed posture above true on
  every arm", and an honest record of the pre-revise counts (40/40, 39/39) —
  consistent with one added IF/END-IF pair and one added REJECT.
- **F-2 (non-blocking nit, citation range): applied-exactly.** Banner 141-143
  now reads "src/cps/transform.ml dispatch table at the base pin, probes
  ~3571-3583, table ends ~3614" — the round-1 reviewer's own corrected
  numbers, applied verbatim. My independent `git show
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/cps/transform.ml` confirms the
  V3-probe section runs 3565-3592, the eight CALL names this artifact uses
  sit at 3569, 3571, 3572, 3573, 3575, 3580, 3582, 3583, and the dispatch
  table's last entry (`mk-nil-pair-data`) is at 3614 — accurate within the
  stated `~` (value-spent-of-asset at 3569 is two lines below the quoted
  lower bound; the round-1 reviewer gave that same range).
- **F-3 (non-blocking note, MOVE first use): no change required by round 1 —
  none applied; and the note's premise is now superseded.** My fresh sweep
  finds genuine prior-wave accepted `MOVE <literal> TO <identifier>`
  statements in CU-007:301/306/312, CU-008:336/341/347, CU-056:407/419 —
  round-1 looked only at CU-146/CU-138. The construct is grammar-sanctioned
  (`docs/CABOL - Formal Grammar Specification.md:140`) and now has accepted
  precedent; the artifact's banner flag (238-240) remains honest.
- **F-4 (non-blocking note, PIC X(57)): no change required by round 1 — none
  applied.** My grep confirms `PIC X(57)` still appears only in the five W6
  Marlowe units (CU-170/172/174/175/182); the width derivation stays
  disclosed in banner 131-133. Wave-consistent, as round 1 judged.

## Six scored classes (fresh re-review)

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | PASS — every policy-bearing literal, branch, operator and state transition traced to the yaml or recorded in LIMITATIONS.md; as-shipped posture claim now true by my own trace |
| 2 | Surface legality (blocking) | PASS — every form sanctioned by LOCK, CBL rules, FC05/CU-146 compositions, and the base-pin CALL table |
| 3 | Idiomaticity (quality) | PASS — two nano-notes (line 143 banner width; MOVE flag analogy), neither a class-3 REVISE |
| 4 | Honesty (blocking) | PASS — every testable claim in the companions reproduced by me; the round-1 false sentence is repaired in code AND mirror |
| 5 | License/provenance (blocking) | PASS — complete header and SOURCE.md; `reviewer: queued` + prose correct for this round |
| 6 | Parse evidence (blocking) | PASS — gate reproduced byte-identically (exit 1, diagnostic at 304:36 — unchanged, not stale: the inserted code sits below line 304) |

### Class 1 — Fidelity (PASS)

Source term (escrow.yaml 41-136) vs artifact, re-traced decision-for-decision
this session, fresh:

- Four fences: WS-T1..T4 = 1929587625000 / 1961123625000 / 1992659625000 /
  2024195625000 (artifact 260-267) = yaml 135 / 133 / 131 / 129 exactly
  (yaml read in full; line numbers checked). Banner date glosses verified by
  my python3 UTC conversion: 2031-02-23 / 2032-02-23 / 2033-02-22 /
  2034-02-22.
- Fence directions match the pinned `When` reduction, which I read at
  Semantics.hs 615-635: case arms require endTime < timeout (NotReduced
  applicability) → artifact `IF WS-VALID-TO IS NOT LESS THAN WS-Tx REJECT`
  (382-383, 433-434, 471-472, 509-510); timeout arms require timeout <=
  startTime → `IF WS-VALID-FROM IS LESS THAN WS-Tx REJECT` (408, 543, 554,
  566); a straddling interval satisfies neither and rejects — matching
  `AmbiguousTimeIntervalReductionError`.
- Deposit: `DEP-AMOUNT IS NOT EQUAL TO WS-PRICE REJECT` (386-388) =
  applyAction IDeposit equality (Semantics.hs 684-685, read: `amount ==
  evalValue env state val` with account/party/token match) on the term's only
  deposit (yaml 42-50, 50000000); party/account/token fixed by the term and
  disclosed as carried-in-the-encoding (banner 105-108).
- Six choices: banner id table (111-118) matches yaml exactly — 1 "Everything
  is alright" Buyer [0..0] (yaml 53-61), 2 "Report problem" Buyer [1..1]
  (62-69), 3 "Confirm problem" Seller [1..1] (82-89), 4 "Dispute problem"
  Seller [0..0] (91-98), 5 "Dismiss claim" Mediator [0..0] (101-108),
  6 "Confirm problem" Mediator [1..1] (120-127); artifact CH-NUM singleton
  checks 0/1/1/0/0/1 (437, 444, 475, 482, 513, 520); per-stage applicability
  (stage 2: ids 1-2; 3: 3-4; 4: 5-6; stage 1 has no IChoice arm — WHEN OTHER
  REJECT at 393-394) matches NotAppliedAction for non-listed cases.
- Role authorization: CHECK-ROLE-BUYER/SELLER/MEDIATOR (571-597) via
  `value-spent-of-asset(role policy, role token) >= 1`, buyer for the deposit
  and choices 1-2, seller for 3-4, mediator for 5-6 — matching each
  `choice_owner`/`input_from_party` role token; timeout arms carry no role
  leg (216-218 discloses this deliberately; faithful — a timeout reduction
  needs no authorization). The spend-vs-minted caveat is disclosed (145-154).
- Pay directions: Report pay (yaml 70-79) is internal (`to: account:
  BuyerRoleToken`) → CHECK-STEP re-lock leg `sum-output-value-at-script >=
  50000000` (618-622) + successor stage 3 — faithful to giveMoney Account
  (Semantics.hs 575-581, read: `Account accId -> addMoneyToAccount`); Dismiss
  pay (yaml 110-118) is external (`to: party: SellerRoleToken`) →
  CHECK-CLOSE-SELLER payout legs (637-652). Close refund owners per stage:
  alright→seller (441), stage-2 timeout→seller (546), confirm/dispute-timeouts
  →buyer (479, 557, 569, 524) — matches refundOne (Semantics.hs 526-539, read)
  and each account's contents per stage; stage-1 timeout close has empty
  accounts and only census legs (397-420) — correct.
- Continuation leg: `count-tx-outputs-at-script >= 1` +
  `read-output-datum-field-int(hash, 0) = expected next stage` (613-627); the
  literal field index `0` is the implementation-required spelling (base-pin
  transform.ml:3242-3244, read via git show: "field-index must be an integer
  literal"), with accepted precedent CU-146 and CU-008:314-315/CU-213.
- As-shipped posture (the repaired claim): I traced every arm under the
  shipped `VALUE SPACES` placeholders myself. Stage-1 deposit: role leg reads
  0 → REJECT (579-580). Stage-1 timeout: input census reads 0 ≠ 1 → REJECT at
  the NEW leg (413-414) — the F-1 repair. Stages 2-4 choice arms: role legs
  read 0 → REJECT. Stages 2-4 timeout arms: CHECK-CLOSE-* payout ADA leg
  reads 0 < price → REJECT (645-646, 668-669). Datum-omitted and
  stage-unrecognised guards REJECT (346-347, 363-364, 370). So "every arm
  rejects" (banner 134-136, 210-211; LIMITATIONS.md:13) is now true on every
  path, and "strictly stronger overall" as shipped holds.
- Subject selection (CBL-29): the on-chain subject is the Initialize contract
  term; the wallet/Mint/CheckBalance/Prepare/AutoRun/Withdraw choreography is
  dropped with an explicit scope note (227-232). Per the W6 rule this row is a
  Marlowe contract definition judged against the pinned V1 semantics and the
  unit's declared subject selection — consistent with the unit's other
  languages (SOURCE.md read).
- Recorded limits all map to real code: one-directional locked-value leg
  (LIMITATIONS:9 ↔ 621), one-input redeemer (LIMITATIONS:10 ↔ 379-395
  structure), min-ADA non-assertion (LIMITATIONS:11 ↔ banner 203-206),
  choice-id numbering (LIMITATIONS:12 ↔ banner table), placeholder posture
  (LIMITATIONS:13 ↔ 255-257). No silent simplification found.

### Class 2 — Surface legality (PASS)

- LINKAGE mirrors LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
  full read; sha256 prefix `e04afa5e` re-verified against the style-guide pin)
  field-for-field: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO
  USAGE DATA TAG 0.` with all sixteen TxInfo slots in LOCK's order,
  `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `02 REDEEMER USAGE DATA.`, `02
  SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`
  (artifact 304-332 vs LOCK 10-37); the unused signatories slot is `FILLER
  USAGE DATA. *> signatories…` — the CBL-09 skip form. No `SCRIPT-PURPOSE.`
  — correct for the tagged LINKAGE (CBL-04; purpose stated in banner line 8).
- `03 ESCROW-STATE USAGE DATA OPTIONAL.` (336) — the untagged-OPTIONAL
  spelling, CU-146:205 exact (my grep); guarded by `IF ESCROW-STATE IS
  OMITTED` (346) and dispatched by `EVALUATE MATCHING … WHEN CONSTR 0
  (WS-STAGE) … WHEN OTHER` (CBL-15/FC05); the nested `EVALUATE MATCHING
  REDEEMER` composition is CU-146:221-254 precedent (my grep), including
  nullary `WHEN CONSTR 2 ()` (391, 455, 493, 530).
- All eight CALL names ship in the base-pin dispatch table (git show,
  probes section 3565-3592): value-spent-of-asset (3569), tx-valid-from
  (3571), tx-valid-to (3572), count-tx-inputs-at-script (3573),
  count-tx-outputs-at-script (3575), sum-output-value-at-address (3580),
  sum-output-value-at-script (3582), read-output-datum-field-int (3583).
  Every arity matches the base-pin implementations I read
  (value-spent-of-asset requires (policy, name) — 2731; the censuses require
  (script-hash) — 2771/3054; the sums require (script-hash, policy, name) /
  (address, policy, name) — 3227/3167; the datum read requires (script-hash,
  field-index-literal) — 3243-3253; the validity probes take no USING).
- `MOVE 2/3/4 TO WS-EXPECTED-NEXT` (389, 448, 486) — grammar-sanctioned
  (grammar:140) with prior-wave accepted precedent (CU-007:301, CU-008:336,
  CU-056:407); `PIC X(57)` payout placeholder is W6-internal, derived and
  disclosed (131-133).
- Word relationals only; `REJECT BECAUSE` with distinct-per-failure-mode
  literals (33 distinct over 40; the repeats are the same shared-check reason
  across sibling paragraphs — "CLOSE MUST NOT CONTINUE THE ESCROW" ×3 and the
  CU-146-idiom "STATE INPUT NOT FOUND" ×2 — mirroring CU-146's own shared
  census literal); `ACCEPT.` last in the main paragraph (372); named
  verb-noun paragraphs; `END CONTRACT CU-170-MARLOWE-ESCROW.` (678);
  WORKING-STORAGE `WS-` scratch (CBL-21); `PIC S9(18) USAGE COMP-5` for
  times/amounts; `VALUE x""` ADA spelling = CU-146:163-164 exact (my grep);
  `VALUE SPACES` placeholder posture (CBL-30(3)/CU-084).
- Columns (my awk census): every division/section/paragraph/01 at col 8,
  sub-levels at col 11, sentences col 12+ — 0 violations against the
  LOCK+CU-146 scheme. Forbidden-construct sweep (my grep): no `==`/`!=`/
  `&&`/`||`/`GO TO`/`GOBACK`/`STOP RUN`/`REMARKS`/`FILE SECTION`/
  `TRANSACTION SECTION`/`CURRENT-TIME` in code; the only `==` hits are
  banner comment prose (163, 177) — exactly as LIMITATIONS.md:15 records.
- Route behavior is not the legality test: the artifact exits nonzero on
  LOCK's own line-10 form (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, artifact
  304) — pre-lock-route rejection of a sanctioned locked form, which is A6
  evidence, not a defect.

### Class 3 — Idiomaticity (PASS)

Reads like the canonical FC/CU-146 shape: guard-early main paragraph with
`ACCEPT.` last, verb-noun sub-check paragraphs consumed by `PERFORM`,
shared-check paragraphs for the repeated close/step legs, banner documenting
datum/redeemer shapes and every disclosed deviation. Two nano-notes, neither
rising to a class-3 REVISE (both legal, both disclosed/flagged):
- Banner line 143 is 84 columns (introduced by the F-2 citation correction).
  Accepted precedents CU-146/CU-138 each carry exactly one >80 line (the 87-col
  sha256 banner line); an 84-col comment-only banner line is within that
  demonstrated banner tolerance, but the campaign norm of one long line (the
  sha pin) per banner is now softly exceeded. Cosmetic only.
- Banner 238-240 flags the MOVE composition citing "the FC03
  set-then-PERFORM shape"; FC03 sets via `PERFORM VARYING`, so the analogy is
  loose (round-1 F-3 said the same) — the banner correctly flags it for
  review, and my sweep shows direct prior-wave precedent (CU-007/008/056),
  so the flag is conservative, not wrong.

### Class 4 — Honesty (PASS)

Every testable claim audited this session; all verify:
- Artifact sha256 `d00f9c2a…` and source sha256 `5efa6431…` both reproduced
  (`shasum -a 256`).
- LIMITATIONS.md:15 mechanical claims all reproduced by my greps: 41/41
  IF/END-IF, 5/5 EVALUATE/END-EVALUATE, WHEN OTHER on all 5, 40/40 REJECT
  BECAUSE with intact single-line literals (4 statements split `REJECT
  BECAUSE` / literal across two lines — 363, 451, 489, 526 — the literals
  themselves intact; the same split forms existed in the round-1 bytes),
  forbidden sweep clean, column/layout 0 violations. The pre-revise counts
  (40/40, 39/39) are consistent with exactly one added IF/END-IF and one
  added REJECT — the recorded revision delta is faithful.
- LIMITATIONS.md:13 "every arm rejects" — verified true by my own arm trace
  (class 1); the round-1 falsity is repaired in the code, not papered over.
- Banner Semantics.hs citations re-read at the pin: When 620-631 (clause at
  619-631), applyAction 684-705 (IDeposit equality 684-685; IChoice bounds
  ~695), giveMoney 576-581, refundOne 527-539, totalBalance 885-889,
  MarloweParams rolesCurrency 430 — all exact. Scripts.hs:13
  (`marlowe-rolepayout.plutus`) exact; `marlowe/scripts/*.plutus` exist
  (3 files listed) — the "compiled blobs, not readable in this pin" ground is
  real.
- Banner transform.ml citation verified at the base pin (corrections
  section, F-2).
- Date glosses verified (python3).
- SOURCE.md purpose sentence matches the artifact as read; provenance fields
  mirror the header.
- The translator self-report text inside LIMITATIONS ("lane uncertainties")
  was audited as claims; nothing overstated survived the audit.

### Class 5 — License/provenance (PASS)

Header (artifact 1-12) carries every A1 field: unit id, corpus row CC-0170,
repo, pin, path, source sha256, license Apache-2.0 (permissive — no A8
issue), purpose `spending`, base commit (matches the campaign pin), date
2026-09-30, lane `w6-cu-0170-cabol` (wave convention), reviewer `queued` plus
prose "(a senior review is pending; you never self-accept)" — correct for an
artifact not yet accepted (CBL-30(1)); the ledger records this review.
SOURCE.md mirrors all fields; W6-selection.md:34 confirms row 170 =
CU-170 CC-0170 escrow Apache-2.0 (my grep).

### Class 6 — Parse evidence (PASS)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/cabol parse
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol`
→ **exit 1**; first diagnostic
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol:304:36`
— byte-identical to VERIFICATION.md's record (command route, exit 1,
mechanical state `parse-rejected-route-prelock`, same diagnostic). The
diagnostic is not stale: the revision inserted code only below line 304, so
the rejection point is unchanged. The rejection is on line 304
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — LOCK's own line-10 form (style-guide
A6 caveat: same form, same `Unknown keyword '0'` cause), so it is evidence of
the locked surface, not of an invented construct.

**a6_confirmed: true** — (a) every locked-surface form the artifact uses is
authority-sanctioned (LOCK field-for-field, CBL-09/15/21/22/30 rules,
FC05/CU-146 compositions, base-pin CALL table with verified arities), and
(b) the parse failure is reproduced by me and logged in VERIFICATION.md.
Per the verdict law, the artifact is recorded **accepted-pending-route**.

## Checks run (all executed this session, fresh)

1. `shasum -a 256` on the artifact (d00f9c2a…, matches the ask's pin), the
   corpus source (5efa6431…, matches the row pin), SOURCE.md, LIMITATIONS.md,
   (55a2b400…), VERIFICATION.md, LOCK (e04afa5e… prefix) and the AUTH html
   (454ed2ab… prefix, matches the style-guide pin).
2. Parse gate from the repo root on the prebuilt binary: exit 1, diagnostic
   above, byte-identical to VERIFICATION.md.
3. Full read of `escrow.yaml` (233 lines) and literal-by-literal trace
   against the artifact (fences, price, six choices with owners and singleton
   bounds, role token names and PIC widths, internal vs external pay
   directions, close refund owners per stage, choreography scope).
4. Reads at the pinned repo: Semantics.hs 427-433, 525-541, 574-584, 615-635,
   680-710, 883-890; Scripts.hs 10-17; `ls marlowe/scripts/`.
5. `git show 2c2700dcc4…:src/cps/transform.ml` (read-only): dispatch-table
   bounds, the eight CALL names' entries, and the
   read-output-datum-field-int / census / sum implementation arities.
6. Full read of LOCK; targeted reads/greps of CU-146 (census idiom 300-303,
   OPTIONAL 205, nested EVALUATE MATCHING 221-254, VALUE x"" 163-164),
   CU-138; grep sweeps for MOVE / PIC X(57) / >80-column lines across the
   accepted waves; W6-selection.md row check.
7. Mechanical artifact checks (my greps + awk): IF/END-IF 41/41, EVALUATE
   pairs 5/5, WHEN OTHER ×5, REJECT BECAUSE 40 with 33 distinct literals and
   intact literals, forbidden-construct sweep, Area A/B column census, max
   line 87 at line 6.
8. As-shipped arm-by-arm trace of all ten redeemer arms plus the datum
   guards under SPACES placeholders (the F-1 repair's semantic verification).
9. python3 UTC conversion of the four fence timestamps.
10. Round-1 dossier REVIEW.md read in full; each of its findings checked
    against the current bytes (corrections section above).

## What I did NOT check

- I did not run dune or make (per the ask); the prebuilt
  `_build/install/default/bin/cabol` was used as-is. No other route
  (pascard/adabasic parse, karda/cardalog check) was run — those sibling
  cells have their own reviews.
- I did not read all eight FC00-FC07 `ref.cabol` files end-to-end; I relied
  on the style guide's verbatim FC quotes with line numbers plus direct
  full reads of LOCK and the cited CU-146 sections, and the grammar file for
  MOVE.
- I did not decode the compiled aiken blobs (`marlowe/scripts/*.plutus`) to
  verify the Marlowe chain-level role-coverage/locked-value comparisons; the
  banner's not-readable ground was checked for reality (files exist, cited
  reader at Scripts.hs:13) and the artifact's legs were judged only against
  the readable Semantics.hs — the basis the banner itself claims.
- Marlowe's chain-level subtlety of whether role-token coverage credits
  minted as well as spent tokens could not be settled from the readable pin;
  the artifact's spend-side reading is the conservative one and the
  divergence window is disclosed (banner 145-154).
- No git write operations, no ledger writes, no writes outside this dossier
  (REVIEW.md, SHA256SUMS).

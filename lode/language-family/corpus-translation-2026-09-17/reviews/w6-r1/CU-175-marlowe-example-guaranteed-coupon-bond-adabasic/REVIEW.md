# REVIEW — CU-175-marlowe-example-guaranteed-coupon-bond × adabasic (W6 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true — every locked-surface
form used is authority-sanctioned and the pre-lock parse rejection is reproduced and logged)

- **Unit:** CU-175-marlowe-example-guaranteed-coupon-bond (corpus row CC-0175, Marlowe example —
  Guaranteed coupon bond, category Coupon bond, Apache-2.0)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.abas`
  (sha256 `1f64e89007d3826590c0f28ccb4fbbc08655680b84885da4b6ecacc55be4d020`, verified this session)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after
  the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
- **Bias control:** the translator's self-report was not in the repo and was not requested or
  reconstructed. SOURCE.md/LIMITATIONS.md (controller-assembled from that self-report) were
  audited claim-by-claim against reality; none of their claims was credited as proof.

## Findings

None blocking, none quality. Zero findings across the six rubric classes; observations are
recorded below under "Non-blocking observations".

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. **Artifact + source hashes.** `shasum -a 256` on the artifact and the pinned corpus source:
   artifact `1f64e89007d3826590c0f28ccb4fbbc08655680b84885da4b6ecacc55be4d020` (matches the ask);
   source `/…corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml`
   = `4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7` (matches the ask and
   the artifact header `:6` and SOURCE.md `:9`).
2. **Corpus source read in full** (344 lines). Every policy-bearing literal and line citation in
   the artifact was checked against it — see class 1 below.
3. **Pinned V1-semantics anchors re-derived** at repo pin `99f432d8ef9d`
   (`marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`, `grep -n` + `sed -n` reads):
   `giveMoney ::` at :576 (artifact cites :575-582 — doc comment + whole function, accurate);
   `Close -> case refundOne` at :594 (cited :594-598 ✓); `Pay accId payee tok val cont ->` at
   :599 (cited :599-616 for the pay step incl. `ReducePartialPay` — verified in the :570-635
   read); `When _ timeout cont ->` at :620 with `if timeout <= startTime then Reduced … cont`
   (cited :620-630 ✓ — the artifact's strict liveness reading is exactly this); the IDeposit
   exact-match `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue env
   state val` at :684 (cited :684-696 ✓); `applyCases _ _ _ [] = ApplyNoMatchError` at :733
   within `applyCases` beginning :720 (cited :720-733 ✓); `ApplyNoMatchError ->
   ApplyAllNoMatchError` at :793 (cited :793 ✓).
4. **Redeemer-wrapper anchors.** `Scripts/Types.hs:85-90` read:
   `type MarloweInput = [MarloweTxInput]`, `data MarloweTxInput = Input InputContent |
   MerkleizedTxInput InputContent BuiltinByteString` — the artifact's "list-and-merkleization
   wrapper" claim at `.abas:100-104` is accurate. `Semantics/Types.hs:338-341` read:
   `data InputContent = IDeposit … | IChoice … | INotify` — the artifact's InputContent-algebra
   claim at `.abas:103-105` is accurate.
5. **Golden-reference claim.** `marlowe-test/reference/data/coupon-bond-guaranteed.contract`
   read in full: five nested `when` stages, principal `100000000`, coupon `5000000`, timeouts
   `300000/600000/900000/1200000/1500000`, stage-2 timeout refund = principal + 3×coupon to the
   guarantor — the artifact's `.abas:28-31` claim ("same five-When skeleton … scales the
   constants to principal 100000000, coupon 5000000, timeouts 300000..1500000") is verified.
6. **Fence arithmetic.** 1961123625000 − 1929587625000 = 1992659625000 − 1961123625000 =
   2024195625000 − 1992659625000 = 2055731625000 − 2024195625000 = 31536000000 ms (one year) —
   the artifact's `.abas:32-34` claim verified.
7. **"No corpus artifact compares ValidityStart against a literal"** (`.abas:95-97`,
   LIMITATIONS.md:44 context): `grep -rn "ValidityStart" examples/corpus-idiomatic/…--include='*.abas'`
   — every one of the ~30 `REQUIRE`/`IF Ctx.ValidityStart <op> …` statements in the campaign
   compares against a decoded datum field (`ClaimDatum.Deadline`, `AuctionState.Expiration`,
   `EscrowState.CancelWindowEnd`, …); none compares against an integer literal. Claim verified.
8. **Parse gate reproduced.**
   `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.abas`
   → exit `1`, first diagnostic
   `…CU-175-marlowe-example-guaranteed-coupon-bond.abas:138:1: [ABAS-E2101] TARGET requires a
   dotted target name`. Line 138 is `TARGET PlutusV3` — the normative locked spelling
   (`family_vesting_claim.abas:2`); the pre-lock route demanding a dotted name is the documented
   baseline rejection (style guide "Parse route"; ABA-03 DON'T names the dotted pre-lock
   spelling). VERIFICATION.md records exit 1, mechanical state `parse-rejected-route-prelock`,
   first diagnostic `…abas:138:1: [ABAS-E2101] T` — same path:line:col and code; the recorded
   form is the campaign's width-truncated first line (the ask itself quotes the same truncated
   form). Reproduction matches.
9. **Layout/mechanical checks.** awk over the artifact: `tab-lines=0`,
   `trailing-ws-lines=0`; `file` reports `ASCII text` (no CRLF); grep for `REM`/`*>`/`{…}`/`//`
   comment forms: no matches; full-file read confirms every non-blank line is an
   apostrophe-comment or an uppercase-keyword code line, one statement per line, four-space
   indent per level.
10. **Fixture integrity.** `test/family/locked_fc01/family_vesting_claim.abas` sha256
    `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style
    guide's recorded fixture hash; read in full as the normative spelling.
11. **Precedent reads.** CU-017 (pilot, accepted; ABA-22's reject-all DO), CU-142 (W4;
    no-USES/no-DIM reject-all Marlowe-adjacent precedent), CU-169 (W6 same-wave sibling,
    identical posture and header shape), CU-212 (W-lane; verified `CASE Accept` arm that rejects
    at :112/:126 and the endpoint-renaming note at :97 — both citations in the artifact check
    out), FC05 `port.abas` (pre-lock surface, confirming the artifact correctly avoids every
    pre-lock form: `WITH`, `MATCH`, `TRANSACTION_*`, in-file `TYPE`).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of the embedded Marlowe
contract is traceable in the artifact's arms/rationale comments or recorded in LIMITATIONS.md:

- Constants: Principal 50000000 (yaml :31-32), Interest 4000000 (:34-35), guarantee
  P+3·I = 62000000 (:42-47), repayment P+I = 54000000 (:128-131) — all present
  (`.abas:35-36, :46, :123-124, :146-147, :178-179`) with correct arithmetic (verified
  numerically).
- Five fences with correct stage assignment: guarantee < 1929587625000 (yaml :176), funding <
  1961123625000 (:158), coupon-1 < 1992659625000 (:156), coupon-2 < 2024195625000 (:154),
  repay < 2055731625000 (:152) — `.abas:33-34, :149, :158-159, :168-170, :180-181` and the net
  relation paragraph `.abas:120-135`; every yaml line citation was spot-checked against my full
  read and is exact.
- Deposit classes → four CASE labels + ELSE: the two coupon stages have literally identical
  IDeposit content in the source (:78-87 vs :101-110: BorrowerRoleToken deposits Interest of
  ada into LenderRoleToken), so one redeemer class is the correct reading; the merge is
  disclosed in-artifact (`.abas:110-113`) and in LIMITATIONS ("The Coupon CASE intentionally
  spans two source stages…"). CASE ELSE's IChoice/INotify exclusion is grounded in the verified
  `applyCases`/`ApplyNoMatchError` anchors.
- Value movements (funding payout :66-75, three pass-throughs :89-98/:112-121/:138-150,
  stage-2 timeout refund :159-175, close refunds) are all documented as unverifiable gaps with
  the verified `giveMoney`/`ReducePartialPay`/`refundOne` anchors — no leg silently dropped.
- Purpose: built as spending (Marlowe applies inputs by spending the contract UTxO); the
  role-payout withdrawals (rewarding) and the role-token mint (minting) are recorded gaps
  (`.abas:8, :50-57`; LIMITATIONS adabasic ¶7) — the multi-purpose handling the W6 instruction
  requires, honestly recorded.
- No silent simplification: every inexpressible leg (role-token authorization, stage/state
  discrimination, fences, all value movements, redeemer payload binding, merkleization wrapper)
  has a LIMITATIONS entry; the net acceptance relation sentence required by ABA-22 is present
  in-artifact (".abas:120-135: strictly stronger — it accepts nothing") and in LIMITATIONS ¶1.
- Semantics reading: the strict-fence reading (`Ctx.ValidityStart < fence`) is the correct
  necessary condition under the pinned semantics (`timeout <= startTime` reduces to the
  continuation, Semantics.hs:620-630, verified in check 3), with the full-interval limitation
  separately recorded (ABA-20).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned: `CONTRACT Family…`/`TARGET PlutusV3`/`END CONTRACT`
(fixture :1-2, :15 — the undotted locked spelling); `VALIDATOR <Name>` + indented
`SPENDING CONTEXT Ctx` (fixture :5-6); `SELECT CASE REDEEMER` / `CASE <PascalCase>` /
`CASE ELSE` / `REJECT "…"` / `END SELECT` (LD-A4 supplemental form, style guide ABA-12, quoted
verbatim there; CU-017/CU-142 accepted precedent); explicit termination on every path by
`REJECT` (ABA-05, ABA-22 rung b; CU-017 DO); apostrophe comments only (ABA-02/ABA-18). No
`USES`/`DIM` — optional per ABA-01's `USES`* and the CU-142 precedent, with the no-schema
justification documented (`.abas:59-67`). No invented syntax, no pre-lock forms (no `WITH`,
`MATCH`, `TRANSACTION_*`, `FOR EACH`, `CONST`, `TYPE`, no `_` continuation), no cross-language
leakage. The route's rejection at `:138:1` is the A6 baseline rejection of the sanctioned
locked `TARGET PlutusV3` spelling, not a defect.

## Class 3 — Idiomaticity (quality): PASS

Naming per ABA-17 (`FamilyMarloweGuaranteedCouponBond`, `GuaranteedCouponBond`, `Ctx`,
PascalCase case labels `Guarantee/Fund/Coupon/Repay`); layout per ABA-18 (one statement per
line, four-space indent per level — identical to CU-017/CU-169); rationale comments in the
fixture's style; `REJECT` messages quoted and per-leg (ABA-06, CU-017 ladder); header block in
the campaign-wide lowercase-key convention (`unit-id:`/`corpus-row:`/… `reviewer: queued`)
matching accepted precedent CU-017/CU-142 byte-for-byte in key set. The header key set differs
from ABA-02's illustrative PascalCase sketch, but the lowercase form is the convention of every
accepted artifact in the campaign (CU-017 pilot through CU-142 W4) — consistent convention, no
deviation.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited: hashes (check 1), provenance fields
(class 5), all Semantics/Types anchors (checks 3-4), golden-reference citation (check 5),
ValidityStart-literal claim (check 7), layout claims (check 9), fail-closed posture and net
relation (class 1), parse-gate record (check 8). No overstated fidelity, no missing limitation,
no fabricated verification data found. The artifact under-claims rather than over-claims
throughout (e.g. it spells out exactly what the source accepts that the artifact does not).

## Class 5 — License/provenance (blocking): PASS

Artifact header `.abas:1-12` carries unit-id, corpus-row CC-0175, source-repo
`marlowe-lang/marlowe-cardano`, pin `99f432d8ef9dbd1b52b7fa089254de15913b490f`, source-path,
source-sha256 (verified equal to the pinned file's actual digest), license Apache-2.0
(permissive; A8 clean), base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-30,
lane `w6-cu-0175-adabasic` (wave-prefixed unit-slug form matching the accepted W4 precedent
`w4-cu-0142-adabasic`), reviewer `queued` — correct for a round-1 artifact not yet through an
earlier review (ABA-24(1)). SOURCE.md carries the same fields.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the adabasic command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; I reproduced the run myself
(check 8) with identical path:line:col, code, and outcome. Recorded and reproduced — A5/A6
satisfied.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is sanctioned by the
locked fixture, the Phase 8 authority (LD-A3/LD-A4 spellings), and the style guide —
enumerated in class 2; (b) the parse failure is reproduced by me and logged in VERIFICATION.md.
The artifact is `accepted-pending-route` material; verdict ACCEPT per the ask's verdict law.

## Non-blocking observations (no action required)

- `.abas:21` cites the repayment Prepare as `:299-313`; the operation body ends at yaml :312
  (:313 is blank). Citation slack of one blank line; all fence/amount/party anchors are exact.
- VERIFICATION.md's adabasic diagnostic is width-truncated at `[ABAS-E2101] T`; my reproduction
  gives the full sentence `TARGET requires a dotted target name`. Same location and code — the
  truncation is the recording convention (the cabol entry above it is truncated likewise).
- The two coupon stages cannot be distinguished by redeemer content (identical IDeposit); the
  artifact handles this correctly by class, and the artifact's stage fence documentation carries
  the distinction. This is a surface limitation, not an artifact defect.

## What I did NOT check

- The lane's claim of which commands it ran in its own authoring session (LIMITATIONS "Checks
  run this ask") — I verified the artifacts of those claims (hashes, anchors, layout), not the
  lane's execution history.
- SOURCE.md's "(5/5 provenance_ok)" lane census and the per-lane "Provenance verified by lane:
  yes" entries for the four sibling languages — out of scope for this adabasic review; the
  shared provenance facts themselves are hash-verified (check 1).
- The cabol/pascard/karda/cardalog sections of LIMITATIONS.md and VERIFICATION.md and the
  sibling artifacts in the unit directory — each is reviewed by its own reviewer; only their
  shared provenance fields were audited here.
- The Phase 8 HTML authority file and `phase8-action-ledger.json` were not re-read directly;
  the LD-A3/LD-A4/FAM-1/FAM-2 actions were taken as quoted verbatim in the style guide
  (`sections/adabasic.md`), whose fixture-hash integrity I did verify (check 10).
- No dune/make builds were run (per the ask); the parse used the prebuilt
  `_build/install/default/bin/adabasic` directly, which existed and executed.
- FC00-FC07 examples other than FC05 `port.abas` were not individually re-read; the style
  guide's verbatim quotations of them were relied on for idiom comparison.

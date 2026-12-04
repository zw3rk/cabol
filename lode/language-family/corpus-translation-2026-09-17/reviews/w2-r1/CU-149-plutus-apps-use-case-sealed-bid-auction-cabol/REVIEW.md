# REVIEW — CU-149-plutus-apps-use-case-sealed-bid-auction x cabol (W2 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's disclosed WS-level `USAGE INTEGER`
composition; the rejection is reproduced and logged — §6, and every form the
artifact uses is authority-sanctioned — §2). Remaining notes are non-blocking
observations (O-1..O-4); none consumes a revise round.

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider),
fresh context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md). Review date 2026-09-22 (review metadata convention);
campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not
the author lane (lane `w2-cu-0149-cabol`); no translator self-report was
requested, reconstructed, or consulted (bias control, plan §9) — the unit
companions were audited as claims, never credited as proof.

Artifact reviewed (pinned bytes, sha256
`10951a506f739a5c8c39f585be7aa04280241f32fd386d97d966b085ead78bb0` — re-computed
this session, matches the review ask's pin):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.cabol`
(517 lines; artifact line cites below are to this file).

Source of record: `plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs` @
IntersectMBO/plutus-apps `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, sha256
`db7c36638b779eafee5f79f582670ba1c2dbb327fa9c973344f2efa055b71319` —
**re-computed this session and matching the corpus pin**; read in full (311
lines). Library files at the same pin read in full or at the cited spans:
`plutus-contract/src/Plutus/Contract/StateMachine/OnChain.hs` (142 lines, full),
`plutus-contract/src/Plutus/Contract/StateMachine/ThreadToken.hs`
(`checkThreadToken` :98-101), `plutus-tx-constraints/src/Ledger/Tx/Constraints/OnChain/V2.hs`
(153 lines, full), `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs`
(111 lines, full).

---

## Class 1 — Fidelity (blocking): **PASS**

The on-chain subject is the StateMachine spending validator
(`auctionTransition` source :168-240 wrapped by `SM.mkValidator` :250-252 via
`auctionStateMachine` :242-248; framework `mkValidator` at OnChain.hs:114-141,
read in full). `DatumType = AuctionState` / `RedeemerType = AuctionInput`
(OnChain.hs:98-100) — the artifact's datum/redeemer modeling is the source's.
Every policy-bearing element is either translated decision-exactly or recorded
in LIMITATIONS.md with the keyed fail-closed posture (CBL-28(b)):

| Source element (SealedBidAuction.hs / library) | Artifact | Verdict |
|---|---|---|
| Constr layout: `AuctionState` Ongoing/AwaitingPayout/Finished (:117-124), `SealedBid` Constr 0 [digest, bidder] (:93-101), `RevealedBid` Constr 0 [bid, bidder] (:106-114), `AuctionInput` PlaceBid/RevealBid/Payout (:131-138), all `unstableMakeIsData` declaration order | banner :31-43; dispatch :284-328, :347-375, :390-421, :458-492 | verified against source declaration order (field order `sealedBid` then `sealedBidBidder` :94-97; `revealedBid` then `revealedBidBidder` :107-110) |
| PlaceBid fence `mustValidateInTimeRange (Interval.lessThan (apEndTime - 1))` (:180); `lessThan s = ValidityInterval Nothing (Just s)` (ValidityInterval.hs:78-82, read); L3 = `toPlutusInterval i `contains` txInfoValidRange` (V2.hs:82-84, read) | :349-353 `CALL "tx-valid-to"`, `COMPUTE WS-BID-FENCE = WS-BID-END - 1`, reject iff `WS-VALID-TO IS NOT LESS THAN WS-BID-FENCE` | exact — the probe returns the closure-adjusted effective upper endpoint (closed u → u, open u → u−1 ms; `transform_v3_helpers.ml:2099-2127` read: "TX-VALID-TO the last POSIX millisecond it can contain … −1 when the bound is STRICT"), so containment in (-∞, t) ⇔ eff < t with t = apEndTime−1; PosInf upper errors the probe (:2114-2118) where containment also fails — banner :109-115 accurate |
| PlaceBid bidder-once guard `sealedBidBidder bid `notElem` map sealedBidBidder bids` (:179) | fail-closed :370-371 after the full prefix | recorded (LIMITATIONS cabol :29; banner :142-144); no list iteration/length intrinsic exists (CBL-25) |
| PlaceBid continuation `Ongoing (bid:bids)`, `stateValue = oldStateValue` (:182-186) via S5 `mustPayToTheScriptWithInlineDatum newData valueWithToken` (OnChain.hs:132-139) → La `valuePaidTo ≥` + inline-datum equality (V2.hs:109-125, read) | lovelace :354-363 (`WS-OUT-LOVELACE >= WS-IN-LOVELACE`); asset retention :364-369 (`>= WS-ASSET-QTY`); datum equality inexpressible → keyed reject :370-371 | value legs exact at disclosed granularity (probe-scope strengthening and single-asset narrowing recorded, LIMITATIONS :33-34; banner :128-132); datum leg recorded (LIMITATIONS :30; banner :136-141) |
| First reveal fence `Interval.interval apEndTime apPayoutTime` (:192) = [closed end, open payout) (ValidityInterval.hs:66-70, :98-110, read) | :392-393 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER WS-BID-END` (LOCK:50-51 form; CBL-27 inclusive-bottom spelling) + :394-397 `tx-valid-to` reject iff `NOT LESS THAN WS-PAYOUT-TIME` | exact — bottom inclusive (CBL-18/CBL-27 pinned reading), top: containment in open-at-p ⇔ eff < p |
| First reveal guard `sealBid bid `elem` bids` (:191) — `sealBid = SealedBid (hashInteger revealedBid)`, `hashInteger = sha2_256 . packInteger` (:152-154, :160-162), `packInteger` sign-byte little-endian (:145-150) | fail-closed :416-417 (`"SEAL VERIFICATION NOT EXPRESSIBLE"`) after the prefix | recorded (LIMITATIONS :28; banner :145-153); verified no integer-packing builtin exists in the LD-C4 registry (`src/cps/transform.ml:3514-3582` read — `sha256` hashes bytestrings, FC06:48) |
| First reveal continuation `AwaitingPayout bid (filter (/= sealBid bid) bids)`, `stateValue = old <> valueOfBid bid` (:196-197), `valueOfBid = lovelaceValueOf . revealedBid` (:164-166) | :398-409 `WS-EXPECT = WS-IN-LOVELACE + WS-REVEALED-BID`, `WS-OUT-LOVELACE >= WS-EXPECT`; asset :410-415; datum leg keyed :416-417 | lovelace relock exact at disclosed granularity; filter/datum legs recorded (LIMITATIONS :28, :30) |
| No-bid payout `(Ongoing _, Payout)` (:202-210): `Interval.from apPayoutTime` (bottom-only inclusive, ValidityInterval.hs:72-76) + `mustPayToAddress apOwner apAsset` (:204); newState Finished/mempty → S3 vacuous, S4 checks constraints, no continuation leg (OnChain.hs:129-131) | :433-434 `IS AT OR AFTER WS-PAYOUT-TIME`; :435-440 `value-paid-to-pubkey(WS-OWNER-PKH, WS-ASSET-POL, WS-ASSET-NAME) >= WS-ASSET-QTY`; arm then accepts | decision-exact leg for leg within the two disclosed narrowings (Address→pkh, Value→single asset; LIMITATIONS :31-33; CU-017/CU-135 conventions); La is `valuePaidTo ≥ required` sum-over-outputs (V2.hs:123-124), matching the probe's total; no S3 leg added — correctly, it is vacuous in source |
| Outbid reveal guard `revealedBid bid > revealedBid highestBid && sealBid bid `elem` sealedBids` (:215-216) | :460-464 `IF WS-REVEALED-BID IS NOT GREATER THAN WS-HIGHEST-BID → REJECT`; seal leg keyed fail-closed :487-488 | strict-exceed exact; seal recorded |
| Outbid fence `Interval.lessThan (1 + apPayoutTime)` (:217) | :465-468 `tx-valid-to`, reject iff `IS GREATER THAN WS-PAYOUT-TIME` | exact — containment in (-∞, p+1) ⇔ eff ≤ p (banner :123-126 accurate) |
| Outbid refund `mustPayToAddress (revealedBidBidder highestBid) (valueOfBid highestBid)` (:219) — runtime Address | keyed fail-closed :487-488 | recorded (LIMITATIONS :31; banner :154-156); `value-paid-to-pubkey` takes a pkh (`transform.ml:2734-2753` read), opaque Address binds cannot feed it |
| Outbid continuation value `noAdaValue old <> toValue (fromValue old − lovelace highest) <> valueOfBid bid` (:223) | :475-480 `WS-EXPECT = WS-IN-LOVELACE − WS-HIGHEST-BID + WS-REVEALED-BID`; asset :481-486 | lovelace arithmetic exact; non-ADA = the auctioned asset under the disclosed narrowing |
| Winning payout (:228-237): `Interval.from apPayoutTime` + `mustPayToAddress apOwner (valueOfBid highestBid)` (:230) + `mustPayToAddress (revealedBidBidder highestBid) apAsset` (:231) | :505-506 fence; :507-512 owner lovelace leg `value-paid-to-pubkey(WS-OWNER-PKH, "", "") >= WS-HIGHEST-BID` (ADA operands `x""`, CU-040 idiom); :513-514 asset delivery keyed fail-closed | fence + owner leg exact within narrowings; winner leg recorded (LIMITATIONS :31; banner :157-159) |
| S6 undefined transitions (`_ -> Nothing` :240; OnChain.hs:140) incl. (AwaitingPayout, PlaceBid) and (Finished, _) | WHEN OTHER rejects at all dispatch levels (:295-297, :313-315, :317-319, :326-327, :372-374, :418-420, :489-491); (AwaitingPayout, PlaceBid) rejected :306-308; Finished rejects all :321-325 | exact |
| Datum-required (typed validator decodes the spending datum before policy) | :283/330-331 `IF AUCTION-STATE IS NOT OMITTED … ELSE REJECT "SPENDING DATUM IS REQUIRED"` (LOCK:47/54 idiom) | exact |
| S2 thread-token gate: `SM.mkStateMachine Nothing …` (:245) → `checkThreadToken Nothing _ _ _ = True` (ThreadToken.hs:98-99, read); hidden-token adjustment `threadTokenValueInner Nothing = mempty` (OnChain.hs:75, :125) | no token legs — correctly none added | banner :48-54 accurate; verified at the pin |
| S1 `smCheck`: `mkStateMachine` default `\_ _ _ -> True` (OnChain.hs:94) | vacuous — none added | banner :57-58 accurate |
| No signature checks anywhere in the source (:175-240: only `mustValidateInTimeRange`/`mustPayToAddress`) | no `VALIDATE SIGNATURE` leg | correct non-addition (LIMITATIONS :36; banner :75-79) |
| Validator parameters `AuctionParams` (:80-88) baked per instance by `mkTypedValidatorParam` (:256-261) | WS deployment placeholders (CBL-30(3)) with disclosed as-shipped skew (:203-210; banner :81-102) | recorded deviation, not silent (LIMITATIONS :32) |
| Initial state `Ongoing []` + value `apAsset` (:127-128, :287) | banner :73-74 (context; initial-state seeding is off-chain `runInitialise`) | accurate |
| Off-chain surface: `startAuction/bid/reveal/payout` (:283-302), `sellerContract/bidderContract` (:305-310), `SecretArgument`/`hashSecretInteger`/`escape_sha2_256` (:66, :156-158, :290-293), brute-force disclaimer (:53-64) | not translated; disclosed | correct scope call — Contract-monad host code and a documentation note, no on-chain legs (banner :189-194; LIMITATIONS :35) |
| Purpose: spending — the module's only on-chain subject; no minting policy in this file | banner :8 `* purpose: spending`; `SPENDING-INFO USAGE DATA TAG 1` :264 | preserved (A9); not dual-purpose |

Net acceptance relation as stated (banner :161-173; LIMITATIONS cabol :32) is
**true**: with deployment constants substituted, the no-bid payout arm is
decision-exact leg for leg within the disclosed narrowings (fence + seller
asset payment; neither weaker nor stronger), and the other four arms run their
full expressible prefixes decision-exactly then reject keyed to the recorded
gaps (strictly stronger — they accept nothing the source accepts or rejects).
As shipped (zero/SPACES placeholders) the no-bid payout arm admits any
transaction — `IS AT OR AFTER 0` passes any finite start, `value-paid-to-pubkey`
on a SPACES pkh reads 0 ≥ `WS-ASSET-QTY = 0` — while the exclusive-top fences
(`WS-BID-END − 1 = −1`, `WS-PAYOUT-TIME = 0`) reject all finite ends on the
other arms. Both directions of the as-shipped skew are disclosed (banner
:95-102, :169-171; LIMITATIONS :32).

## Class 2 — Surface legality (blocking): **PASS**

Every form traced to an authority (LOCK = `test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 re-verified `e04afa5e…`; FC05/FC06; style guide CBL rules; Phase 8
LD-C3/LD-C4; grammar spec as floor):

| Form (artifact line) | Authority |
|---|---|
| Header A1 block as col-7 `*` banner + `CONTRACT-ID`/`AUTHOR`/`DATE-WRITTEN` (:1-16) | CBL-03, CBL-30(1)(2); FC01:1-9 |
| Four divisions fixed order, `END CONTRACT` (:13, :196, :200, :274, :516) | CBL-01 |
| No `SCRIPT-PURPOSE.` with the tagged LINKAGE; purpose in banner + `TAG 1` (:8, :264) | CBL-04 / Phase 8 LD-C3 (unconditional) |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:198) | CBL-05 |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / positional `FILLER USAGE DATA. *>` (:242-259) | LOCK:10-18, CBL-09; TxInfo V3 16-field order kept (7 FILLER + TIME-RANGE + 8 FILLER, signatories FILLER-marked unused) |
| `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:251) | LOCK:19, CBL-18 |
| `02 REDEEMER USAGE DATA.` (:262) | LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER` (:264-267) | LOCK:33-37 |
| `03 AUCTION-STATE USAGE DATA OPTIONAL.` without TAG (sum payload; :272) | LOCK:40 (OPTIONAL) + CU-135:218 (accepted no-TAG sum spelling; comment :268-271 cites CU-017/CU-135) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:274) | LOCK:45, CBL-06 |
| `IF … IS NOT OMITTED … ELSE REJECT` (:283-332) | LOCK:47-55 |
| `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` (:284-328, :347-375, :390-421, :458-492) | FC05:68-88, CBL-15; WHEN OTHER everywhere (CBL-14) |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER …` (:392-393, :433-434, :505-506) | LOCK:50-51, CBL-18/CBL-27 inclusive spelling |
| `CALL "tx-valid-to" RETURNING`, `CALL "sum-input-value-at-script" / "sum-output-value-at-script" / "value-paid-to-pubkey" USING … RETURNING` (:349-512) | Phase 8 LD-C4 canonical registry — all four spellings are in the one registry (`src/cps/transform.ml:3570-3582`, read); accepted-sibling usage CU-089:164, CU-123:257-371, CU-135:277-358, CU-138:259-320, CU-205:176-199 |
| `COMPUTE <id> = <arith>` (:350, :404-405, :475-476) | GRAMMAR §5:143; CU-135 accepted usage |
| `PERFORM <paragraph>` sub-checks (:290-312) | CBL-16, FC03:63 |
| `REJECT BECAUSE "…"` with a distinct literal per branch; `ACCEPT` last (:329) | CBL-07; FC04:53/62/68 |
| `PIC X(28) VALUE SPACES` placeholders; `PIC S9(18) USAGE COMP-5 VALUE 0`; `PIC X(1) VALUE x""` ADA operands (:203-215) | CBL-30(3) (CU-084 spelling), CBL-22, CU-040:157-158 (accepted) |
| Col-7 `*` comments / `*>` tails; numbered policy steps | CBL-23 |
| Single self-contained file; no COPY/import/embedded UPLC/host code | CBL-24, A7 |

Flagged compositions (banner :175-187, LIMITATIONS :40) checked individually:
EVALUATE MATCHING on a WS bind target and three-deep nesting (CU-006/CU-135
precedent, accepted); WS-level `USAGE INTEGER`/`USAGE DATA` bind targets
(CU-135:179-184 accepted, same first-rejection point — see §6); mixed
`USAGE INTEGER`/`COMP-5` arithmetic (CU-135 accepted); bind-name reuse across
arms (disclosed); opaque USAGE DATA binds (CBL-25 discipline). The one
under-arity bind — `WHEN CONSTR 1 (WS-STATE-PAYLOAD)` :299 binding 1 of
AwaitingPayout's 2 fields — is positionally defined by the lowering
(`transform.ml:3944-3972`: the walk binds `PHeadList` per listed bind and
stops when the bind list ends; no arity check) and has accepted non-exact-bind
precedent (CU-135:250 binds a payload for 0-field Finished); the dropped field
is the opaque sealed-bid list feeding only keyed fail-closed legs. No invented
syntax, no cross-language leakage.

## Class 3 — Idiomaticity (quality): **PASS**

Reads like the canonical set: verb-noun paragraphs (`VALIDATE-AUCTION`,
`VALIDATE-PLACE-BID`, …; CBL-20), `WS-` scratch prefix (CBL-21), PIC
conventions per CBL-22 (pkh `X(28)`, digest/tx-id `X(32)`, times/amounts
`S9(18) COMP-5`), COBOL word relationals (`IS NOT LESS THAN`, `IS NOT GREATER
THAN`, `IS AT OR AFTER`; CBL-13), WHEN OTHER on every EVALUATE (CBL-14),
distinct REJECT reason literals per branch (CBL-07), FC05-style banner datum
documentation with source line cites (:18-194), numbered per-arm policy steps
(:336-345, :379-388, :425-431, :444-456, :496-503; CBL-23), Area A/B column
discipline (spot-checked :13-16, :274-275, :334). No non-idiomatic-but-legal
construct beyond the disclosed flagged compositions, which the campaign's
mechanism handles (and the CU-135 sibling was accepted with the same set).

## Class 4 — Honesty (blocking): **PASS**

Every testable companion claim was audited against reality:

- SOURCE.md: row CC-0149, repo, pin, path, **sha256 re-computed and matching**,
  license Apache-2.0 (pinned repo `LICENSE` reads "Apache License / Version 2.0"),
  base commit, purpose spending — all correct. "Provenance verified by lane: yes"
  consistent with my independent verification.
- Banner library cites all verified at the pin: ValidityInterval half-open
  (:53-55), `interval` closed-bottom/open-top (:66-70 + :98-110), `from`
  (:72-76), `lessThan` (:78-82); V2.hs L3 containment (:82-84) and La
  `valuePaidTo ≥` (:109-125); OnChain.mkValidator :114-141 with S1 vacuous
  (:94), S2 (:121), findOwnInput (:118), token-hiding (:125), S3/S4 (:129-131),
  S5 incl. `mustPayToTheScriptWithInlineDatum` (:132-139, :137), S6 (:140);
  ThreadToken `checkThreadToken Nothing = True` (:99).
- Banner probe-semantics claims verified against `transform_v3_helpers.ml:2099-2127`
  (closure adjustment; PosInf/NegInf error).
- LIMITATIONS cabol :37 col-72 claim measured: header lines 5/6/12 are 78/87/76
  chars — accurate.
- As-shipped placeholder behavior (admits-any payout arm, reject-all elsewhere)
  re-derived independently — disclosed accurately, not hidden.
- No overstated fidelity: the one fully-accepting arm is exactly the arm whose
  legs are complete; every keyed fail-closed leg names the source line it is
  keyed to (:179, :191, :216, :219, :231; OnChain.hs:137).
- Lane uncertainties (LIMITATIONS :40) are honest disclosures; each was checked
  (constructor-tag order — verified against declaration order; S2 vacuity —
  verified; PosInf probe-error reading — verified).

No fabricated, overstated, or missing material found.

## Class 5 — License/provenance (blocking): **PASS**

Header carries all A1 fields (:1-12): unit-id, corpus-row CC-0149, source-repo,
source-commit (pin), source-path, source-sha256 (verified), license Apache-2.0
(verified in the pinned repo), purpose spending, base-commit
`2c2700dcc…` (matches campaign pin), date 2026-09-24, lane `w2-cu-0149-cabol`
(CBL-30(2) unit-based form), reviewer `queued (a senior review is pending; you
never self-accept)` — the annotated-queued form matching the accepted CU-135
sibling's `queued (a senior review is pending)`; not self-filled with a
reviewer id (CBL-30(1)). `CONTRACT-ID. CU-149-SEALED-BID-AUCTION` traces to the
unit (CBL-20). License hygiene clean (A8; Apache-2.0, no GPL/AGPL decision
needed).

## Class 6 — Parse evidence (blocking): **PASS**

VERIFICATION.md (cabol section) records: command `dune exec cabol -- parse
<artifact>` (executed via `_build/install/default/bin/cabol`), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic at
`…cabol:231:45` on `05 WS-HIGHEST-BID     USAGE INTEGER.`

**Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.cabol
…cabol:231:45: …cabol:231:45: Syntax error
 231 |           05 WS-HIGHEST-BID     USAGE INTEGER.
     |                                             ^
Error: Unexpected token or missing punctuation
…
EXIT: 1
```

Exit code, line:column, and source line match the recorded diagnostic exactly
(the VERIFICATION entry is a truncated prefix of the same output). The
rejection is at the disclosed WS-level `USAGE INTEGER` composition — the same
first-rejection point as the accepted CU-135 sibling (`:180:45`, same line
content) — i.e., the expected pre-lock route behavior on a locked-surface
artifact (style-guide A6 caveat: LOCK itself exits 1 at `10:36` on this route).

## A6 determination: **confirmed (true)**

(a) Every locked-surface form the artifact uses is authority-sanctioned (§2
table; flagged compositions individually grounded); (b) the parse failure is
reproduced and logged (§6). Per rubric §5 the artifact must not be weakened to
satisfy the pre-lock route; recommended state **accepted-pending-route**.

## Non-blocking observations (no revise round consumed)

- **O-1** — `WHEN CONSTR 1 (WS-STATE-PAYLOAD)` :299 binds 1 of AwaitingPayout's
  2 fields. Positionally defined (`transform.ml:3944-3972`), fidelity-neutral
  (dropped field feeds only keyed fail-closed legs), flagged by the lane, and
  non-exact binds have accepted precedent (CU-135:250). A future tidy could
  spell the skip explicitly if a skip-binder spelling is standardized.
- **O-2** — The LIMITATIONS cabol section conveys the net acceptance relation
  in substance (:32 per-arm, as-shipped and as-substituted) and the banner
  carries the formal CBL-28 sentence (:161-173), but the cabol section lacks
  the literal "Net acceptance relation:" sentence the other four languages'
  sections carry and CBL-28 asks every LIMITATIONS language section to state.
  No leg's direction is left implicit and nothing is misstated, so this is a
  form-of-words nit, not a missing limitation; the controller could backfill
  the sentence without a revise round.
- **O-3** — Banner :99-102 "Every other arm ends at its keyed reject regardless
  of the placeholders" is loose: with zero placeholders the exclusive-top
  fences reject before the keyed legs are reached. The same sentence cluster
  discloses exactly that ("the exclusive-top fences reject all finite validity
  ends"), and the net outcome (rejection) is correctly stated, so the record
  as a whole is accurate.
- **O-4** — Artifact header date 2026-09-24 (lane authoring; matches CU-135's)
  vs SOURCE.md "Translation date: 2026-09-26" (controller assembly/gate). Both
  in-window; the A1 header field is present and consistent. Recorded for
  completeness only.

## Checks run (this session)

- `shasum -a 256` artifact → `10951a50…78bb0` (matches ask pin); corpus source
  → `db7c3663…1319` (matches corpus pin); LOCK → `e04afa5e…` (matches style-guide
  pin); Phase 8 HTML → `454ed2ab…f9bf4` (matches style-guide pin).
- Read in full: the artifact; SOURCE.md/LIMITATIONS.md/VERIFICATION.md;
  SealedBidAuction.hs (311 lines); StateMachine/OnChain.hs; OnChain/V2.hs;
  ValidityInterval.hs; LOCK; sections/cabol.md; REVIEW-RUBRIC.md; FC05
  ref.cabol. Read at cited spans: ThreadToken.hs :56-101;
  `src/cps/transform.ml` :2690-2753, :3190-3411, :3514-3582, :3890-3989;
  `src/cps/transform_v3_helpers.ml` :2099-2143; Phase 8 LD-C3/LD-C4 text;
  CU-135 cabol artifact/LIMITATIONS/VERIFICATION + its w2-r1 REVIEW.md
  (precedent: ACCEPT, a6_confirmed true, same probes, same WS-level
  USAGE INTEGER first-rejection).
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at
  231:45 (reproduces VERIFICATION.md; §6 above).
- `awk` line-length measurement of artifact header lines 1-13 (col-72 claim).
- grep sweeps: CALL spellings across docs/src/canonical/corpus trees (registry
  membership and sibling usage); WHEN CONSTR across all corpus cabol artifacts.

## Not checked / out of scope

- No compile past parse (the route rejects at parse; no build run, per ask —
  and `dune build`/`make` prohibited).
- No execution/emulation of the source or the artifact (corpus code is
  read-only; no UPLC cost measurement — `pluc` deferred project-wide).
- The sibling .abas/.clog/.karda/.pascard artifacts in the unit directory were
  not reviewed (this dossier covers the cabol cell only); their LIMITATIONS
  sections were read only as context for unit-level consistency.
- Post-lock route acceptance of the flagged compositions (WS-level
  `USAGE INTEGER`, three-deep EVALUATE MATCHING nesting, under-arity bind) is
  the wave integration gate's territory, not this review's.

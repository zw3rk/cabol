# Senior review (W2 round 1) — CU-135-plutus-apps-use-case-auction × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The pre-lock route rejects the artifact at the campaign base
commit (`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection), so the
controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. The artifact is a fail-closed (constant `0b`) spending
validator for the plutus-apps Auction state machine whose entire policy
obligation set — Bid/Payout redeemer dispatch, the redeemer-carried
`newBid`/`newBidder`, the `(ThreadToken, AuctionParams)` parameter record, the
bid fence's finite upper bound, and every output/value/state-accounting leg —
is inexpressible on the locked Karda surface; every leg is recorded with
source-line citations in the artifact's own comments and in `LIMITATIONS.md`,
each of which I re-verified against a full read of the pinned, hash-verified
source. One non-blocking analytical imprecision (§8 O1) is recorded for the
controller; it requires no artifact line change.

Reviewer identity: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider),
fresh context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md); campaign metadata date 2026-09-22; review executed
2026-09-26; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W2 review round 1 (campaign plan T-21). Reviewer is not the author lane; the
translator's self-report was never consulted (bias control, plan §9).

## 1. Provenance and hash verification (class 5 — PASS)

Artifact header (`CU-135-plutus-apps-use-case-auction.karda:1-12`) vs
independent verification:

| Field | Header value | Verified |
|---|---|---|
| unit-id | CU-135-plutus-apps-use-case-auction | ✓ matches ask |
| corpus-row | CC-0135 | ✓ matches ask (category Auction) |
| source-repo | IntersectMBO/plutus-apps | ✓ |
| source-commit | dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a | ✓ |
| source-path | plutus-use-cases/src/Plutus/Contracts/Auction.hs | ✓ file exists at that path in the pinned tree |
| source-sha256 | 3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae | ✓ my `shasum -a 256` on the local pinned file reproduces it byte-identical |
| license | Apache-2.0 | ✓ `LICENSE` at the pinned commit root reads "Apache License / Version 2.0, January 2004" |
| purpose | spending | ✓ see §2 P1 |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ matches ask |
| date | 2026-09-24 | ✓ authoring date; see §8 O2 for the SOURCE.md date pattern |
| lane | w2-cu-0135-karda | ✓ unit-based convention (KRD-19(2)) |
| reviewer | `queued (a senior review is pending; you never self-accept)` | ✓ correct for a round-1 artifact (KRD-19(1); ask's verdict law) |

Artifact sha256 `050f24f79e7c9d228b38e61f3333dcee094b6504cfb7f516af24c776d80853f9`
reproduced by my own `shasum -a 256` run, byte-identical to the ask's pin.
A1 header block complete; A8 license hygiene clean (Apache-2.0, no GPL/AGPL).

## 2. Fidelity (class 1 — PASS)

I read the pinned source `Auction.hs` in full (373 lines) and traced every
policy-bearing element:

- **P1 — subject selection.** The artifact (:14-20) names the on-chain subject
  as the state-machine spending validator: `auctionTransition` (:123-154 ✓;
  signature :123-127, body :128-154), `auctionStateMachine` (:158-163 ✓),
  `mkValidator`/`typedValidator` (:165-177 ✓). Verified: the file's only
  on-chain artifact is the V2 state-machine spending validator
  (`V2.mkTypedValidatorParam`, :171-176; `SM.mkValidator`, :167). No minting
  policy is declared in this file — the thread token's one-shot mint lives in
  the `Plutus.Contract.StateMachine` library (`SM.getThreadToken` is called at
  :220 in off-chain seller code). Purpose `spending` is correct; no purpose
  swap (A9).
- **P2 — parameters.** `(ThreadToken, AuctionParams)` at :158/:166 ✓;
  `apOwner` "where the proceeds of the auction will be sent" (:59 ✓),
  `apAsset` (:60 ✓), `apEndTime` (:61 ✓); thread-token threading
  `SM.mkStateMachine (Just threadToken)` (:160 ✓).
- **P3 — datum/redeemer.** `AuctionState = Ongoing HighestBid | Finished
  HighestBid` (:80-82 ✓); `HighestBid{highestBid :: Ada.Ada, highestBidder ::
  Address}` (:69-73 ✓); `AuctionInput = Bid{newBid, newBidder} | Payout`
  (:111-113 ✓); initial state `highestBid = 0`, seller as highest bidder
  (:105-106 ✓), initialised off-chain via `SM.runInitialise` (:229 ✓).
- **P4 — Bid transition.** Guard `newBid > highestBid` (:131 ✓); refund
  conditional `highestBid == 0` suppresses the payback, else
  `mustPayToAddress highestBidder (Ada.toValue highestBid)` (:132-133 ✓);
  time fence `mustValidateInTimeRange (Interval.lessThan $ 1 + apEndTime)`
  (:134 ✓); new state value `noAdaValue old <> toValue (fromValue old -
  highestBid) <> toValue newBid` — drops the standing Ada bid, adds the new
  bid, keeps non-Ada assets (:135-141 ✓).
- **P5 — Payout transition.** Fence `mustValidateInTimeRange (Interval.from
  apEndTime)` (:146 ✓); owner paid the highest bid (:147 ✓); highest bidder
  paid `apAsset` (:148 ✓); new state `Finished h` with `stateValue = mempty`
  (:149 ✓).
- **P6 — catch-all and finality.** `_ -> Nothing` disallows every other
  combination (:152-154 ✓); `isFinal Finished{} = True` (:162-163 ✓).
- **P7 — no signature anywhere.** `auctionTransition` (:128-154) contains only
  `mustPayToAddress`/`mustValidateInTimeRange` constraints — no `mustSignBy`.
  The artifact's "the source requires no signature on either path — owner and
  bidder are payees only" (:88-90) is exact.
- **P8 — off-chain exclusions.** Seller/buyer clients (`auctionSeller`
  :218-238, `currentState` :242-253, `waitForChange` :277-320, `handleEvent`
  :322-349, `auctionBuyer` :351-368 — all line cites verified) are Contract-
  monad host code; `machineClient` (:181-188), schemas (:190-191), log/error
  types (:193-215), `covIdx` (:370-371) are likewise off-chain assembly. The
  artifact's positive claim "the file's only on-chain subject is the state
  machine spending validator" (:15-17) is accurate and complete; nothing
  on-chain was dropped.

Every inexpressible leg is recorded, not silenced: redeemer dispatch
(KRD-15(4)/(6)), the bid fence's finite upper bound (KRD-15(5)-(6)), the
payout fence's carrierless deadline (KRD-16, KRD-19(3)), the parameter record
(KRD-19(3), not relocated for the same reason accepted CU-123 :81-88 gives),
refund/owner/asset payout legs (KRD-15(5)), state-value Ada accounting
(:138-140; KRD-15(5)), the `newBid > highestBid` guard (both sides
carrierless), thread-token uniqueness (KRD-15(6)), and the two-constructor
datum sum (module-owned, the accepted CU-040 Status precedent). The net
acceptance relation is stated and true: constant `0b` rejects every
transaction — strictly stronger than the source; "it accepts nothing the
source accepts and nothing it rejects" (:92-94). Fail-closed is the correct
KRD-17(b) posture here: no redeemer reaches the locked policy, so any
accepting body would admit source-rejected spends under the other redeemer
with none of that path's state checks verified — the same reasoning accepted
for CU-123 karda (w2-r1) and CU-040 karda (w1-r1).

## 3. Surface legality (class 2 — PASS)

The complete non-comment surface (`grep -vE '^\s*/'`):

```
imports:`PlutusV3`AuctionStateV1;
auctionLogic:{[tx;datum]
  0b
 };
compiledValidator:PlutusV3.spendingValidator[
  AuctionStateV1.AuctionState;
  auctionLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

Every form is authority-sanctioned:

- slash comments, one `/` per line at line start or after whitespace — KRD-02,
  fixture:1, authority (PHASE8) q slash-comment rules; no percent comments.
- `imports:`PlutusV3`AuctionStateV1;` — fixture:2 shape (KRD-03(1), KRD-14).
- named pure lambda `{[tx;datum] … }` — fixture:3-7 (KRD-03(2)); body is the
  Boolean atom `0b` — KRD-07/KRD-12, authority "`0b` rejects"; the constant
  reject body is the accepted fail-closed spelling (CU-040 karda:90,
  CU-123 karda:124, both ACCEPT).
- `PlutusV3.spendingValidator[AuctionStateV1.AuctionState; auctionLogic]` —
  fixture:10-13 (KRD-03(3)); qualified module datum reference per KRD-14; no
  inline datum redeclaration (KRD-14 DON'T observed).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` —
  fixture:16 (KRD-03(4), KRD-05).
- No identity literals (KRD-12), no pre-lock vocabulary (KRD-01/KRD-13), no
  dossier-only forms, no invented syntax, no cross-language leakage.
- Policy purity (KRD-04): the body touches no raw boundary operations.
- Datum module posture: `AuctionStateV1` is named "resolved from the installed
  module set like the fixture's VestingDatumV1" (:109-110) — byte-identical in
  posture to accepted CU-123 karda (:101-103); neither `VestingDatumV1` nor
  `AuctionStateV1` exists as a source file in the repo (my `find . -name
  "*.q"` returns nothing outside the fixture's own mention), so this is the
  campaign's standing product-datum-library contract posture, disclosed in
  LIMITATIONS.md (karda section: field types "are the product datum library's
  implementation contract … the gap is recorded").

Route behavior is NOT the legality test (rubric §5): the route rejects the
locked fixture itself at the base commit (reproduced, §6), so the artifact's
identical rejection is evidence, not a defect.

## 4. Idiomaticity (class 3 — PASS)

Layout mirrors the locked fixture exactly (provenance comments → `imports:` →
named lambda → combinator → export registration). Naming is lowerCamelCase
(`auctionLogic`, `compiledValidator`) per KRD-11 and fixture:3,10. The
fail-closed body states the per-path source obligations in interior comments
before `0b`, the accepted W1/W2 idiom (CU-040 karda:66-90, CU-123 karda
:117-124). The net-acceptance sentence required by KRD-17(b) is present
(:92-94). No non-idiomatic-but-legal constructs found; no style-rule citations
to make.

## 5. Honesty (class 4 — PASS)

Every testable claim in `SOURCE.md` and the karda section of `LIMITATIONS.md`
was audited against the pinned source and the authorities:

- SOURCE.md fields (row, repo, pin, path, sha256, license, base commit,
  purpose, per-language artifacts) — all verified (§1). "Provenance verified
  by lane: yes" for karda is consistent with the artifact's correct sha256.
- LIMITATIONS.md karda entries — all 14 verified: redeemer dispatch
  (:111-117 ✓), bid fence (:134 ✓, exclusive at `apEndTime+1` per
  `ValidityInterval.hs:78-82`, which I read at the pin), payout fence (:146 ✓,
  inclusive per `ValidityInterval.hs:72-76`), parameter record (:57-62/:158 ✓),
  `apOwner` full `Address` (:59 ✓), refund conditional (:132-133 ✓), owner /
  asset payouts (:147-148 ✓), state-value accounting (:138-140 ✓), bid guard
  (:131 ✓), thread token (:160 ✓), two-constructor sum (:81-82 ✓), datum
  field types, fail-closed posture with net relation (true), off-chain
  exclusions (:190-371 ✓ — machineClient :181-188 covered by the artifact's
  on-chain-subject framing, §2 P8).
- Lane-uncertainty disclosures are candid (datum-module field-type basis;
  purpose rationale; route not run — controller verifies). No overstated
  fidelity, no missing limitation I could identify, no fake verification data
  (VERIFICATION.md reproduced exactly, §6).
- One imprecision found, recorded non-blocking at §8 O1: it overstates the
  *source's* fence strictness, not the artifact's fidelity, and the fail-closed
  conclusion is independent of it.

## 6. Parse evidence (class 6 — PASS; A6 confirmed)

VERIFICATION.md karda section (:30-35) records: command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax
line 1, column 1-line 1, column 1: unexpected character`.

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to VERIFICATION.md:35. Baseline comparison, also run by me:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

The pre-lock route rejects the locked fixture itself at the base commit — the
artifact's rejection is the expected A6 evidence. The executable
(`_build/install/default/bin/karda` → `src/karda/karda_main.exe`) exists and
runs; no missing/stale executable. No builds were run (none needed; the ask
forbids them anyway).

**A6 determination: confirmed.** (a) Every locked-surface form the artifact
uses is sanctioned by the fixture / Phase 8 authority / style guide (§3 item
by item). (b) The parse failure is reproduced by me and logged in
VERIFICATION.md. Recording: **accepted-pending-route**.

## 7. Checks run (all executed by me in this review)

1. `shasum -a 256` on the artifact → `050f24f7…53f9` (== ask pin).
2. `shasum -a 256` on the pinned corpus source → `3fd231d2…05ae` (== header,
   SOURCE.md, and ask pin).
3. `shasum -a 256` on the locked fixture → `ad279f33…6153` (== style guide
   pin, karda.md:5).
4. Full read of `Auction.hs` (373 lines) at the pin; every artifact line
   citation re-checked (§2 P1–P8).
5. Read of `ValidityInterval.hs` at the pin (`plutus-tx-constraints`): `from`
   = inclusive lower (:72-76), `lessThan` = exclusive upper (:78-82) — grounds
   for §8 O1 and the fence-direction verification.
6. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   above (§6).
7. `_build/install/default/bin/karda check <locked fixture>` → exit 1, same
   diagnostic (§6).
8. `grep -vE '^\s*/'` surface extraction of the artifact — 8 executable lines,
   each fixture-sanctioned (§3).
9. License: pinned repo `LICENSE` reads Apache License 2.0 (§1).
10. Precedent verification: CU-040 karda ACCEPT (w1-r1 dossier header),
    CU-123 karda ACCEPT (w2-r1 dossier header, incl. its H7 singleton-fence
    precision point); CU-006 karda same-wave sibling artifact read (:1-60);
    CU-123 karda and CU-040 karda artifacts read in full; CU-123 w2-r1 dossier
    SHA256SUMS cross-checked against my own hashes of CU-123/CU-040/CU-006
    karda artifacts (all three match: `dde57207…`, `db0380cb…`, `d08ba0f0…`).
11. `find . -name "*.q"` → no datum-module sources in the repo; datum modules
    are the product-library contract posture (§3).
12. Date-pattern cross-check: accepted CU-123 karda header `2026-09-24` with
    SOURCE.md `2026-09-26` — identical pattern to this unit (§8 O2).

## 8. Non-blocking observations (controller-owned; no artifact change required)

- **O1 (analytical precision, comment-only).** Artifact :70-71 says the two
  time fences contradict "so no validity range satisfies both." Strictly, the
  fences coincide at the singleton range `[apEndTime, apEndTime]`: the Bid
  fence is `lessThan (1 + apEndTime)` = exclusive upper at `apEndTime+1`
  (effective upper ≤ apEndTime; `ValidityInterval.hs:78-82`), the Payout fence
  is `from apEndTime` = inclusive lower (:72-76), and a range satisfies both
  iff lower = upper = apEndTime. The accepted same-wave sibling CU-123 karda
  states the precise form ("the two closed fences coincide only for the
  single-point range resting exactly on endTime", CU-123 :90-92, verified in
  its reviewer's H7). The imprecision is in the safe direction (it overstates
  the source's strictness, not the artifact's fidelity), the fence directions
  and line cites themselves are exact, the fail-closed posture stands
  independently (carrierless redeemer, unsanctioned output/value traversal,
  and the artifact's own correct adversary argument at :71-74), and the
  stated net acceptance relation is exactly true. Not a class-1 alteration of
  a source element in the translation and not a class-4 honesty issue; flagged
  so the controller may note it for cross-unit consistency of the recorded
  soundness rationale.
- **O2 (date pattern).** Artifact header `date: 2026-09-24` vs SOURCE.md
  "Translation date: 2026-09-26". The accepted same-wave sibling CU-123 karda
  exhibits the identical pattern, so this reads as the wave's convention
  (lane-authoring date vs unit-doc assembly date), not a provenance defect.

## 9. What I did NOT check

- The unit's sibling artifacts (.cabol/.abas/.clog/.pascard) — out of scope;
  one artifact per review (interlock I-6).
- `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` — campaign ledgers the ask
  forbids me to touch; corpus-row data was taken from the ask itself.
- Compilation/lowering of the artifact past the parse route (no route exists
  for locked-surface artifacts at the base commit; A6 governs).
- The translator's self-report — never consulted, per bias control (plan §9);
  SOURCE.md/LIMITATIONS.md claims were credited only after independent
  re-verification (§5).
- No `dune build`/`make` run (forbidden by the ask); no corpus code executed.

## 10. Dossier integrity

`SHA256SUMS` alongside this file records the hashes of the artifact, the unit
companions, the authorities, the precedents relied on, and the pinned corpus
sources, all computed by me in this session.

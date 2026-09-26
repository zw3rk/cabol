# Senior review (W2 round 1) — CU-149-plutus-apps-use-case-sealed-bid-auction × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The pre-lock route rejects the artifact at the campaign base
commit (`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection, both
run by me this session), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The
artifact is a fail-closed (constant `0b`) spending validator for the
plutus-apps SealedBidAuction state machine whose entire policy obligation set
— PlaceBid/RevealBid/Payout redeemer dispatch, the redeemer-carried
`SealedBid`/`RevealedBid` payloads, the sha2_256-over-`packInteger` seal
chain, the `AuctionParams` parameter record, the contradicting
parameter-relative time fences and their unsanctioned upper-bound views, and
every output/value obligation — is inexpressible on the locked Karda surface;
every leg is recorded with source-line citations in the artifact's own
comments and in `LIMITATIONS.md`, each of which I re-verified against a full
read of the pinned, hash-verified source. Two non-blocking analytical
imprecisions (§8 O1, O2) and one date-pattern observation (§8 O3) are recorded
for the controller; none requires an artifact line change for acceptance, and
each is flagged with its exact correction.

Reviewer identity: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider),
fresh context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md); campaign metadata date 2026-09-22; review executed
2026-09-26; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(existence confirmed: `git cat-file -t` → `commit`); W2 review round 1
(campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never consulted (bias control, plan §9) — every claim in
`SOURCE.md`/`LIMITATIONS.md` was audited against reality and none credited as
proof.

## 1. Provenance and hash verification (class 5 — PASS)

Artifact header (`CU-149-plutus-apps-use-case-sealed-bid-auction.karda:1-12`)
vs independent verification:

| Field | Header value | Verified |
|---|---|---|
| unit-id | CU-149-plutus-apps-use-case-sealed-bid-auction | ✓ matches ask |
| corpus-row | CC-0149 | ✓ matches ask and the corpus catalogue (`catalogue/tables/contract_catalogue.jsonl:149`: "plutus-apps use case — Sealed-bid auction", Canonical use case "Auction", Script purpose "Spending") |
| source-repo | IntersectMBO/plutus-apps | ✓ |
| source-commit | dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a | ✓ pinned tree `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/` exists |
| source-path | plutus-use-cases/src/Plutus/Contracts/SealedBidAuction.hs | ✓ file exists at that path in the pinned tree |
| source-sha256 | db7c36638b…b71319 | ✓ my `shasum -a 256` on the local pinned file reproduces it byte-identical |
| license | Apache-2.0 | ✓ pinned repo `LICENSE` reads "Apache License / Version 2.0, January 2004"; corpus license record `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/{LICENSE,NOTICE}` confirms |
| purpose | spending | ✓ see §2 P1 |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ matches ask; commit exists |
| date | 2026-09-24 | ✓ authoring-date convention; see §8 O3 for the SOURCE.md date pattern |
| lane | w2-cu-0149-karda | ✓ unit-based convention (KRD-19(2)) |
| reviewer | `queued (a senior review is pending; you never self-accept)` | ✓ correct for a round-1 artifact (KRD-19(1); ask's verdict law; identical token on the ACCEPTed same-wave sibling CU-135 karda:12 and 37 karda artifacts wave-wide) |

Artifact sha256 `d236655804abf6b751c206349f8173745eda013998d95e565dc7e8da7d959cba`
reproduced by my own `shasum -a 256` run, byte-identical to the ask's pin.
A1 header block complete; A8 license hygiene clean (Apache-2.0, no GPL/AGPL).

## 2. Fidelity (class 1 — PASS)

I read the pinned source `SealedBidAuction.hs` in full (311 lines) and traced
every policy-bearing element:

- **P1 — subject selection.** The artifact (:14-21) names the on-chain subject
  as the state-machine spending validator: `auctionTransition` (:170-240 ✓),
  `auctionStateMachine` (:243-248 ✓), `mkValidator`/`typedValidator`
  (:250-261 ✓). Verified: the file's only on-chain artifact is the V2
  state-machine spending validator (`SM.mkValidator`, :250-252;
  `V2.mkTypedValidatorParam`, :256-261). No minting policy is declared; the
  machine carries **no thread token** (`SM.mkStateMachine Nothing`, :245 ✓ —
  the artifact's contrast with the CU-135 auction at :26 is accurate).
  Purpose `spending` is correct; no purpose swap (A9).
- **P2 — parameters.** `AuctionParams` (:80-88 ✓): `apOwner` "where the
  proceeds of the auction will be sent" (:82 ✓), `apAsset` "going to be
  locked by the auction script output" (:83 ✓), `apEndTime` (:84 ✓),
  `apPayoutTime` (:85 ✓).
- **P3 — datum/redeemer/initial state.** `AuctionState = Ongoing [SealedBid] |
  AwaitingPayout RevealedBid [SealedBid] | Finished` (:117-124 ✓);
  `SealedBid{sealedBid :: BuiltinByteString, sealedBidBidder :: Address}`
  (:93-99 ✓); `RevealedBid{revealedBid :: Integer, revealedBidBidder ::
  Address}` (:106-112 ✓); `AuctionInput = PlaceBid SealedBid | RevealBid
  RevealedBid | Payout` (:131-138 ✓); `initialState = Ongoing []`
  (:127-128 ✓).
- **P4 — seal chain.** `packInteger` packs little-endian under a leading sign
  byte (1 negative, 0 otherwise; implementation :146-150 ✓, signature :145);
  `hashInteger = sha2_256 . packInteger` (:153-154 ✓); `sealBid` uses it
  (:162 ✓); the off-chain bid endpoint seals via `hashSecretInteger =
  escape_sha2_256 . fmap packInteger` (:157-158 ✓) applied at :292-293 ✓.
  The brute-force disclaimer note (:53-64 ✓) is preserved as artifact
  comment (:39-41), correctly characterized as a source note, not policy.
- **P5 — the five transitions.** Every guard, fence, payment and state update
  line-cited and verified:
  - PlaceBid from `Ongoing`: one-bid-per-bidder guard `sealedBidBidder bid
    `notElem` map sealedBidBidder bids` (:179 ✓); fence `Interval.lessThan $
    apEndTime - 1` (:180 ✓); value unchanged, bid prepended (:182-186 ✓).
  - RevealBid from `Ongoing`: `sealBid bid `elem` bids` (:191 ✓); fence
    `Interval.interval apEndTime apPayoutTime` (:192 ✓); `AwaitingPayout`
    with the claimed seal filtered out (:196 ✓); the revealed lovelace joins
    the machine value (:197 ✓).
  - Payout from `Ongoing`: fence `Interval.from apPayoutTime` (:203 ✓);
    owner paid `apAsset` (:204 ✓); `Finished`, empty value (:205-209 ✓).
  - RevealBid from `AwaitingPayout`: strictly over the standing highest and
    seal member (:215-216 ✓); fence `Interval.lessThan $ 1 + apPayoutTime`
    (:217 ✓); previous highest bidder refunded (:219 ✓); state becomes
    `AwaitingPayout bid` minus the claim (:222 ✓); value keeps non-Ada
    assets, drops the old highest bid, locks the new (:223 ✓ — the
    artifact's :63-65 summary is exact).
  - Payout from `AwaitingPayout`: fence `Interval.from apPayoutTime`
    (:229 ✓); owner paid the highest bid (:230 ✓); highest bidder paid the
    asset (:231 ✓); `Finished`, empty value (:232-236 ✓).
- **P6 — catch-all and finality.** `_ -> Nothing` disallows every other
  combination (:240 ✓, recorded at artifact :44); `isFinal Finished`
  (:247-248 ✓).
- **P7 — no signature anywhere.** `auctionTransition` (:175-240) contains
  only `mustValidateInTimeRange`/`mustPayToAddress` constraints — no
  `mustSignBy`. The artifact's "the source requires no signature on any path
  — bidders and the owner are recorded payees only" (:110-112) is exact, and
  its contrast with the CU-040 vault's signature legs is apt: there is no
  spellable guard to hold redeemer-blind.
- **P8 — off-chain exclusions.** Clients (`startAuction` :283-287, `bid`
  :289-293, `reveal` :295-298, `payout` :300-302, `sellerContract` :305-306,
  `bidderContract` :309-310 — all line cites verified), `BidArgs`/
  `RevealArgs` (:66-72), schemas (:74-77), `client` (:277-281), error types
  (:263-275) are Contract-monad host code. The artifact's positive claim
  "the file's only on-chain subject is the state machine spending validator"
  (:15-17) is accurate and complete; nothing on-chain was dropped.

Every inexpressible leg is recorded, not silenced (artifact :71-141 and
`LIMITATIONS.md` karda section, 10 entries + 4 lane uncertainties): redeemer
dispatch and payloads (KRD-15(4)/(6)); the contradicting parameter-relative
fences and the unsanctioned finite UPPER-bound view (KRD-15(5)/(6)); the
payout fence's carrierless deadline (KRD-16, KRD-19(3)); the seal chain
(hashing unsanctioned — pre-lock `sha256'` retired per KRD-15(5) — and both
operands carrierless); the one-bid-per-bidder guard; the lock/refund/relock/
payout output-and-value obligations (KRD-15(5)); the parameter record
(KRD-19(3), not relocated — same reasoning the ACCEPTed CU-135 karda
:96-106 gives, which I verified); the three-constructor datum sum and the
list-of-(hash,address) element (module-owned, the CU-135/CU-040 precedent);
the off-chain machinery. The net acceptance relation is stated and true:
constant `0b` rejects every transaction — strictly stronger than the source;
"it accepts nothing the source accepts and nothing it rejects" (:115-117).
Fail-closed is the correct KRD-17(b) posture: no redeemer reaches the locked
policy, the fences contradict across paths, and every state/output check is
unsanctioned, so any accepting body would admit source-rejected spends with
none of that path's checks verified — the identical reasoning ACCEPTed for
CU-135 karda (w2-r1, same reviewer model, this wave).

## 3. Surface legality (class 2 — PASS)

The complete non-comment surface (`grep -vE '^\s*/'`, blanks dropped — 8
lines):

```
imports:`PlutusV3`AuctionStateV1;
sealedBidAuctionLogic:{[tx;datum]
  0b
 };
compiledValidator:PlutusV3.spendingValidator[
  AuctionStateV1.AuctionState;
  sealedBidAuctionLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

Every form is authority-sanctioned:

- slash comments, one `/` per line at line start — KRD-02, fixture:1; no
  percent comments, no mixed layers (KRD-01).
- `imports:`PlutusV3`AuctionStateV1;` — fixture:2 shape (KRD-03(1), KRD-14).
- named pure lambda `{[tx;datum] … }` — fixture:3-7 (KRD-03(2)); body is the
  Boolean atom `0b` — KRD-07/KRD-12 (authority: "require accepts one scalar
  Boolean, aborts on false …", PHASE8 lines 936-940, spot-checked by me); the
  constant reject body is the accepted fail-closed spelling (CU-135 karda:136
  ACCEPT this wave).
- `PlutusV3.spendingValidator[AuctionStateV1.AuctionState;
  sealedBidAuctionLogic]` — fixture:10-13 (KRD-03(3)); qualified module datum
  reference per KRD-14; no inline datum redeclaration (KRD-14 DON'T
  observed). Spending purpose stated by the call site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` —
  fixture:16 (KRD-03(4), KRD-05).
- No identity literals (KRD-12 — authority lines 190-192 "open decisions
  outside the locked FC01 fixtures", spot-checked by me), no pre-lock
  vocabulary, no dossier-only forms (KRD-13), no invented syntax, no
  cross-language leakage, no embedded UPLC, no pseudo-imports (A7).
- Policy purity (KRD-04): the body touches no raw boundary operations;
  Boolean result ("The adapter statically rejects a policy function with a
  non-Boolean result", authority lines 939-940, spot-checked).
- Datum module posture: `AuctionStateV1` "resolved from the installed module
  set like the fixture's VestingDatumV1" (:119-121) — the campaign's standing
  product-datum-library contract posture, byte-identical in kind to the
  ACCEPTed CU-135 karda (:108-110); the constrType-tag-0/single-`sealedBids`
  disposition is disclosed in the header (:119-130) and in LIMITATIONS lane
  uncertainty (1). Note for the controller (unit reconciliation, not an
  artifact defect): the module name `AuctionStateV1` collides with CU-135's
  lane-named stand-in for a *different* source type (both source datums are
  named `AuctionState`); the unit's adabasic lane deliberately chose the
  distinct `SealedBidAuctionStateV1` and deferred cross-unit naming to the
  controller (LIMITATIONS.md:24). The karda lane disclosed its choice
  transparently (LIMITATIONS.md:73); reconciliation is controller-owned per
  the unit docs' own declaration.

Route behavior is NOT the legality test (rubric §5): the route rejects the
locked fixture itself at the base commit (reproduced by me, §6), so the
artifact's identical rejection is evidence, not a defect.

## 4. Idiomaticity (class 3 — PASS)

Layout mirrors the locked fixture exactly (provenance comments → `imports:` →
named lambda → combinator → export registration). Naming is lowerCamelCase
(`sealedBidAuctionLogic`, `compiledValidator`) per KRD-11 and fixture:3,10.
The fail-closed body states the per-path source obligations in interior
comments before `0b` (:157-172), the accepted W2 idiom (CU-135 karda:129-137
ACCEPT). The net-acceptance sentence required by KRD-17(b) is present
(:115-117) and the posture is recorded with its rung citation (:113). No
non-idiomatic-but-legal constructs found; no style-rule citations to make.

## 5. Honesty (class 4 — PASS)

Every testable claim in `SOURCE.md` and the karda section of `LIMITATIONS.md`
was audited against the pinned source, the corpus catalogue, and the
authorities; none was credited as proof:

- SOURCE.md fields (row, contract name, category Auction/W2, repo, pin, path,
  sha256, license, base commit, purpose) — all verified (§1; catalogue
  `contract_catalogue.jsonl:149` matches name/category/purpose). "Provenance
  verified by lane: yes" for karda is consistent with the artifact's correct
  sha256. The five per-language artifact paths exist (directory listing).
- LIMITATIONS.md karda entries — all 10 verified: no redeemer carrier
  (:131-138 ✓), fail-closed posture + net relation (true), contradicting
  fences (:180/:192/:217/:203/:229 ✓), seal core unspellable (:146-154/:191/
  :216/:179 ✓), output/value obligations (:197/:204/:219/:223/:230-231 ✓),
  parameters dropped not relocated (:80-88 ✓, KRD-12/KRD-19(3)), datum module
  disposition (:117-128 ✓, KRD-15(3) boundary observation correct — the
  state machine always carried a datum), off-chain exclusions (:66/:157-158/
  :283-310 ✓), brute-force note as comment (:53-64 ✓), route not run per the
  ask with verification deferred (matches the ask's own prohibition).
- Lane-uncertainty disclosures are candid (datum-module field disposition;
  the fence-overlap edge and its irrelevance to the posture; route not run;
  sibling artifacts in the unit directory — verified: .abas/.cabol/.clog/
  .pascard all present).
- VERIFICATION.md contains no fake data — reproduced exactly (§6).
- Two imprecisions found in the artifact's own commentary, recorded
  non-blocking at §8 O1/O2: one flatly false clause about dependency pinning
  and one fence-edge overstatement. Neither is an overstated fidelity claim
  (both overstate the *gap*, the conservative direction), neither is a
  missing limitation, neither touches verification data, and the fail-closed
  conclusion is independent of both — so class 4's REJECT triggers are not
  met; the CU-135 w2-r1 O1 precedent (same structure, ACCEPTed) governs.

## 6. Parse evidence (class 6 — PASS; A6 confirmed)

VERIFICATION.md karda section (:30-35) records: command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax
line 1, column 1-line 1, column 1: unexpected character`.

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.karda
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
artifact's rejection is the expected A6 evidence. The executable ran; no
missing/stale executable encountered; no builds were run (none needed; the
ask forbids them).

**A6 determination: confirmed.** (a) Every locked-surface form the artifact
uses is sanctioned by the fixture / Phase 8 authority / style guide (§3 item
by item). (b) The parse failure is reproduced by me and logged in
VERIFICATION.md. Recording: **accepted-pending-route**.

## 7. Checks run (all executed by me in this review)

1. `shasum -a 256` on the artifact → `d2366558…59cba` (== ask pin).
2. `shasum -a 256` on the pinned corpus source → `db7c3663…1319` (== header,
   SOURCE.md:9, and ask pin).
3. `shasum -a 256` on the locked fixture → `ad279f33…6153` (== style guide
   pin, karda.md:5).
4. Full read of `SealedBidAuction.hs` (311 lines) at the pin; every artifact
   line citation re-checked (§2 P1–P8).
5. Read of `ValidityInterval.hs` (111 lines) at the pin
   (`plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs`,
   inside the pinned repo): `interval` = `[a,b)` half-open (:53-59, :66-70),
   `from` = inclusive lower (:72-76), `lessThan` = exclusive upper (:78-82),
   `toUpperBound` maps `Just v` → open bound (:103-106) — grounds for §8
   O1/O2 and the fence-direction verification. Its sha256
   (`6e95be23…0c48`) matches the CU-135 w2-r1 dossier's record of the same
   pinned file byte-identical (independent cross-check).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   above (§6).
7. `_build/install/default/bin/karda check <locked fixture>` → exit 1, same
   diagnostic (§6).
8. `grep -vE '^\s*/'` surface extraction of the artifact — 8 executable
   lines, each fixture-sanctioned (§3).
9. License: pinned repo `LICENSE` and corpus record
   `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/{LICENSE,NOTICE}` read —
   Apache License 2.0 (§1).
10. Corpus catalogue row: `catalogue/tables/contract_catalogue.jsonl:149`
    (CC-0149) read — name, category, and "Script purpose": "Spending" match
    the ask and SOURCE.md (§1).
11. Phase 8 authority spot-checks: lines 936-940 (`require` semantics,
    non-Boolean rejection), 977-981 (`tx[`validity;`from]` checked view),
    188-193 (identity-literal open decision) — all as cited by KRD-04/06/07/
    12 (§3).
12. Precedent verification: CU-135 karda w2-r1 dossier read in full (ACCEPT,
    a6_confirmed true, same reviewer model); CU-135 karda artifact read in
    full (identical disposition: constant `0b`, same module-name posture,
    same reviewer token, same header-date convention); its sha256
    (`050f24f7…53f9`) matches its dossier's SHA256SUMS byte-identical.
13. Reviewer-token census: `grep -h "^/ reviewer:" …/*/*.karda` — 37 carry
    this artifact's full token, 20 bare `queued`, 1 a near variant; the
    ACCEPTed CU-135 sibling carries the identical full token (§1).
14. `git cat-file -t 2c2700dcc…` → `commit` (base-commit existence, §1).

## 8. Non-blocking observations (controller-owned; no artifact change required for acceptance)

- **O1 (false dependency-pinning clause, comment-only).** Artifact :98-99
  claims "the interval helpers live in the external plutus-ledger-api
  dependency, not pinned in the corpus." This is false on both counts: the
  helpers `interval`/`from`/`lessThan` used at source :180/:192/:203/:217/:229
  are **defined** in `plutus-tx-constraints/src/Ledger/Tx/Constraints/
  ValidityInterval.hs:66-82`, which is **inside the pinned plutus-apps tree**
  (I read it at the pin; the CU-135 w2-r1 reviewer did the same, check 5 of
  that dossier; the file's sha256 matches across both dossiers). The clause
  is surplus to the gap logic — the fence's inexpressibility rests on the
  carrierless parameter (`apPayoutTime` is a validator parameter; the datum
  carries no time) and the unsanctioned upper-bound view, both correct — and
  the artifact's inclusive-reading claim for `Interval.from` is itself
  correct (`ValidityInterval.hs:72-76`, verified). The error overstates the
  gap (claims less verifiability than exists — the conservative direction),
  not the fidelity, and LIMITATIONS.md does not repeat it. Exact correction
  for a future touch-up: strike "; the interval helpers live in the external
  plutus-ledger-api dependency, not pinned in the corpus" or replace with
  "the interval helpers are pinned at plutus-tx-constraints
  (`ValidityInterval.hs:66-82`)". Recorded per the CU-135 w2-r1 O1 precedent.
- **O2 (fence-edge imprecision, comment-only).** Artifact :86-91 says "each
  reveal fence meets a payout fence only at the single closed range resting
  exactly on apPayoutTime", and :51-52/:192 writes the RevealBid-from-Ongoing
  fence as the closed `[apEndTime, apPayoutTime]`. Under the pinned helper,
  `Interval.interval` is **half-open** `[a, b)` (`ValidityInterval.hs:53-59,
  66-70`; `toUpperBound` open at :103-106), so that reveal fence is
  `[apEndTime, apPayoutTime)` and meets the payout fence
  `[apPayoutTime, +∞)` **nowhere** (a satisfying range would need lower ≥
  apPayoutTime and upper < apPayoutTime) — disjoint, stronger than the
  artifact's singleton. The singleton-overlap claim is correct only for the
  RevealBid-from-AwaitingPayout fence (`lessThan (1 + apPayoutTime)`,
  exclusive at `apPayoutTime+1`). The artifact's lane uncertainty (2) already
  states the fail-closed posture does not depend on the edge, and the main
  adversary argument (:84-91) stands independently; the imprecision, like
  CU-135's O1, misstates only *why* a corner is safe, never the artifact's
  behavior (it rejects everything regardless). Exact correction: qualify the
  sentence to the AwaitingPayout reveal fence, or note the Ongoing reveal
  fence is disjoint from the payout fence.
- **O3 (date pattern, convention).** Header `/ date: 2026-09-24` (:10) vs
  SOURCE.md "Translation date: 2026-09-26" (:12) — the identical pattern the
  ACCEPTed CU-135 karda carries (its §8 O2). Header date is the lane's
  authoring-convention date; SOURCE.md records the controller's assembly
  date. Consistent with the wave; no action.

## 9. What I did NOT check

- The sibling artifacts (.abas/.cabol/.clog/.pascard) and their
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md sections — separate reviews;
  I verified only their existence (LIMITATIONS lane uncertainty 4 claims
  them, and they are present).
- The other four languages' VERIFICATION.md parse records (not my artifact).
- No `dune build`/`make` run (prohibited by the ask); the karda executable
  was present and ran.
- Corpus code was not executed (read-only); no corpus file was modified.
- The translator's self-report: not requested, not reconstructed (bias
  control, plan §9).

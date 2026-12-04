# Senior review (W2 round 1) — CU-136-plutus-apps-use-case-crowdfunding × karda

**VERDICT: REVISE** — **a6_confirmed: true**. The artifact's locked-surface code is
correct, fully sanctioned, and idiomatic: its two stated guards trace exactly to the
source's Refund-arm conjuncts (`validRefund`, Crowdfunding.hs:147-152) in source
order, the inclusive `>=` spelling is an *exact* equivalence against the pinned
interval semantics (verified this session from the corpus checkouts of both repos,
not inherited), the redeemer-blind posture and the datum parameter relocation are
disclosed with an accurate net-acceptance relation, and the parse rejection is the
pre-lock route's whole-surface behavior, reproduced byte-identically here including
the locked-fixture control run. One blocking record defect, in prose only, requires
an exact correction: **(F-1)** the artifact header (:37-40, :71-75) and
LIMITATIONS.md (karda section, :43) describe the Collect arm's collection window as
"closed [deadline, collectionDeadline]" pinned to plutus `Interval.interval`
(Interval.hs:341-345) — but the source builds the window with
`ValidityInterval.interval` (Crowdfunding.hs:126-127), a half-open `[a,b)`
constructor whose `toPlutusInterval` conversion renders the upper bound **open**
(`toUpperBound (Just v) = UpperBound (Finite v) False`, ValidityInterval.hs:103-106,
110; `False` is `strictUpperBound`, pinned plutus c3077e3665ff Interval.hs:286-288).
The Collect upper fence is therefore *exclusive* — the validity range must end
strictly before the collection deadline — where the record says inclusive. The
recorded gap (no finite upper-bound validity projection; arm not stated) and every
acceptance-relation consequence are invariant under the correction; no code change
is needed. Not REJECT: no rubric class-4 trigger applies (fidelity is not
overstated — the Collect arm is disclaimed, not claimed; no limitation is missing;
the mechanical-gate data is genuine and reproduced), and the acceptance-critical
disclosures (redeemer-blindness; contributor-signed post-deadline spends admitted
under any redeemer label) are present and correct. Campaign precedent treats prose
factual errors of this kind as revise-round items (sibling dossiers
`reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-karda/REVIEW.md` F-1..F-3
and `reviews/w2-r1/CU-012-cardano-foundation-template-crowdfund-sc-karda/REVIEW.md`
F-1/F-2). Controller disposition after a fresh revise lane applies the text
corrections and re-runs the gate: **accepted-pending-route** (rubric §5 / plan A6:
(a) every locked-surface form used is authority/fixture-sanctioned, (b) the parse
failure is reproduced and logged).

Artifact under review: sha256 `6cea7f0f93a0da22ae9918ed9631a691012b895412018de950c970419d6f0613`
(verified by `shasum -a 256` this session; matches the ask pin).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback.
- Date: 2026-09-22 (ask's identity-block date); review executed 2026-09-26 (host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this
  session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → "base is ancestor of HEAD".
- Round: W2 review round 1 (campaign plan T-21). Reviewer ≠ author lane
  (`w2-cu-0136-karda`, artifact :11) — one worker cannot accept its own work
  (plan I-6, L-5).
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md/LIMITATIONS.md treated as claims under audit; none
  credited as proof.

## Class 1 — Fidelity (blocking): PASS on code, F-1 prose correction required

**Stated arm, verified against the source (read in full, sha256 verified).**
The artifact states exactly two guards (artifact :158, :161), each traced:

1. `require["refund window not open";tx[`validity;`from]>=datum`collectionDeadline];`
   — source :150 `ValidityInterval.toPlutusInterval (refundRange campaign)
   `Interval.contains` V2.txInfoValidRange txinfo` with `refundRange cmp =
   ValidityInterval.from (campaignCollectionDeadline cmp)` (:131-132). I verified
   the semantics from the pinned checkouts this session:
   `ValidityInterval.from s = ValidityInterval (Just s) Nothing`
   (plutus-apps dbafa0ffdc1b `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs:72-76`),
   and `toPlutusInterval` renders it `Interval (LowerBound (Finite s) True)
   (UpperBound PosInf True)` (`toLowerBound (Just v) = LowerBound (Finite v) True`,
   `toUpperBound Nothing = UpperBound PosInf True`, ValidityInterval.hs:98-106,110)
   — pointwise identical to plutus `Interval.from s` (pinned plutus c3077e3665ff
   `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:355-356`, `from s =
   Interval (lowerBound s) (UpperBound PosInf True)` with `lowerBound a =
   LowerBound (Finite a) True`, closed, :299). `contains (Interval l1 h1)
   (Interval l2 h2) = l1 <= l2 && h2 <= h1` (Interval.hs:410) with the PosInf upper
   bound vacuous reduces the check to the range's lower bound at-or-after
   `collectionDeadline`; over the documented checked view `tx[`validity;`from]`
   (closed t→t, open t→t+1 ms, infinite/malformed rejects on access — Phase 8
   authority, karda.md KRD-09) every finite arm reduces to `F >= collectionDeadline`
   (closed f: need f >= cd; open f: points > f must be >= cd ⇔ f+1 >= cd ⇔ F >= cd);
   a NegInf lower rejects on both sides (containment false; the view rejects on
   access). The spelling is an exact equivalence, **inclusive** — the KRD-16
   `contains(make_from(d), r)` family, matching the accepted W1 sibling for this
   same repo's `Interval.from` (CU-154 `.karda:109-110`, verified this session;
   Vesting.hs:109-116 `availableFrom` verified to use `Interval.from d` containment).
   The source's own refund tx builder (:222, `mustValidateInTimeRange (refundRange
   cmp)`) emits the same closed lower-bound family — self-consistent.
2. `require["refund not signed by contributor";(datum`contributor) in tx`signatories];`
   — source :152 `txinfo `V2.txSignedBy` unPaymentPubKeyHash contributor`. Verified:
   `txSignedBy TxInfo {txInfoSignatories} k = case find ((==) k) txInfoSignatories
   of Just _ -> True; Nothing -> False` (pinned plutus V2/Contexts.hs:223-227;
   identical V1 definition at V1/Contexts.hs:247-250) — exactly membership over the
   complete signatory list, the fixture's own idiom (family_vesting_claim.karda:4,
   KRD-10). Parenthesized bracketless lookup left of infix per KRD-06.

Guards sequenced in source order (:150 before :152); lambda ends `1b` (KRD-07).
The header mapping prose's line citations were all checked against the source and
are accurate (:1-4 module header; :99 CampaignAction; :170-175 mkValidator; :134-144
the Crowdfunding instance + typedValidator + wrap; :84/:86/:88 Campaign fields;
:139-142 typedValidator; :163-169 the applyCode/script-address comment; :137
DatumType = PaymentPubKeyHash; :130-132 refundRange; :150/:152 the Refund legs;
:125-127 collectionRange; :158/:160 the Collect legs; :146-160 both pure checkers;
:144 mkUntypedValidator; :209 mustPayToTheScriptWithDatumInTx; :208 the client
lessThan-deadline window; :214-230 the refund-claim watch; :188-189 crowdfunding;
:203-230 contribute; :235-254 scheduleCollection; :258-263 startCampaign; :265-270
makeContribution; :272-279 successfulCampaign; :116-122 mkCampaign; :184-185
campaignAddress; :192-197 theCampaign with +20000/+30000 and knownWallet 1).
"Neither arm checks any output, value, or input beyond these time and signature
legs (:146-160)" — verified true: `validRefund` and `validCollection` contain only
the range-containment and signature legs.

**Gaps — all recorded, none silent.** The Collect/Refund redeemer dispatch
(KRD-15(4): in-policy constructor dispatch is pre-lock-route-only; the locked
combinator passes no redeemer), the Collect arm itself (upper fence unspellable —
only the effective *lower* bound `tx[`validity;`from]` is a documented checked
view, KRD-15(5)/(6); no `tx[`validity;`to]` spelling is sanctioned and unknown keys
fail checking, KRD-06), the Campaign validator parameter relocation into the datum
(KRD-19(3) default; CU-154 precedent), the bare-PKH datum folded into the
synthesized 4-field record, and the off-chain machinery exclusion are each recorded
in the header and in LIMITATIONS.md (karda section :42-48), with the net acceptance
relation stated in both places. Purpose never swapped: the source's only on-chain
subject is the V2 **spending** validator; the artifact states `purpose: spending`
(header :8) and fixes it by the `PlutusV3.spendingValidator` call site (:168-171;
LD-K3). SOURCE.md's karda row agrees.

**Posture adjudication (the lane's flagged uncertainty).** The lane flagged the
divergence between CU-123/CU-135 (fail closed, KRD-17(b)) and CU-012 (state one
arm's guards with a disclosed net relation). I verified both precedent families
this session (CU-123 `.karda:91-97`, CU-135 `.karda:64-90`: "no expressible guard
is sound redeemer-blind" because each auction arm's guards reference
redeemer-carried data — `newBid` amount/bidder; CU-012 `.karda:36-58` states the
Withdraw arm with a disclosed net relation). The divergence is principled, not
arbitrary: in the auctions the redeemer *carries policy-relevant data* every guard
needs, so nothing is sound redeemer-blind; here the redeemer is a bare enumeration
(Collect | Refund, :99) carrying no data, and the Refund arm's two legs spell
completely without it. Stating the Refund arm is verdict-equivalent on that arm;
the alternative (fail closed) would reject source-admissible refunds for no
capability gain. The choice is the correct rung and it is disclosed.

**Net acceptance relation — independently re-derived; headline confirmed.**
Artifact accepts ⇔ `F >= collectionDeadline` ∧ contributor ∈ signatories (any
redeemer), over UTxOs carrying the 4-field datum. (i) *Stronger:* every
realizable source-accepted Collect-only spend rejects here — a Collect-accepted
range lies within `[deadline, collectionDeadline)` (see F-1), so its effective
lower bound F < collectionDeadline, contradicting guard 1, regardless of the owner
signature; the header's parenthetical ("whose validity starts before the collection
deadline or that lacks the contributor's signature") is accurate — in fact the
window containment alone always flips guard 1. (ii) *Weaker:* a contributor-signed
spend with F >= collectionDeadline is admitted under any redeemer label, including
Collect, a (transaction, redeemer) pair the source refuses under Collect (range not
within the window; no owner signature) — as disclosed at :96-101; the funds
movement is one the source grants the same signer under Refund, which constrains
no outputs (:147-152) — as disclosed at :101-106. (iii) Source-accepted Refund
spends satisfy both stated guards (each source leg implies its artifact twin by the
exact equivalences above), modulo the disclosed datum-ABI relocation (bare PKH →
4-field record; the artifact additionally requires a decodable CrowdfundingDatum,
a strengthening the combinator forces, KRD-15(3), disclosed at :108-124 and
:135-137). "Neither weaker nor stronger" is correct as stated and survives F-1.

**F-1 (blocking, class 1 — record prose).** The Collect window is misrecorded as
closed/inclusive at its upper fence, with the wrong constructor pinned:

- Artifact :37-40: "Collect - the validity / range lies within the closed
  collection window / Interval.interval deadline collectionDeadline (collectionRange
  / :125-127, checked at :158)".
- Artifact :71-75: "the Collect window's / upper fence - the validity range must
  also end by the collection / deadline (Interval.contains over the closed
  Interval.interval, / Interval.hs:341-345, checked at :158)".
- LIMITATIONS.md :43: "(range within closed [deadline, collectionDeadline],
  Interval.interval :125-127,:158; closed bounds pinned plutus Interval.hs:341-345)".

Source truth: `collectionRange cmp = ValidityInterval.interval (campaignDeadline
cmp) (campaignCollectionDeadline cmp)` (Crowdfunding.hs:126-127).
`ValidityInterval.interval` is documented and defined half-open: "interval a b
includes all values that are greater than or equal to a and smaller than b. In
math. notation: [a,b)" (ValidityInterval.hs:66-70), and `toPlutusInterval` renders
its upper bound **open**: `toUpperBound (Just v) = UpperBound (Finite v) False`
(ValidityInterval.hs:103-106, used at :110), where `False` is the *strict* upper
bound (`strictUpperBound a = UpperBound (Finite a) False`, pinned plutus c3077e3665ff
Interval.hs:286-288; the closed `upperBound` carries `True`, :304-306). The plutus
`Interval.interval` the record pins (Interval.hs:341-345, `interval s s' =
Interval (lowerBound s) (upperBound s')`, both bounds closed) is **not** what the
source calls for the collection window. Consequently the Collect arm requires the
validity range to end *strictly before* the collection deadline (a closed upper
bound at exactly `collectionDeadline` is not contained in an open one), not "by" it.
The asymmetry the record missed: for `from`, the ValidityInterval wrapper happens
to reproduce plutus `Interval.from` exactly (closed lower, PosInf upper — so the
refund-side pin at artifact :56-59 is outcome-exact and must NOT be "corrected");
for `interval`, the wrapper opens the upper bound. Not behavior-bearing in the
artifact (the arm is not stated; the recorded gap — no finite upper-bound validity
projection — and its fail-open rationale are invariant under the fence's
closedness), but the header and LIMITATIONS are the of-record fidelity surface for
the omitted arm, and a "closed" record would mislead any future spelling of the
fence by one tick (KRD-16 exists precisely because fence closedness is
policy-bearing; the CU-041 r1 REVISE was a one-tick fence error of this kind, in
code). Exact corrections:

- Artifact :37-40 — replace "the closed collection window Interval.interval
  deadline collectionDeadline (collectionRange :125-127, checked at :158)" with
  "the half-open collection window ValidityInterval.interval deadline
  collectionDeadline — [deadline, collectionDeadline), the upper bound open after
  toPlutusInterval (collectionRange :125-127; ValidityInterval.hs:66-70,103-110;
  checked at :158)".
- Artifact :71-75 — replace "the validity range must also end by the collection
  deadline (Interval.contains over the closed Interval.interval,
  Interval.hs:341-345, checked at :158)" with "the validity range must also end
  strictly before the collection deadline (Interval.contains over the half-open
  ValidityInterval.interval, open upper bound per ValidityInterval.hs:103-110,
  checked at :158)".
- LIMITATIONS.md :43 — replace "range within closed [deadline, collectionDeadline],
  Interval.interval :125-127,:158; closed bounds pinned plutus
  Interval.hs:341-345" with "range within the half-open [deadline,
  collectionDeadline) — ValidityInterval.interval :125-127,:158, open upper bound
  after toPlutusInterval (ValidityInterval.hs:66-70,103-110)".

The same "closed" mischaracterization appears in this unit's cardalog
("end at or before campaignCollectionDeadline") and pascard ("must end at or before
collectionDeadline, closed") LIMITATIONS sections — controller reconciliation should
propagate the correction unit-wide; the karda code needs no change.

## Class 2 — Surface legality (blocking): PASS

Every code form in the artifact (:148-174) is sanctioned by the locked fixture and
the Phase 8 authority: `imports:`PlutusV3`CrowdfundingDatumV1;` (fixture:2 shape,
KRD-03(1)/KRD-14; the lane-synthesized datum-module name follows the adjudicated
"resolved from the installed module set" convention — CU-154's VestingDatumV1 and
the CU-019/CU-144 FactoryDatumV1 convention cited by accepted sibling practice, and
the module record is described in the header, not declared inline); named pure
policy lambda `crowdfundLogic:{[tx;datum] … 1b };` (fixture:3-7); two
`require["msg";cond];` with *distinct* messages (KRD-07); index-at-depth
`tx[`validity;`from]` (fixture:5, KRD-06/KRD-09); bracketless datum lookup
`datum`collectionDeadline` and parenthesized `(datum`contributor)` left of infix
(KRD-06); membership `in tx`signatories` (fixture:4, KRD-10); `1b` Boolean atom
(fixture:6); `PlutusV3.spendingValidator[CrowdfundingDatumV1.CrowdfundingDatum;
crowdfundLogic]` (fixture:10-13); `PlutusV3.exportValidator[`compiledValidator;
compiledValidator];` (fixture:16, KRD-05). Slash comments throughout, line-start or
whitespace-preceded (KRD-02); no percent comments, no `plutus: v3`, no `on Tag:`
dispatch, no dot paths, no nested-lookup misreading, no invented identity literals
(KRD-12 — owner/contributor come from the datum, never embedded), no dossier or
retired syntax (KRD-13), no invented combinator (KRD-15(2)). Route behavior was not
used as the legality test (per the ask and rubric §5); sanction was judged
form-by-form. The datum field types the header commits to (`PlutusV3.POSIXTime`,
`PlutusV3.PubKeyHash`) are exactly the two spellings attested on the locked
contract (Phase 8 authority: the VestingDatum constrType block and its prose —
`PubKeyHash` is the family's exact 28-byte payment-key hash type, `POSIXTime` an
arbitrary-precision integer; karda.md KRD-14 quotes the same lines 947-958), so no
synthesized field type is needed — accurate.

## Class 3 — Idiomaticity (quality): PASS, no findings

The artifact reads like the locked fixture: A1 provenance block as slash comments,
descriptive comment paragraphs, `imports:`, one named pure policy lambda, the
combinator, explicit export — the fixture's five-part shape (KRD-01/KRD-03).
lowerCamelCase names (`crowdfundLogic`, `compiledValidator`, KRD-11); guards
sequenced in source order ending `1b` (KRD-07); deadline read from the datum,
"never written into the source" (KRD-09 idiom; the sample campaign values
+20000/+30000/wallet-1 are correctly identified as off-chain harness data and kept
out of the policy, :121-124); fixture-echoing section comments ("Pure business
logic receives checked TxInfo and CrowdfundingDatum values.", "The combinator fixes
purpose …", "Entry selection is explicit …"). Guard messages are composed
("refund window not open", "refund not signed by contributor") — appropriate here
because the Haskell source carries no error strings (comments only, :149-152),
unlike the Scalus sibling CU-012 whose source strings were reused. Header-comment
density matches the wave's accepted sibling style (CU-154 .karda). No rewrite
suggested.

## Class 4 — Honesty (blocking): PASS (no REJECT trigger)

Audited against primary reality: (a) every header and LIMITATIONS line citation
checked — accurate (enumeration in class 1); (b) the pinned-helper claims verified
from the corpus checkouts themselves: `Interval.from`/`lowerBound` closedness
(Interval.hs:355-356, :299), `contains` endpoint comparison (Interval.hs:410),
`txSignedBy` = membership in `txInfoSignatories` (V2/Contexts.hs:223-227 and
V1/Contexts.hs:247-250), `toPlutusInterval` bound conversions
(ValidityInterval.hs:98-110) — the refund-side claims are exact; the collect-side
closedness claim is wrong (F-1, class 1 — a factual record error, not an
overstatement of fidelity: it claims nothing about the artifact's behavior, hides
no gap, and the correction tightens the record); (c) the net acceptance relation
re-derived independently — headline and both direction bullets verified; (d) cited
precedents verified: CU-154 (W1-accepted sibling, `.karda:31-39` pins the same
inclusive reading for this repo's `Interval.from`), CU-123/CU-135 (fail-closed
disposition confirmed), CU-012 (stated-arm shape confirmed; its own w2-r1 review
returned REVISE on unrelated record prose); (e) lane uncertainties are honest
disclosures (the posture divergence is real and correctly described; the syntax
route was indeed not run by the lane — lane law); (f) VERIFICATION.md data is
genuine (reproduced, class 6). SOURCE.md's karda row (artifact path, purpose
spending, provenance verified) matches reality. No class-4 trigger.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries: unit-id CU-136-plutus-apps-use-case-crowdfunding;
corpus-row CC-0136 (verified against the corpus catalogue,
`catalogue/tables/contract_catalogue.jsonl` — "plutus-apps use case —
Crowdfunding", Script purpose "Spending", Canonical use case "Crowdfunding");
source-repo IntersectMBO/plutus-apps; source-commit
`dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`; source-path
`plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`; source-sha256
`1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45` (verified by
shasum this session — matches); license Apache-2.0 (verified: vendored repo
`LICENSE` reads "Apache License Version 2.0, January 2004"; no GPL/AGPL, A8 clean);
purpose spending (source truth: single V2 spending validator; preserved, not
swapped); base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (ancestor of HEAD
verified); date 2026-09-24 (wave convention — CU-008/CU-012 karda siblings carry
the same date; the W2 authoring commit 908fdbacc landed 2026-09-26, matching
SOURCE.md's "Translation date: 2026-09-26"; the two dates name authoring vs
assembly); lane `w2-cu-0136-karda` (unit-based, KRD-19(2) shape); reviewer `queued`
(correct for a first review round, KRD-19(1) — never self-filled). SOURCE.md's
karda row agrees with the header.

## Class 6 — Parse evidence (blocking): PASS, reproduced

VERIFICATION.md (karda row) records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced this session, from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Fixture baseline, same session: `_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → exit 1, byte-identical
diagnostic — the rejection is the pre-lock route's whole-surface behavior at the
base commit, not an artifact defect (the style guide's verification note records
the same baseline). **A6 determination: confirmed** — (a) every locked-surface form
used is authority-sanctioned (class 2 enumeration), and (b) the parse failure is
reproduced and logged here and in VERIFICATION.md.

## Non-blocking observations (for the controller's file; none gates the verdict)

- **O-1 — Contexts pin lands on V1.** Artifact :68-69 cites "plutus
  Contexts.hs:247-250" for `txSignedBy`; those lines are the *V1* definition
  (pinned plutus c3077e3665ff V1/Contexts.hs:247-250). The source imports
  `Plutus.V2.Ledger.Contexts` (Crowdfunding.hs:74), where the *identical*
  definition sits at V2/Contexts.hs:223-227. The semantic claim is exactly right in
  both; if the revise lane touches the paragraph anyway, "plutus V2
  Contexts.hs:223-227 (identical at V1:247-250)" is the tighter pin. Observation
  only.
- **O-2 — Cross-language datum field order.** The karda datum record orders
  (deadline, collectionDeadline, owner, contributor); the unit's cabol/abas
  sections describe contributor-first shapes. Each language's ABI is its own
  artifact's contract and the karda shape is self-consistent and disclosed
  (source field order :84-88 then the payload :137); controller reconciliation
  owns any cross-language normalization. Observation only.
- **O-3 — Refund-side citation is outcome-exact; do not "fix" it in the revise
  pass.** The header's refund-fence derivation pins plutus `Interval.from`
  (Interval.hs:296-299,353-356) for what is literally `ValidityInterval.from` +
  `toPlutusInterval`; the wrapper reproduces `Interval.from` pointwise (verified
  above), so the pin is exact in result. F-1's correction concerns only the
  `interval`/Collect side, where the wrapper opens the upper bound.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `6cea7f0f…f0613` (matches the ask pin).
2. `shasum -a 256 <corpus Crowdfunding.hs>` → `1854906d…f2e45` (matches the ask
   pin and artifact header :6 / SOURCE.md :9).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…6153` (matches the style-guide pin).
4. `shasum -a 256 PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` (matches the
   style-guide pin).
5. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (matches VERIFICATION.md karda row).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route baseline control).
7. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true ("base is ancestor of HEAD").
8. Read in full: the artifact (175 lines); the corpus source Crowdfunding.hs (280
   lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
   sections/karda.md; the locked fixture; the Phase 8 Karda-actions text
   (constrType/field-type and checked-view passages); pinned plutus c3077e3665ff
   `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` (lowerBound :299,
   upperBound/strictUpperBound :286-288/:304-306, interval :341-345, from
   :353-357, contains :402-411), `V1/Contexts.hs:243-255` and
   `V2/Contexts.hs:223-227` (txSignedBy); pinned plutus-apps dbafa0ffdc1b
   `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs` (whole
   file, 111 lines — interval :66-70, from :72-76, toLowerBound/toUpperBound
   :98-106, toPlutusInterval :108-110); CU-154 `.karda` (W1 sibling, verified the
   same inclusive `>=` reading at :109-110 and its w1-r1 ACCEPT dossier); CU-012
   `.karda` (stated-arm precedent); CU-123/CU-135 `.karda` posture language
   (fail-closed precedent); w2-r1 sibling dossiers CU-008-karda and CU-012-karda
   (severity calibration for record-prose factual errors); corpus catalogue row
   CC-0136 (`contract_catalogue.jsonl`); vendored plutus-apps LICENSE (Apache-2.0);
   Vesting.hs:105-120 (the CU-154 helper pin); W2 authoring commit date
   (`git show -s 908fdbacc` → 2026-09-26).

## NOT checked / out of scope

- No dune build/make run (prohibited); the installed `karda` binary was present
  and reproduced the recorded diagnostic byte-identically.
- The datum-module product file (`CrowdfundingDatumV1`) does not exist in the
  repo; the module record is disclosed as an installed-module-set stand-in (the
  fixture's VestingDatumV1 convention) — reviewed as record prose only.
- Sibling artifacts (.abas/.cabol/.clog/.pascard) were not reviewed; their
  LIMITATIONS sections were read only far enough to note the shared "closed
  window" mischaracterization (F-1 unit-wide note) and the datum-order divergence
  (O-2). KRD-18 row-consistency is the controller's reconciliation.
- Translator self-report: not in the repo; not requested; not reconstructed.

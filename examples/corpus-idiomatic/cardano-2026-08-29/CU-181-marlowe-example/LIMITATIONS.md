# LIMITATIONS — CU-181-marlowe-example

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Barrier observation-list advance and per-observation fences are list data (CBL-25: no list-length intrinsic): state Constr 4 rejects ALL inputs keyed fail-closed after their expressed prefixes (choice equality/bounds, breach comparison, role, census, restatement, conservation for the early-repayment branch).
- Continuation state-tag verification gap (no probe returns an output's whole inline datum for data-constr-tag): every advancing arm (premium, repayment, S0/S1 advancing closes, report-to-exercise transition) rejects on the keyed leg after the full expressible prefix.
- Builder parameters (issuePrice, strike, ratio, barrier, fixing, maturity, settlement, currency, underlying, feed name/owner, investor) are pinned as disclosed WS placeholders, NOT datum-relocated: datum-carried parameters would make every equality leg attacker-vacuous (CBL-30(3) exception); instance/trust-model change.
- Investor and price-feed owner are pinned to Role parties; Address instances are not rendered (Address-shaped redeemer parties reject — stronger than the source for those instances).
- priceFeed is pinned to the Just branch; the Nothing manual branches (Options.hs:129 'Exercise Put'; Options.hs:366 'Barrier Breach') are recorded in the banner, not rendered.
- Fence order fixing <= observations < maturity < settlement is assumed; the both merge produces different trees for other orders and they are not rendered.
- As shipped (fence placeholders = 0) the terminal close arms are accept-leaning — weaker than the source there, and only there; decision-exact after instance constants are substituted.
- Delivery gaps on accepting terminal arms: payout-datum pin (rolesCurrency, role) unreadable; exercise strike receipt is min(balance, strike) with the balance unreadable; currency residue split between the OptionCounterparty receipt and the investor refund is sum-level; legs one-directional (>=) where exactness is unreadable.
- Role-token mint outputs go to the change address (Run.hs:1093) and are not pinned (off-chain choreography).
- One-redeemer-per-transaction pinning: source-accepted multi-input Marlowe transactions land in keyed-reject arms (stronger there; disclosed).
- Non-matching redeemer tags reject; the source errors the transaction on a non-applying input (ApplyNoMatchError, Semantics.hs:731; ApplyAllNoMatchError, :781-782), so this leg is decision-equivalent there, not stronger.
- Deliberate deviation from sibling wording: the CU-175 'role token at the payout address' delivery leg was NOT copied; delivery is pinned by money-at-payout only (Run.hs:1056-1059 verified).
- Parse and any compiler check NOT run — lane order prohibits builds/parsers; the controller verifies (A6 accepted-pending-route applies).

Lane uncertainties for the reviewer: License recorded exactly as the work order gives it (Apache-2.0); W7 rows include user-ruling promotions whose corpus license records are empty or copyleft — whether CC-0181 is such a promotion is the controller's record to confirm; disclosed, not inferred. purpose 'spending' follows the sibling Marlowe rows' A9 ruling (the module builds contracts; the subject rendered is the Marlowe spending validator carrying the MarloweData state output). The both-merge expansion of the two builders is hand-derived from line-verified pinned sources (ZeroCouponBond.hs, Options.hs, Common.hs, Semantics.hs, Types.hs, Scripts.hs, Run.hs — all read this session at commit 99f432d8ef9d); no execution was run (lane prohibition). Parse NOT run (prohibited); per A6 the locked forms are expected to fail the pre-lock route and the row should be marked accepted-pending-route. Reviewer stays 'queued'; I never self-accept.

## pascard

- barrierReverseConvertible (StructuredProducts.hs:120-175) is a disclosed dropped sibling subject: its variable-length observationDates list of per-date DownAndIn knock-in fences (Options.hs:342, :351, :362, :366) has no flat-enum carrier (PAS-15(9) lists).
- All four upper-bound time fences (fixing, maturity, settlement x2; Semantics.hs:623) dropped: no upper-bound validity predicate is evidenced — StartsAfter/StartsAtOrAfter would invert them; every arm is fail-open in the upper time direction and the Close timeout continuations are unenforceable.
- Exact-amount and into-account legs of all three deposit stages dropped (Semantics.hs:684-694 exact match; no value-received-by-script accessor, PAS-12).
- State threading unexpressible (PAS-15(3)): arms fireable in any order — face deposit without issue deposit, exercise without either bond deposit, underlying deposit without the exercise choice.
- Exercise decision semantics unenforced: choice value 0/1 (Options.hs:129, :170) and the oracle ValueGT in-the-money branch (Options.hs:132) have no carrier (no value-of-choice accessor, PAS-13; no if/then/else, PAS-15(5)).
- Token identities (currency, underlying parameters) uncarried — no token-identity form; ValuePaidToAtLeast carries no token, so payouts in any token satisfy the demands.
- priceFeed Just (oracle) instantiation unpinned: the artifact pins the Nothing manual-choice owner (Options.hs:129); the oracle-owned choice with 0..100000000000 bounds and ValueGT test (Options.hs:132, :186-189) is a recorded gap.
- Role-literal payees' payouts settle at the Marlowe role-payout address (Transaction.hs:147-153); the artifact demands them in the input-applying tx instead — disclosed realization deviation (no second program, PAS-01).
- Authorization substituted: datum-named key signatures replace Marlowe role-token presentation (Transaction.hs:167-171) — incommensurable trust model, disclosed per PAS-21(3).
- Marlowe state machinery (account bookkeeping, contract/state hash, merkleization) untranslated; the datum record is a campaign stand-in ABI [Constr 0 [investor, bondProvider, optionCounterparty, issuePrice, strike, ratio, maturity]], not the Marlowe datum.
- Payout demands widened exact-to-at-least (PAS-12) versus the source's exact balance-capped pays (Semantics.hs:607, :612) — recorded widening, never a silent tighten.
- fixing and settlement fence values not carried as dead datum fields (CU-171/CU-175 convention); only maturity is carried because it gates the exercise arm from below.
- Parse gate not run (the ask forbids parser/compiler execution; controller verifies) — the artifact is route-register PAS-17 shell 2 and expected to parse, but that is unverified in this lane.

Lane uncertainties for the reviewer: License recorded exactly as the ask pins (Apache-2.0); per the W7 makeup ledger (waves/W7-makeup-selection.md:10-11) CC-0181 is one of the two reviewer-confirmed fall-throughs, not a copyleft/empty-record promotion, and the value matches the sibling marlowe-cardano rows' accepted headers. Reviewer left `queued` per PAS-21(1); never self-accepted. Parse gate NOT run — the ask forbids running parsers/compilers; the controller owns `dune exec pascard -- parse`. Program name chosen MarloweExampleReverseConvertible (the rendered subject) because the unit slug CU-181-marlowe-example carries no contract qualifier; module-namesake MarloweExampleStructuredProducts is the alternative if the controller prefers it — reconcile per unit. The subject choice (rendering reverseConvertible, dropping barrierReverseConvertible) should be reconciled against sibling-language lanes for this row (PAS-20).

## adabasic

- Model-translation track: the source is a Marlowe contract-constructor module, not a hand-written Plutus validator; rendered as a locked-surface spending stand-in per the CU-169/CU-175/CU-182 W6 precedent.
- Both constructors render into ONE validator; CASE BarrierObservation is offered only by barrierReverseConvertible — disclosed in the provenance notes.
- All five input classes fail closed (REJECT ladder): the artifact is strictly stronger than the source — it accepts nothing; CASE labels are stand-in names for IDeposit/IChoice classes.
- Role-token authorization inexpressible (no role construct); no signer gate rendered — a Ctx.Signers gate would swap role authorization for signatures (FAM-2/ABA-16, CU-146 rule); the investor party's form is itself a parameter.
- No USES/DIM: the Marlowe state datum (accounts, choices, minTime, merkleized continuation) cannot be carried by a locked-surface schema; deposit exact-match, choice bounds/values, and stage discrimination ride the redeemer payload (LD-A4 bare selection only).
- All four pays (issue price out, face value in, strike swap, underlying delivery) and the continuation advance need value/output access the surface does not expose (ABA-08/ABA-20).
- All fences are constructor parameters (the module pins no amount/time literal); timeout gates documented, not rendered — no sanctioned constant-literal spelling exists (ABA-16/FAM-2; CU-169 rule), so the one expressible family (Ctx.ValidityStart < fence, strictly per Semantics.hs:620-630) is recorded, not spelled.
- Role-payout redemption boundary (second spending validator) is a recorded gap; no minting boundary exists in this module.
- Parse route (dune exec adabasic -- parse) intentionally not run by this lane; verification is the controller's checklist A5/A6 with the queued review.

Lane uncertainties for the reviewer: License recorded verbatim as Apache-2.0 per the work order; the W7 makeup ledger (waves/W7-makeup-selection.md:60) records CC-0181 as "Apache-2.0 (fall-through)" — a reviewer-confirmed fall-through, not one of the copyleft/empty-license promotions — but the user-ruling caveat was applied as instructed. Parse route not run: lane law forbids running builds/parsers, so locked-surface conformance rests on checklist A5/A6 with the queued senior review (reviewer: queued; never self-accepted). No sibling-language CU-181 artifact exists yet — this lane is first — so cross-language consistency is the controller's reconciliation. Dependency files (ZeroCouponBond.hs, Options.hs, Common.hs) were read from the pinned repo for composition accuracy but are not pinned to this unit. All cited Marlowe V1 semantics line numbers were re-verified by me at the pinned commit (marlowe/src/Language/Marlowe/Core/V1/Semantics.hs).

## karda

- No input/redeemer dispatch on the locked surface (KRD-15(4)): the zcb deposit arms, the put exercise choice and the barrier observation choices collapse into one redeemer-blind body serving all arms of both contracts.
- Only the effective lower-bound validity view exists (KRD-15(5),(6)): every arm's choosability fence is upper-bound (endTime < timeout, Semantics.hs:623) with no spelling on this surface.
- Contradicting fences across arms (upper-bound choosability vs inclusive lower-bound timeout continuations, Semantics.hs:623/627): no single sound fence exists; recorded per the CU-135/CU-145 contradicting-fences pattern.
- All parameters (issuePrice, strike, ratio, barrier, fixing, maturity, settlement, observationDates, price-feed ChoiceIds, parties) are datum-carried contract-AST configuration (marloweContract, Semantics.hs:424) with no policy carrier here.
- Role-token authorization (deposits by Role BondProvider, choices owned by OptionCounterparty roles) rests on transaction value reads (Safety/Transaction.hs:167-175, 241-247) - unsanctioned traversal.
- Source states no payment-key signature anywhere - no signer leg exists to state (the CU-135 no-signature finding).
- Deposit exact-match, choice bounds/equality, oracle ValueGT comparisons, Pay/account updates, both merge and re-lock are interpreter machinery over the datum AST (Semantics.hs:683-705, Common.hs:9-23, Safety/Transaction.hs:147-155) - unsanctioned.
- MarloweData field types (MarloweParams, State, Contract AST) have no attested locked spellings - product datum library implementation contract, gaps recorded (only PubKeyHash/POSIXTime attested).
- Validator parameter rolesCurrency (Semantics.hs:430) has no locked construct - recorded gap, not relocated, not left unresolved (KRD-19(3)); already datum-carried in the source.
- Posture KRD-17(b) fail-closed: body is 0b; net acceptance relation strictly stronger - rejects every transaction, accepting nothing the source accepts and nothing it rejects.
- The module's builder code (parameterized Contract constructors with ZeroCouponBond.hs/Options.hs/Common.hs) is host-language library code with no on-chain representation here; the doc-comment payoff figures (hs:28-70) are illustrative, not rendered as constants.
- Syntax route check NOT run (ask forbids parsers/compilers; base route rejects the locked surface per the style guide A6 note) - controller verifies at the wave gate.

Lane uncertainties for the reviewer: First lane on the unit: no karda sibling existed; .abas/.pascard siblings appeared concurrently mid-session (other lanes), so cross-language consistency is pending controller reconciliation. Posture follows the W6 same-repo Marlowe karda precedent (CU-169/CU-171/CU-182 all 0b fail-closed); a reviewer preferring gates-only (rung a) would change the posture. One policy lambda serves both source contracts (identical datum type and posture); two separate artifacts per decision path (KRD-15(4)) is the disclosed alternative left to controller structuring. W7 promotion caveat: license recorded exactly as given in the ask (Apache-2.0), promotion disclosed per the license caveat. Parse/syntax route NOT run: the ask forbids parsers/compilers; per the style-guide verification note the base route rejects the locked surface, so the cell targets accepted-pending-route (A6) with controller re-verification at the wave gate.

## cardalog

- All 14 legs fail-closed (CLG-17b): every clause rides no-clause carriers - net acceptance stronger than the source, rejecting every context including every context the source accepts.
- Role-token authorization (Role "BondProvider" :100, Role "OptionCounterparty" :111/:165, free Investor Party) has no token-custody relation; tx_signer/2 has no faithful target and no signature requirement was invented.
- EQUAL-matched deposit custody (issuePrice, face=strike, ratio underlying; Semantics.hs:685) unexpressible - no input/own-output value reads attested on this surface.
- Marlowe internal pays (issue price to BondProvider; strike to the buyer; underlying to the investor) are role payouts with no pkh-keyed tx_output/2 target; amount-only partial match declined (CU-123/CU-135/CU-145 precedent).
- Stage relocks advancing the contract UTxO's own datum are unexpressible - no own-output relation (CU-212 record).
- Chosen choice numbers are uncarried (no redeemer payload channel): the exercise-vs-expire branch (choice 0/1; price > strike) and knock-in-vs-continue branch (price vs barrier; breach 0/1) ride outcome carriers; choice ids/bounds ([0,1], [0,100000000000]) and inBounds (Semantics.hs:696) are unspellable.
- All timeouts, amounts, tokens, barrier and observation dates are free source parameters: only clause-read fences relocate to datum fields (resolved merged min, Common.hs:17 - no min/2 spelling, CLG-15); investor party, tokens, strike, ratio, barrier, dates and price-feed id left uncarried; no literal fabricated (CLG-10/CLG-19).
- The redeemer tag alphabet (Constr 0-11) is a lane-chosen model encoding; the source pins no redeemer form at all (no driver, unlike the W6 yaml siblings).
- Observation-sequence narrowing: no list-typed datum field exists, so remaining observation dates and knock-in sub-state are not datum-carried; the fold (Options.hs:342) collapses to tag-level coverage with a gapped advance carrier.
- The source pins no parameter ordering (fixing/maturity/settlement/observation dates); no relation between stages' fence fields is asserted; the fence-edge class (interval-end vs start tests, Semantics.hs:623/:627) is disclosed, not silently resolved.
- The coupon/premium is off-chain in the source (docstrings :20-21, :69-70) - it is no contract leg and was not translated.
- Timeout-close paths (every timeout in both shapes falls to Close) carry no tag and no clause (CU-169 no-close-tag convention); they are covered by the fences and the fail-closed posture.
- Accepted-pending-route per A6: locked-surface forms; this lane ran no builds, parsers or compilers per the work order (`dune exec cardalog -- check` NOT run) - the controller verifies.

Lane uncertainties for the reviewer: CC-0181 is a W7 makeup row: a reviewer-confirmed fall-through (T-27 fragment-only ESCALATE, upheld at t31), NOT an empty/copyleft promotion - the catalogue license record is Apache-2.0 and was recorded verbatim; the promotion caveat is disclosed for completeness per the work order. Subject ruling: both source constructors are rendered in one module (they share the zcb leg verbatim and are one instrument over one spending validator); the CU-134 strongest-single-script rule was not applied to drop reverseConvertible - the barrier-only alternative is disclosed in the header for the senior reviewer. The redeemer tag alphabet, the datum module structured_product_state_v1, and the resolved-merged-fence field semantics are lane-declared model encodings (A6 pending-route) because the source pins no redeemer form and no concrete constants at all. Reviewer field carries "queued"; no check route run (work order forbids builds/parsers; controller verifies).

# LIMITATIONS — CU-062-payment-subscription

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Spending purpose unrendered (LD-C3 one-ScriptInfo rule): Extend/MerchantWithdraw/Unsubscribe/SubscriberWithdraw reject at the boundary decode; recorded as the dropped alternative with its gating-gap census in the banner.
- Init arm fails closed after the expressible prefix (CBL-28 rung b): subscriber party-token leg (validation.ak 130-139; CIP-68 name swap, common/utils.ak 4-18, cip68.ak 4-8) has no locked spelling.
- Init arm: service-token membership in the reference input's value (validation.ak 141-146) has no reference-input value probe — covered by the rung-b reject.
- Init arm: installment schedule fold (payment-multi-validator/utils.ak 21-35) needs list traversal/length; no list intrinsic (CBL-25) — covered by the rung-b reject.
- Init arm: output-value asset-set enumeration (validation.ak 167-197) has no value-key enumeration; amount legs expressed, enumeration half covered by the rung-b reject.
- Time tick: tx-valid-to returns the normalized finite upper bound (open u-1, CU-089 basis) vs the source's raw Finite bound (validation.ak 24-27) — exact on closed bounds, one tick weaker on open upper bounds; infinite bounds reject in both.
- count-tx-outputs-at-script == 1 census is stronger than the source's indexed output selection where a second script output exists (the CU-064/CU-007 stand-in corner).
- Init redeemer's three selection indexes are bound and documented only; the consuming probes are address-keyed stand-ins (the CU-061 bind pattern).
- WS-SERVICE-HASH/WS-ACCOUNT-HASH (validator parameters service_policy_id/account_policy_id) and WS-OWN-HASH (own hash as at-script address key) are CBL-30(3) disclosed placeholders; they gate the Init arm's address-keyed reads only — unresolved, the Init arm and every non-minting invocation reject (fail-closed, the CU-023/CU-040 posture); the Terminate arm consumes no placeholder and is operational as shipped. — R4-P2 (2026-10-13): the two policy-id placeholders (service/account) are external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; WS-OWN-HASH is the script's own hash — this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Datum byte fields read into canonical PIC X(28)/X(32) widths (CU-092/CU-010 convention); longer runtime bytes fall outside the declared widths.
- ServiceDatum penalty fields 3-5 unread: penalty legs (penalty_fee_policyid/assetname/fee) live only on the dropped spending purpose (Unsubscribe).
- Aiken test module (lib/payment-subscription/tests/) is harness, not on-chain policy; not translated.
- License recorded exactly as given (Apache-2.0) per the ask's W7 ruling caveat; the user-ruling promotion and its empty/copyleft corpus-license record are disclosed here for the controller's registry.

Lane uncertainties for the reviewer: Subject choice (minting entry) follows CU-092's dual-purpose rule and the CBL-28 ladder: a spending render would fail closed in all four arms (party-token names are runtime CIP-68 prefix swaps with no bytestring drop/concat; no reference-input value probe; no list traversal), while the minting render decides TerminateSubscription exactly — but the same-repo sibling CU-061 chose the spending entry, so a reviewer may weigh the choice differently; the drop is disclosed in the banner, not silent. CURRENT-POLICY-ID as a (policy,name) probe operand, PIC X(12) VALUE "subscription" as a probe operand, and multi-line COMPUTE/WHEN-binds are compositions of attested forms not verbatim in a single prior artifact (flagged for review). No parse/compile was run (forbidden; controller verifies) — surface conformance was checked statically only.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. The whole Aiken multi-validator is one PasCard script: the mint handler (InitSubscripton is validate_initial_subscription at payment-multi-validator/validation.ak:96-211, TerminateSubscription is validate_terminate_subscription at payment-multi-validator/validation.ak:214-220), and the spend handler (Extend, which checks additional_intervals, is validate_extend_subscription at payment-multi-validator/validation.ak:223-312, MerchantWithdraw with Payment and Penalty datums is validate_merchant_withdraw at payment-multi-validator/validation.ak:315-480, Unsubscribe is validate_unsubscribe at payment-multi-validator/validation.ak:483-604, SubscriberWithdraw is validate_subscriber_withdraw at payment-multi-validator/validation.ak:607-686), all dispatching through `case Ctx.ScriptInfo of Minting / Spending`; every other purpose has no arm and fails closed like `else(_) { fail }` (payment-multi-validator.ak:146-148). the validator declaration of service_policy_id and account_policy_id (payment-multi-validator.ak:13-14) makes them script parameters bound from the sidecar r37-batteries/CU-062.params.json, never source literals. Rendered in full: list.at as an exact selector (a negative or out-of-range index rejects), quantity_of (absent counts as 0), the payment-value fold with the fee quantity (payment-multi-validator/validation.ak:50-93, :167-197), the installment foldr as an exact right-to-left fold that carries the mismatch value -1 on (payment-multi-validator/utils.ak:21-35, :81-95), list.drop/list.take for MerchantWithdraw (payment-multi-validator/validation.ak:415-434), the finite validity bounds read from the raw Interval with the closure unread (payment-multi-validator/validation.ak:24-32), the CIP-68 prefix swap (common/utils.ak:4-18), the Unsubscribe fork and the SubscriberWithdraw datum union. Battery r37-batteries/CU-062.json: CLAIM-VERIFIED FAITHFUL, 259 rows (47 accepts, 212 rejects) at default and -O1, no disclosed divergence row; the wire shapes come from the CardaLog w3d3 battery of the same unit and every verdict was re-read against validation.ak, utils.ak and types.ak.
- Datum encoding (exact original wire shape, not a consumed subset): the spending datum of every accept row is the original PaymentValidatorDatum (common/types.ak lines 51-54, read through `expect Some(datum) = datum_option` in the spend handler), Payment as Constr 0 [PaymentDatum] or Penalty as Constr 1 [PenaltyDatum], one field each, with PaymentDatum as Constr 0 [service_ref_tn, subscriber_ref_tn, start, end, original_end, installments] and PenaltyDatum as Constr 0 [service_ref_tn, subscriber_ref_tn]; the artifact binds the same one-field wrappers (records TPayWrap Constr 0 and TPenWrap Constr 1), so no row datum is narrower or wider than the original type. The corpus checker's Aiken extractor does not parse positional constructors such as `Payment(PaymentDatum)`, so it cannot derive this type from the fetched originals; the shapes above were read from common/types.ak at the pinned commit.
- Disclosed (lane w3d3): datums, redeemers and the ServiceDatum are exact-arity typed casts, like Aiken's expect; asset names are read as Bytes (Aiken casts no length); the CIP-68 constants 000643b0/000de140 (length 4) are the CIP-68 standard values because common/cip68.ak is not in the fetched cache. The arms are shaped to stay under the evaluator nesting limit (fused input passes, two-accumulator selectors): the deepest arm, MerchantWithdraw, nests 978 of 1024 levels and the whole program compiles in about two minutes.
- (retired form, superseded w3d3) Lane l88 r27 (batch C5, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22 four-arm
  fail-closed body was vacuous: it rejected every source-shaped spend,
  including the source-accepted Extend and MerchantWithdraw flows the
  r27 battery CU-062.prefail names (value-proven on source-shaped data at
  default and -O1).
- (retired form, superseded w3d3) All four spend branches (Extend/MerchantWithdraw/Unsubscribe/
  SubscriberWithdraw, payment-multi-validator.ak:48-144) turn on
  reference-token possession (subscriber user token, service-owner token,
  payment token, service token quantity == 1) plus index-addressed
  input/output continuation checks — no token-membership predicate exists
  (PAS-15(12)), no index-addressed access (PAS-15(6)/(8)), no
  value-composition folds (PAS-15(11)/(12)).
- (retired form, superseded w3d3) Honest guard: require(SubscriptionTokensHeld(ctx.TxInfo, ctx.Redeemer))
  spells the shared token-possession core every spend branch demands
  (validation.ak). SubscriptionTokensHeld has no surface predicate, so
  check/compile refuse located [PASC-EP-E008] naming it (the redeemer
  stands in as the shape placeholder — it carries the source's
  input/output indices; no key is fabricated, PAS-21(3)).
- (retired form, superseded w3d3) The Unsubscribe StartsAtOrAfter fence stays unrendered with the refusal
  (it authenticates nothing alone — recorded decision, unchanged).
- (retired form, superseded w3d3) Net acceptance relation vs source: the unit accepts nothing (no artifact
  ships); the recorded cost is the subscription lifecycle's liveness.
  Review sets the posture (PAS-19).

- (retired form, superseded w3d3) Subject: spend arm rendered only; mint arm (InitSubscripton payment-multi-validator/validation.ak:96-211, TerminateSubscription :214-220) unmapped — one file is one single-purpose program (PAS-01/PAS-17; CU-092/CU-113 disclosure).
- (retired form, superseded w3d3) All four spend branches fail closed via SignedBy(56-zero nobody placeholder) — the source has no signers (authorization is token possession); net relation strictly stronger; the whole subscription lifecycle is unreachable (liveness loss; PAS-19(b), CU-103 mechanism). [CAP:MINT]
- (retired form, superseded w3d3) Unsubscribe's expressible fence (original_subscription_end <= lower-bound time; StartsAtOrAfter family current_time tx_time_lowerbound, payment-multi-validator/validation.ak:551-553) deliberately not rendered — alone it would admit unauthenticated post-end extraction of the payment UTxO's remaining fee value.
- (retired form, superseded w3d3) Unsubscribe's after-end-or-inactive vs penalty fork is an if/else (payment-multi-validator/validation.ak:555) — PAS-15(5) gap; the penalty-output regime (script-address output, value >= penalty_fee) unexpressible.
- (retired form, superseded w3d3) Validator parameters service_policy_id/account_policy_id dropped — no parameterized-validator form and no PolicyId/ByteArray datum carrier (PAS-21(3), PAS-15(10)); not fabricated as literals.
- (retired form, superseded w3d3) Datum PaymentValidatorDatum variants Payment/Penalty with payloads undeclarable (PAS-15(3)); datum record not declared (CU-103 no-landing-place wording); AssetName fields and installments List<Installment> have no type (PAS-15(9)/(10)); missing/malformed-datum rejection (validator :54) not carried. [CAP:DATUM-NESTED] [CAP:DATUM-LIST]
- (retired form, superseded w3d3) Redeemer payloads (input/output indices, additional_intervals, installments_withdrawn): fields bind via constr (CU-022 precedent); the operands stay unread — installment counting needs arithmetic [CAP:ARITH], index and interval uses need input enumeration [CAP:INPUT-ENUM] (PAS-15(3), PAS-13).
- (retired form, superseded w3d3) All token-possession legs (subscriber user token, service-owner token, payment token, service token quantity == 1) inexpressible — no token-membership predicate (PAS-15(12)) [CAP:MINT].
- (retired form, superseded w3d3) Index-addressed input/reference-input/output access, value-composition folds (calculate_service_fee_in_value payment-multi-validator/validation.ak:50-93), fee/installment arithmetic (payment-multi-validator/utils.ak:3-103) and datum-equality checks inexpressible — PAS-15(6)/(8)/(11)/(12); PAS-12 bars manual output scans. [CAP:INPUT-ENUM] [CAP:REF-INPUT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH] [CAP:LOOPS]
- (retired form, superseded w3d3) Mint/burn value inspections (mint == one "subscription" token payment-multi-validator/validation.ak:199-200; exact -1 burn :214-220) inexpressible — MintsExactlyOne/AuthoritySpent deliberately not reused (would fabricate or twist; PAS-11; CU-092/CU-103 wording); no negative-quantity form. — R4MV (2026-10-13): the exact-quantity form landed (Context.Tx.MintsAssetExactly(symbol, token, quantity), PAS-27 — any sign, the exact -1 burn included, quoted-hex token spelling); the row's standing blockers are the mint arm's purpose split (PAS-01: the mint arm is a second program) and the spend branches' token-possession legs (PAS-15(12)), so the artifact's fail-closed posture is unchanged.
- (retired form, superseded w3d3) Init’s subscription_start >= validity-upper-bound fence stays unrendered against the datum start (PAS-10). The payment_tokenname const is “subscription” (payment-multi-validator/validation.ak:22). It stays outside the evidenced AssetName carrier register [CAP:MINT]
- (retired form, superseded w3d3) Source Penalty-datum arms Extend and Unsubscribe return False have no datum-variant dispatch to mirror. source arms (payment-multi-validator/validation.ak:310), Unsubscribe :602 return False has no datum-variant dispatch either; their rejection is subsumed by the fail-closed posture. [CAP:DATUM-NESTED]
- (retired form, superseded w3d3) Source constructor spelling InitSubscripton (sic). InitSubscripton (sic, types.ak:57), preserved in citations, not corrected.
- (retired form, superseded w3d3) Parse gate (dune exec pascard -- parse) not run — barred for this lane (no parsers/compilers); the controller verifies.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: License: Apache-2.0 recorded verbatim per the W7 work order; the snapshot's .corpus-provenance.json records license_files: [] (empty), so this is the user-ruling promotion the ask discloses — not independently verified from the repository. Subject choice: the mint arm held the surface's one renderable guard (Init's exact-one mint, CU-092 MintsExactlyOne style), but under the W4 posture law (PAS-19(b), CU-103) Init's remaining conjuncts force fail-closed there too, so I chose the spend arm as the row-subject (lifecycle, datum carrier, 4 of 6 redeemers); the controller should reconcile with sibling-language lanes per PAS-20. Unsubscribe is a judgment call: a reviewer could prefer rendering the StartsAtOrAfter fence alone (PAS-19(a) with residual fail-open, CU-157 HarvestRewards style); I took PAS-19(b) because the fence authenticates nothing. Parse gate not run (barred for this lane).
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 4-arm constr dispatch. Verdict battery pairs-3.json CU-062 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 17 contexts.
## adabasic

- Wave 3d-3 state: FAITHFUL. 259-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 47 accept/accept, 212 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Payment MULTI CONTEXT Ctx`, a MINTING arm and a SPENDING arm; an unmatched purpose fails closed, payment-multi-validator.ak:146-148) through the shared `Cardano_ir` lowering. The validator parameters service_policy_id and account_policy_id (:13) are the PARAMETERs ServicePolicyId and AccountPolicyId bound from a sidecar.
- Data: PaymentDatum, Installment, PenaltyDatum, PaymentValidatorDatum, ServiceDatum (with its Bool), MintPayment and SpendPayment are strict typed decodes in the original wire shape (types.ak:32-104); the raw validity interval is read through a Constr 0 Span (finite upper bound for InitSubscripton, finite lower bound for MerchantWithdraw and Unsubscribe, closure unread, as validation.ak:24-32 does). Indexed `list.at` reads are scans with the redeemer index (an out-of-range or negative index rejects).
- Mint (payment-multi-validator.ak:14-46): InitSubscripton (validation.ak:96-211: subscriber and service tokens, active service, payment output at Script(own_policy) with an inline Payment datum, start not before the validity upper bound, the length, original end and installment schedule, the exact output value shape and the single +1 `subscription` mint) and TerminateSubscription (validation.ak:214-220, the single -1 mint). Spend (:48-144): Extend, MerchantWithdraw (Payment and Penalty datums), Unsubscribe (free exit and penalty exit) and SubscriberWithdraw (validation.ak:223-686).
- The installment folds (utils.ak:21-35, :81-95) are evaluated exactly, from the last element to the first, including the restart at -1 after a mismatch; a value-shape fold latches on the first bad entry as the source does.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: the CIP-68 prefixes (cip68.ak: reference 000643b0, user 000de140, length 4) are outside the fetched bytes and read as the standard CIP-68 labels; the cast depth of an unread malformed datum field (Aiken `expect` on a list of installments or an unused ServiceDatum field) is read as full.

## karda

- Minting purpose has no entry: a minting combinator is sanctioned on the locked extension list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no entry (recorded gap stands, CU-084/CU-201/CU-095 no-export posture) — re-derivation against the landed boundary is open, not pursued in this lane.
- Mint redeemer dispatch (InitSubscripton [source spelling] / TerminateSubscription, types.ak:56-63) unexpressible — in-policy constructor dispatch is pre-lock only (KRD-15(4)).
- tx`mint view and ledger-supplied own_policy id unexpressible (KRD-15(6)) — both mint legs' mint checks kept as contract.
- tx_time_upperbound (validation.ak:24-27) has no documented checked view; only the effective lower bound tx[`validity;`from] is sanctioned (KRD-15(6); CU-149 finding) — the init start >= upper-estimate fence kept as contract.
- Inputs/reference_inputs/outputs views, positional list.at under expect, and quantity_of value inspection unexpressible (KRD-15(5)) — all token-count and value-fold legs kept as contract.
- Another utxo's inline datum (service reference input, continuation outputs) unexpressible (KRD-15(3)/(5)).
- Script(own_policy) credential construction/equality unexpressible (KRD-15(5)) — spent-input and payment-output address legs kept as contract.
- 'subscription' byte-array literal and CIP-68 prefix concat/drop byte forms (common/utils.ak:4-18) have no locked spelling (KRD-12, KRD-15(1)) — token-name constant documentation-only. — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); the concat/drop fragments landed (bytes[`concat]/[`slice]); the 'subscription' literal stays the KRD-12/FAM-2 open decision. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Spend redeemer dispatch (four-constructor SpendPayment, types.ak:65-90) has no carrier — the locked policy receives no redeemer (KRD-15(4)/(6)).
- Datum constructor dispatch (Payment/Penalty, types.ak:51-54) unexpressible (KRD-15(4)) — the module owns the two-way distinction; the declared datum is a single-tag record, a recorded deviation from the two-constructor sum (CU-142 wording).
- Datum field spellings: byte-array token names, bare-integer amounts, list-of-Installment records unattested — module record owns them (CU-094 convention); only the POSIXTime time fields use an attested spelling.
- No expressible leg in any spend arm: the shared prelude (spent-ref equality against a redeemer-carried input index — a reference the combinator ignores; credential equality; quantity-1 token counts) and all arm bodies are traversal/value/mint logic (KRD-15(5)/(6)) — posture KRD-17(b) fail-closed 0b with export.
- Unsubscribe branch selector original_subscription_end <= lower bound (validation.ak:551-553) would spell but is arm-conditional; rendered unconditionally it would state a rule no arm makes — recorded, not rendered (no-surrogate law).
- Arm-internal folds over installments (claimable_at/claimable_amount chains, validation.ak:425-434, utils.ak:21-35, 81-95) unexpressible — no list traversal on the surface.
- Arms contradict redeemer-blind (Unsubscribe-no-penalty/SubscriberWithdraw burn the token vs Extend relocking it; MerchantWithdraw fee falls vs Extend fee rises), so no sound unconditional policy exists — the CU-142/CU-149 rule.
- Net acceptance relation: spending strictly stronger (rejects every transaction, accepts nothing the source accepts); minting has no entry — no acceptance domain to compare, the absence is the recorded gap (CU-095 wording).
- Validator parameters service_policy_id/account_policy_id not relocated (would reshape the source datum and buy no enforceable check) and given no placeholder literals — documentation-only contract parameters (KRD-19(3); CU-149 disposition). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- License promoted by user ruling (2026-09-23) over an empty corpus license record; Apache-2.0 recorded exactly as ruled, never corpus-verified.
- A6: locked-form artifact accepted-pending-route; the check route was not run by this lane (forbidden by the ask) — the controller verifies at the integration gate.

Lane uncertainties for the reviewer: License: the corpus license record is empty (.corpus-provenance.json license_files: [], no license file in the pinned snapshot); Apache-2.0 is recorded verbatim per the ask's W7 user-ruling promotion (CC-0062 promoted 2026-09-23, W7-makeup-selection.md:44) — disclosed here as the caveat requires; it is a ruling value, not corpus-verified. Datum module PaymentValidatorDatumV1 is assumed resolvable from the installed module set like the fixture's VestingDatumV1 (the CU-094/CU-142 convention); I could not verify the installed set (no builds/parsers allowed). Purpose field: no build command pins one purpose, so the dual value orders the endpoints as authored (mint first), following CU-113. The syntax route was not run by this lane (forbidden by the ask); the artifact carries the A6 accepted-pending-route note; the controller verifies at the integration gate.

## cardalog

- No attested minting-purpose constructor on the locked surface: both mint legs (InitSubscripton validation.ak:96-211; TerminateSubscription :214-220) are unrenderable and fail-closed (CU-005/CU-037/CU-061 record).
- All four spend legs fail-closed (CLG-17(b)): every body guard is a CLG-15 gap - token/value quantities, Script(own_policy) credential equality, positional list.at lookups, own-input identity, ServiceDatum reach, installments folds, fee-delta arithmetic, tx-mint burn reads, negation/disjunction.
- Entry payment_spend/1 carries zero clauses; the four tag facts have no selecting clause - net acceptance strictly STRONGER than the source (every source-accepted context rejected, nothing source-rejected accepted).
- Redeemer payloads (input/output indices, additional_intervals, installments_withdrawn) are unreadable - no redeemer-pattern head form on the locked surface (CLG-15; CU-019/CU-061 precedent).
- Validator parameters service_policy_id/account_policy_id neither relocated to the datum nor fabricated as literals (CLG-19.3, CLG-10; no expressible call site).
- Datum module payment_validator_datum_v1 imported but bound in no head: schema modules are not resolvable products at the base commit (CLG-15 last row; CU-019/CU-025/CU-061 treatment).
- Source time fences (upper-bound estimate validation.ak:24-27/:150; lower-bound reads :29-32 used at :424/:431 and :551) are not spelled - every fence lives in a gapped leg; no tx_validity_start/2 call and no traversal_bound declared (LD-D2 unused-bound located error).
- Constant "subscription" (validation.ak:22) and CIP-68 prefixes (cip68.ak:3-9) recorded in prose only - no orphan facts with no consumer (dead-policy-surface avoidance, documented in header).
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact lines 200-211) used for the four tag relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (`dispatch.clog:7`) — pending-route with the whole artifact.
- Locked-form artifact accepted-pending-route (A6): the check route was not run by this lane (forbidden by the work order) and is documented to reject the locked fixture surface (HARNESS.md baseline 2026-09-22; controller verifies).

Lane uncertainties for the reviewer: License: the pinned tree's corpus provenance record is empty (license_files: [] in .corpus-provenance.json); Apache-2.0 is the controller's W7 user-ruling value recorded verbatim per the license caveat - a promotion disclosure, not a source-tree fact. Datum module spelling payment_validator_datum_v1 follows the corpus <datum-type>_v1 convention (CU-061's multisig_datum_v1); no resolvable schema product exists at the base commit to confirm it (CLG-15 last row). Constr tags (Extend=0..SubscriberWithdraw=3) follow Aiken declaration order as CU-061 recorded; per-unit cross-language consistency is controller-owned (sibling .abas artifact not consulted - one lane, one artifact). The cardalog check route was NOT run: the work order forbids builds/parsers; route verification is controller-owned, and the route is documented to reject this locked surface anyway (A6 accepted-pending-route).


## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #3: - Init arm: service-token membership in the reference input's value (validation.ak 141-146) has no reference-input value probe — covered by the rung-b reject.
- pascard #9: - Index-addressed input/reference-input/output access, value-composition folds (calculate_service_fee_in_value validation.ak:50-93), fee/installment arithmetic (utils.ak:3-103) and datum-equality checks inexpressible — PAS-15(6)/(8)/(11)/(12); PAS-12 bars manual output scans.
- adabasic #4: - Indexed input/output/reference-input access and spent-UTxO resolution by output reference have no context projections (ABA-08) — every leg's transaction inspection is gapped.
- karda #5: - Inputs/reference_inputs/outputs views, positional list.at under expect, and quantity_of value inspection unexpressible (KRD-15(5)) — all token-count and value-fold legs kept as contract.
- karda #6: - Another utxo's inline datum (service reference input, continuation outputs) unexpressible (KRD-15(3)/(5)).

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. Extend, MerchantWithdraw, Unsubscribe, and SubscriberWithdraw hinge on redeemer-carried indexes, reference inputs carrying service/user tokens, continuation Payment/Penalty datums, installment folds, fee-value deltas, and own-policy burns -- all outside the sanctioned views; the artifact is replaced by a refusal. Battery CU-062-payment-subscription.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-062-payment-subscription.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 PaymentExtendAdvancesSubscription).

# LIMITATIONS — CU-115-teddyswap-uada

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Subject choice (LD-C3/CBL-29, the CU-060/CU-113 idiom): only the rewarding arm (uada.py:163-213) renders; minting (138-145) and spending (147-162) purposes reject at this boundary's decode — total (reject-all) on those subjects.
- Mint cardinality leg (util.py:145, len(mint[policy])==1) unrenderable — no mint-map-size probe; a second token minted under the own policy passes here where the source rejects (fail-open corner).
- Mint key-existence semantics (util.py:144 dict subscript asserts presence) lost — value-of-mint-asset returns 0 for an absent entry; expected_diff==0 with no mint entry accepts here and errors in the source (fail-open corner).
- Auth-NFT gate (uada.py:187-189 token_present_in_output) unrenderable — no reference-input asset probe; parameter_auth_nft_policy_id has no remaining consumer and is not relocated at all (CU-060 pyth_id convention; no fabricated policy-id literal).
- Fee-params addressing changed: read from the FIRST reference input at the auth script's hash (WS-AUTH-SCRIPT-HASH, VALUE SPACES placeholder, CBL-30(3)) instead of the redeemer-indexed input; parameter_auth_nft_ref_utxo_index is bound but its positional use is dropped. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — AUTH-SCRIPT-HASH as a declared leading Data binder with the auth script's hash applied from the sidecar (another script's hash is configuration); the redeemer-indexed addressing change and the dropped positional index use stand as recorded deviations; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Hash-resolved fee datums (resolve_datum_unsafe via tx_info.datums, opshin prelude:80-82) error here — the probe requires an inline datum (fail-closed narrowing).
- Payout amount leg (uada.py:114-116) weakened positionality: count-tx-outputs-at-address-with-lovelace-at-least accepts any output at the treasury address holding the fee, not specifically the indexed payout output (fail-open on that leg only; address and datum legs stay positional).
- Negative treasury_payout_tx_out_index rejects here; the Python subscript (uada.py:111) would wrap to the last output (fail-closed deviation; CU-083's list.at treatment does not carry over).
- StakingHash/StakingPtr assert (util.py:30) has no V3 counterpart — V2->V3 translation: StakingCredential wrapper removed by the ledger (the V3 Credential, Constr 0|1 [28-byte hash], has no pointer arm); the artifact takes the credential's field 0 arm-agnostically (CU-083 no-fabrication rule: neither wire tag pinned).
- Spending arm's unique-NFT leg (159-162) and minting arm's withdrawals-map membership leg (70-80) dropped with their purpose subjects.
- Fee-ceiling division semantics (W7 r1): the ceil_fraction transliteration (uada.py:91-96; opshin std/fractions.py:247-248), spelled (num*volume + den - sign(den))/den, is exact only under floor division; COMPUTE / truncates toward zero since 2436e9356 (DEF-A-01, after this artifact's base pin 2c2700dcc), so for a negative numerator or negative denominator with an inexact quotient the spelled form can overshoot the true ceil by 1 — expected_fee is then at least the source's, i.e. strictly fail-closed (accepts a subset, never a superset); exact for all non-negative fractions.
- As shipped (unfilled auth placeholder) the artifact accepts nothing (fail-closed, the CU-083 as-shipped posture); deployment must fill the parameter-auth validator's 28-byte hash.
- Net acceptance relation (deployed, hash filled): weaker than the source on the recorded fail-open corners (mint cardinality, zero-diff missing mint entry, payout-amount positionality, auth-NFT gate), stronger on negative payout indices, hash-resolved fee datums, and the fee-ceiling overshoot for negative fractions (fail-closed COMPUTE / truncation since 2436e9356); as shipped it accepts nothing.
- Flagged for review (unexercised compositions of attested forms): redeemer-derived PERFORM bound (WS-PAYOUT-TARGET); data-equals on whole Address/OutputDatum payloads; x"" zero-length operands feeding sum-*-at-script; nested IF/REJECT inside the counted walk.
- No parse/compile/check run — forbidden by the work order (controller verifies); artifact is accepted-pending-route per A6.

Lane uncertainties for the reviewer: License recorded exactly as given ('unknown'); the row's user-ruling promotion and empty corpus license record are disclosed here per the ask's caveat. Reviewer token stays 'queued' — senior review pending, never self-accepted. The V3 rewarding payload IS the credential (Constr 0|1 [28-byte hash]) — V2->V3 translation: StakingCredential wrapper removed by the ledger; the source's StakingPtr assert has no V3 counterpart. The credential's wire tag is unpinned in-repo (plutus_v3.ml pins ScriptInfo tags only), so the artifact pins neither arm and derives the hash (field 0, one unwrap) arm-agnostically (CU-083 no-fabrication rule). Census lookup of ADA under zero-length keys was pinned from probe implementations (value_of_asset_lookup / lovelace path in transform.ml:3240-3271), not by executing anything. No parse/compile was run — the work order forbids builds; locked forms are expected to be rejected by today's pre-lock route (A6 accepted-pending-route; controller verifies).

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. The tri-purpose OpShin validator (uada.py:119-215) is one PasCard script with the multi-purpose `case Ctx.ScriptInfo of Minting / Spending / Rewarding` dispatch (the CU-001 / CU-061 idiom); certifying, voting and proposing have no arm and fail closed like `assert False` (uada.py:214-215). Minting: only check_withdrawal_invoked, the own ScriptCredential among the withdrawals keys (uada.py:70-80, :138-145). Spending: datum tag 1 and redeemer tag 1, the withdrawal coupling, and the unique NFT held by the input at the redeemer index with Python negative-index wrap (uada.py:147-162, util.py:164-167). Rewarding: locked minus unlocked lovelace (uada.py:37-67), the exact uADA mint (util.py:137-145), the auth-NFT parameter reference input resolved inline or by datum hash, the Fraction ceiling fee with Python floor division and the 1_000_000 payout threshold, and the treasury payout at the wrapped index (uada.py:83-116, :163-213). parameter_auth_nft_policy_id is a script parameter bound from the sidecar r37-batteries/CU-115.params.json. Battery r37-batteries/CU-115.json: CLAIM-VERIFIED FAITHFUL, 77 rows (26 accepts, 51 rejects) at default and -O1, no disclosed divergence row; the wire shapes come from the CardaLog w3d3 battery of the same unit and every verdict was re-read against uada.py and util.py.
- Disclosed (lane w3d3): the source targets the V2 ledger API (tx_info.wdrl, StakingHash) and the corpus wire is Plutus V3, where a withdrawal key and the rewarding payload are the Credential itself. Assumptions outside the pinned snapshot (the fetched cache holds only uada.py and util.py), all OpShin 0.20.0: prelude resolve_datum_unsafe (prelude.py:77-90), ceil_fraction (std/fractions.py:110-111), sign (std/math.py:10-11), the negative list-index wrap, plt.Ite over plt.LessThanInteger and plt.LengthList (compiler.py:660-666) and uada/onchain/utils/ext_fraction.py mul_fraction_int (:4-6). Decode strictness: the OpShin source reads datum, redeemer, Fraction and fee-parameter fields by position and ignores extra fields; the artifact decodes them by exact-arity typed casts, so a wrong-arity value the source tolerates is rejected (accept-less, never accept-more; no battery row exercises it). The UAdaFeeParams constructor id is not checked in the source, so the fields are re-tagged before the typed read, as the source reads them.
- Datum shape (consumed-subset rule): the spending-datum rows carry the original wire shape of UAdaStakingPosition, Constr 1 [policy_id, token_name] with two fields (util.py:36-45), so the datum encoding is the original's. The record-count comparison anchors the original datum on UAdaFeeParams, a six-field record (uada.py:18-31) that the rewarding arm reads from a reference input (uada.py:190-193); it is not the spending datum, so the Constr 1 spending rows fall under the consumed-subset rule (decided subset rule, review r31 B2(a)).
- (retired form, superseded w3d3) Lane l88 r27 (batch F1, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: Fail-open (guard-free Withdraw/ContractInteraction/Nothing arms accept withdraw-less, NFT-less and wrong-arm spends the source rejects); located refusal, no artifact ships
- (retired form, superseded w3d3) Withdraw honest guard WithdrawalInvokedForOwnStakingCredential: check_withdrawal_invoked (uada.py:155, own staking credential in tx withdrawals) - no withdrawal/credential accessor (PAS-15(10)); unique-NFT leg (uada.py:159-162) dies with it
- (retired form, superseded w3d3) ContractInteraction honest guard NoContractInteractionPathAtSpendingPurpose: source asserts False at spending (uada.py:214-215); the arm stays dropped with the False path recorded in prose.
- (retired form, superseded w3d3) Nothing honest guard NoNothingDatumPathAtSpendingPurpose: source asserts False at spending (uada.py:214-215); the arm stays dropped with the False path recorded in prose.
- (retired form, superseded w3d3) Battery refs: CU-115.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-115.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- (retired form, superseded w3d3) Single-purpose artifact: the tri-purpose source (minting/spending/rewarding dispatch, uada.py:138-215) renders only the spending leg; the minting leg (spellable purpose, sole policy = withdrawal invocation :142) is the disclosed dropped alternative - net acceptance relation weaker
- (retired form, superseded w3d3) PAS-15(13): the surface offers a spending-only clause inventory - the rewarding leg holding the circulating-supply invariant and treasury fees (:163-213) is dropped
- (retired form, superseded w3d3) Redeemer ABI shift (PAS-18): source wire positions 1/2/6 (pinned blueprint anyOf) bind to surface positions 0/1/2 - Withdraw 1->0, ContractInteraction 2->1, Nothing 6->2
- (retired form, superseded w3d3) Fail-open arms: source-rejected spending redeemers ContractInteraction(2) and non-union constructor 0 accept here; Nothing(6) and constructors 3,4,5 match no branch and reject (aligned)
- (retired form, superseded w3d3) Redeemer operands dropped (unique_nft_input_index, parameter_auth_nft_ref_utxo_index, treasury_payout_tx_out_index): this surface binds redeemer payloads only through predicate checks (PAS-13); none applies
- (retired form, superseded w3d3) check_withdrawal_invoked (:70-80, own staking credential in the withdrawals map, demanded at :142 and :155) dropped - no withdrawal or credential accessor form (PAS-15(10))
- (retired form, superseded w3d3) Unique-NFT presence check (:159-162 with util.py token_present_in_output:170-180) dropped - input indexing by a redeemer integer, Value dictionary lookups (PAS-15(6)/(12))
- (retired form, superseded w3d3) Datum ABI uncarried: union [UAdaStakingPosition@1 (policy_id, token_name bytes), Nothing@6] has no surface form (PAS-15(3)/(8)/(10)); no datum record declared (CU-016/CU-110 convention) - datum-malformed transactions accept [CAP:DATUM-NESTED]
- (retired form, superseded w3d3) Rewarding-leg policy dropped wholesale: lovelace locked/unlocked sums (:37-67), mint-exactly-diff (:169-181) on b"uADA" under own script hash. The check uses check_mint_exactly_n_with_name (util.py:137); auth-NFT reference-input check (:184-189), UAdaFeeParams read (:190-193), Fraction-ceiling fee arithmetic (:83-96), 1_000_000 threshold (:110), treasury payout checks (:99-116) - PAS-15(5)-(8),(11),(12) gaps
- (retired form, superseded w3d3) UAdaFeeParams datum (CONSTR_ID 5, :19-31) has no declarable form (constructor-payload record with Address/OutputDatum fields) [CAP:DATUM-NESTED]
- (retired form, superseded w3d3) Compile-time parameter parameter_auth_nft_policy_id left unconsumed - it feeds only the inexpressible rewarding leg; nothing fabricated per PAS-21(3)
- (retired form, superseded w3d3) Assert message strings dropped - no reject channel (PAS-15(4)); a failed require is the only abort form (PAS-07)
- (retired form, superseded w3d3) Parse gate not run: the ask forbids running parsers/builds; controller verifies

(retired form, superseded w3d3) Lane uncertainties for the reviewer: License recorded verbatim as `unknown`: this is a W7 user-ruling promotion row whose corpus license record is empty - disclosed per the ask, never upgraded or invented. Purpose selection is grounded in the pinned checkout's build/uada/blueprint.json (validators[0] datum purpose 'spend', parameter purpose 'spend'); a reviewer could prefer the minting leg (the other spellable purpose) - the rewarding leg, the source's invariant core, is unspellable per PAS-15(13). Nothing's CONSTR_ID=6 comes from the pinned build/uada/blueprint.json redeemer anyOf (the pinned uada.py imports Nothing from opshin.prelude without an explicit CONSTR_ID), not from the pinned file itself. Posture PAS-19(c) is lane-proposed; senior review sets it. Parse gate NOT run: the ask forbids running parsers/builds; the controller verifies. Shell 2 is a parse-expected route-register arrangement per PAS-17.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-115 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.
## adabasic

- Wave 3d-3 state: FAITHFUL. 86-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 30 accept/accept, 56 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR UAda MULTI CONTEXT Ctx`, one arm each for MINTING, SPENDING and REWARDING; an unmatched purpose fails closed) through the shared `Cardano_ir` lowering,. The validator parameter parameter_auth_nft_policy_id (uada.py:120) is the PARAMETER ParameterAuthNftPolicyId bound from a sidecar.
- Minting (uada.py:138-145): the own ScriptCredential must be a key of the withdrawals map (:70-80); datum and redeemer are never inspected. Spending (:147-162): datum tag 1 and redeemer tag 1 (OPEN records, read by position), the withdrawal coupling, and a positive quantity of (policy_id, token_name) in the output of the input at the redeemer's Python index (negative indices wrap, out-of-range rejects). Rewarding (:163-213): redeemer tag 2, locked minus unlocked lovelace at the own script credential equals the uADA mint with exactly one own-policy token name, the auth NFT in the indexed reference input, the fee parameters resolved inline or by datum hash and read by position as raw Data, compute_fee with Python floor-division ceil_fraction, and the treasury payout check from 1_000_000 lovelace up.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: the sibling modules util.py, ext_fraction.py and the OpShin 0.20.0 prelude/std are outside the pinned uada.py bytes; ceil_fraction (std/fractions.py:110-111), the Python negative-index wrap (compiler.py visit_Subscript) and sign() were read from OpShin 0.20.0, mul_fraction_int (ext_fraction.py:4-6) as its documented meaning (numerator * volume over the same denominator). The source targets the V2 ledger API (tx_info.wdrl, StakingHash); the wire is Plutus V3, where the withdrawal key and the rewarding payload are the Credential itself.

## karda

- Wave 3e (FAITHFUL): `PlutusV3.dispatch[PlutusV3.spending[`data; `data; spending]; PlutusV3.minting[`data; minting]; PlutusV3.rewarding[`data; rewarding]]` over the original wire shape: the one OpShin validator (uada.py:119-215) with the sidecar param `authPolicy` (parameter_auth_nft_policy_id, :120). Certifying, voting, proposing and every other purpose, datum or redeemer combination reject (:214-215). The retired form (no entry registered, three decision kernels over relocated parameters) is superseded.
- Datums and redeemers are read by position, as the OpShin source does: extra trailing fields are tolerated and a short field list fails, with no exact-arity cast. The V3 wire carries the Credential itself as the withdrawal key and the rewarding subject (the V2 StakingHash wrapper of :70-80 and :77 is the Credential `Constr 1 [hash]` here).
- Minting (:138-145): the own ScriptCredential `Constr 1 [policy id]` is a key of the withdrawals map (`|/ {[w] isScript[w; h]}' tx.wdrl.cred`); datum and redeemer are not inspected.
- Spending (:147-162): datum tag 1 (UAdaStakingPosition, util.py:36-45) and redeemer tag 1 (WithdrawUAdaStakingPosition), the withdrawal coupling for the payment-credential hash of the input at the spent out-ref (`*& (tx.in.ref ~ tx.spent)`, own_script_hash :135, util.py:21-33), and a quantity above zero of (policy_id, token_name) in the value of the input at the redeemer index (`PlutusV3.valueOf`, util.py:158-167; a negative index counts from the end, as the OpShin list subscript, an out-of-range one fails).
- Rewarding (:163-213): redeemer tag 2; expected_diff is the lovelace locked in outputs minus the lovelace unlocked from inputs at the own script payment credential (:37-67, `+/ tx.in.lovelace * {[a] ...}' tx.in.addr`); the mint holds exactly one token name under the own policy, b"uADA", with quantity expected_diff (util.py:137-145, `tx.mint.*` masks; no mint entry rejects even at zero difference); the reference input at the wrapped redeemer index holds a positive quantity of the auth NFT (:184-189); its datum, inline or by hash through the witness datums, is read as six fields by position without a constructor check (:190-193; an absent hash or no datum rejects); a burn charges the withdrawal fee on the volume, otherwise the mint fee (:194-213); compute_fee (:83-96, ceil_fraction as `(num * volume + den - sign(den))` divided by den with Python floor division, the verb `%` truncating so the quotient steps down when the remainder and den differ in sign; a zero denominator fails; every non-tag-1 percent reads as Nothing); a fee below 1000000 needs no payout, otherwise the output at the wrapped payout index has the treasury address, a datum equal to treasury_out_datum and at least the fee in lovelace (:99-116).
- Datum shapes: the battery spending datum rows carry the real `[B, B]` shape (policy id and token name byte strings, util.py:36-45); the checker derives the wire fields as Constr because PolicyId and TokenName are OpShin bytes aliases (opshin/ledger/api_v3.py) it does not resolve, so each such row is recorded as a field-kind row against the derived shape, and every one is a MATCH (the original and the artifact reject or accept alike). The fetch manifest datum_type is empty (a positional datum): the Union ascription `datum: Union[UAdaStakingPosition, Nothing]` (uada.py:121) is not an anchor the checker recognises. A tag-6 datum (Nothing, `Constr 6 []`, battery row spend-datum-is-nothing) rejects in the source and in the artifact, a MATCH.
- Net acceptance relation: equal to the source on every battery row. 77-row original-shaped battery, 26 original accepts, 51 original rejects, 77 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. Claim: FAITHFUL. Rows are the Wave 3d-3 PasCard rows, each verdict read off the OpShin text.
- Out-of-battery corners: the verdicts are read off the OpShin text (the original was not executed) with library assumptions outside the pinned snapshot: OpShin 0.20.0 prelude resolve_datum_unsafe, std/fractions ceil_fraction, std/math sign and the negative list-index wrap; ext_fraction.py mul_fraction_int is at the pin. Tolerance of extra trailing fields in a datum, redeemer, Fraction or UAdaFeeParams is the OpShin read-by-position behaviour, no battery row exercises it; a floor-versus-truncation difference of the fee quotient is observable only for a negative candidate fee, which never reaches the payout threshold.

## cardalog

- Minting leg (uada.py:138-145) has no clause: no minting purpose constructor is attested in the locked head schema — fail-closed, strictly stronger than source on this leg (CU-056 beacon_script disposition).
- Rewarding leg (uada.py:163-213) has no clause for the same reason; its whole body (supply invariant + fee logic) is unrendered — strictly stronger.
- Spending clause is weaker than its source leg: check_withdrawal_invoked (:155, :70-80, tx_info.wdrl read) has no attested withdrawals relation and is not rendered.
- Spending-leg unique-NFT check gapped: tx_info.inputs indexing (:159) and token_present_in_output's value lookup (util.py:158-167) — no inputs relation, no positional indexing, no value algebra on the locked surface.
- Rewarding-leg constructs all gapped: all_lovelace_unlocked/locked sums (:37-67), check_mint_exactly_n_with_name (:179-181; mint field unexposed), reference-input read (:184-189), resolve_datum_unsafe (:190-193).
- Fee arithmetic gapped: compute_fee max/ceil (:83-96; ext_fraction.py:4-6), expected_diff subtraction (:178), the >= 1_000_000 waiver gate (:110), and treasury address/datum/amount checks (:112-116) have no locked construct.
- UAdaFeeParams datum (CONSTR_ID 5, :18-31) has no declarable form in the referenced datum module (only the spent datum is carried).
- Redeemer payloads (unique_nft_input_index :8; the two ContractInteraction indices :14-15) are unread: redeemer-pattern clause heads unattested (CLG-15); dispatch is tag-only via pre-lock tx_redeemer_constr (pending-route).
- Self script-hash accessor (get_script_hash :135, util.py:21-33, purpose-dependent) unexpressible; no hash/policy constant fabricated (CLG-10).
- parameter_auth_nft_policy_id (:120) has no cardalog call site; not relocated to the datum (would change the trust model), no deployment fact or hex literal (CLG-19.3, CU-056).
- contract_interaction_tag(2) kept with no clause selecting it (CU-017 pattern) — documents the rewarding leg's redeemer variant.
- Assert message strings dropped (no reject channel on the surface); source docstring's one_shot_nft_policy_id misnomer (:127) recorded, not corrected.
- Locked-form artifact accepted-pending-route per A6 (schema/datum modules and tx_redeemer_constr not resolvable at base commit); this lane ran no builds, parsers, or compilers (lane interlock).

Lane uncertainties for the reviewer: license: unknown is recorded verbatim as the work order gave it; CU-115 is a W7 user-ruling promotion whose corpus license record is empty — never invented or upgraded. UAdaStakingPosition and the cited helpers (token_present_in_output, check_mint_exactly_n_with_name, get_script_hash) live in sibling uada/onchain/util.py of the same pinned checkout — facts only (CU-055/CU-083 sibling practice), with the datum/redeemer wire layout independently confirmed by extracting build/uada/blueprint.json this session. ceil_fraction is imported from opshin.std.fractions (ext_fraction.py:2), outside the pinned snapshot; its ceiling semantics are taken from name and use site (:93). uada_datum_v1 follows the corpus product-module convention but is not resolvable at the base commit. Reviewer stays queued; nothing is self-accepted; the senior review is pending.

## Lane 48 r8 V3 identity disposition (2026-11-04, controller ruling)

- V2->V3 translation: StakingCredential wrapper removed by the ledger. The Plutus V3 Rewarding payload IS the Credential (Constr 0|1 [28-byte hash]); the source's StakingPtr assert (util.py:30) has no V3 counterpart (V3 Credential has no pointer arm).
- cabol: fixed — the rewarding leg took the own hash as field 0 of the payload (one unwrap, arm-agnostic, neither wire tag pinned); code + banner + §cabol updated.
- pascard: no change — the rewarding leg is dropped wholesale (PAS-15(13)); the artifact carries no credential unwrap.
- adabasic: no change — minting/rewarding branches have no boundary; the StakingHash mention describes the V2 source's owed withdrawal-coupling policy, not artifact behavior.
- karda: no change — no entry is registered (kernels only); the StakingHash(ScriptCredential(...)) mentions describe the V2 source's credential construction, not artifact behavior.
- cardalog: no change — the rewarding leg has no clause (no purpose constructor); the StakingHash mentions describe the V2 source, not artifact behavior.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: ONE tri-purpose script (Minting + Spending + Rewarding served from one compiled body): KRD-05 still fixes exactly one purpose combinator per artifact (KRD-27 sanctions mintingValidator; KRD-15(2) minting half retired); the spending arm alone was rejected as unfaithful — its UAdaStakingPosition datum carries policy_id/token_name byte-string fields beyond the attested constrType field vocabulary, and both of its legs need unsanctioned ledger views (the mint value, the redeemer-index input read), so no honest body exists and an accepting body would be the forbidden fail-open posture (KRD-17).
- Unblocks at: the mint/input ledger views + a sanctioned multi-entry form (the R3-purposes half retired with KRD-27, R3-MK lane merged 2026-10-08; census views have since gained KRD-30).
- Net acceptance relation: no entry is registered — the artifact authorizes no transaction; strictly stronger than the source, never weaker (the artifact's own note).
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (updated): ONE tri-purpose script (Minting + Spending + Rewarding served from one compiled body): KRD-05 still fixes exactly one purpose combinator per artifact (KRD-27 sanctions mintingValidator; KRD-15(2) minting half retired); the spending arm alone was rejected as unfaithful — its withdrawal leg needs the tx withdrawals-map view and StakingHash(ScriptCredential(...)) construction. Unblocks at the withdrawals view (the R3-purposes half retired with KRD-27). R4-P2 parameterization finding: the census parameter parameter_auth_nft_policy_id (32-byte PolicyId) is identity-valued — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged); the expressible kernels take relocated values as lambda binders, not declared script parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #4: - Auth-NFT gate (uada.py:187-189 token_present_in_output) unrenderable — no reference-input asset probe; parameter_auth_nft_policy_id has no remaining consumer and is not relocated at all (CU-060 pyth_id convention; no fabricated policy-id literal).
- cabol #5: - Fee-params addressing changed: read from the FIRST reference input at the auth script's hash (WS-AUTH-SCRIPT-HASH, VALUE SPACES placeholder, CBL-30(3)) instead of the redeemer-indexed input; parameter_auth_nft_ref_utxo_index is bound but its positional use is dropped. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — AUTH-SCRIPT-HASH as a declared leading Data binder with the auth script's hash applied from the sidecar (another script's hash is configuration); the redeemer-indexed addressing change and the dropped positional index use stand as recorded deviations; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- pascard #9: - Rewarding-leg policy dropped wholesale: lovelace locked/unlocked sums (:37-67), mint-exactly-diff on b"uADA" under own script hash (:169-181, util.py:106-116), auth-NFT reference-input check (:184-189), UAdaFeeParams read (:190-193), Fraction-ceiling fee arithmetic (:83-96), 1_000_000 threshold (:110), treasury payout checks (:99-116) - PAS-15(5)-(8),(11),(12) gaps
- adabasic #3: - Fee leg unrendered: auth-NFT reference-input check, UAdaFeeParams decode, fee = max(min, ceil(percent*volume)) with Nothing->min, 1_000_000-lovelace threshold, treasury payout with exact datum (uada.py:99-116, :184-213).
- karda #10: - Fee-parameter fetch (uada.py:184-193): reference-inputs view, auth-NFT token presence, resolve_datum_unsafe, and UAdaFeeParams (CONSTR_ID 5, uada.py:18-31, Fraction unions/Address/OutputDatum) have no sanctioned view or constrType spelling -- kept as contract.
- cardalog #5: - Rewarding-leg constructs all gapped: all_lovelace_unlocked/locked sums (:37-67), check_mint_exactly_n_with_name (:179-181; mint field unexposed), reference-input read (:184-189), resolve_datum_unsafe (:190-193).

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

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The two recorded map legs' missing forms LANDED as compositions (R4-MO
  ship): len(mint[policy])==1 = `map-value-of-key(mint, policy)` into the
  inner map + `map-entry-count == 1`
  (`test_mo_mint_shape_accepts_single_token_policy` /
  `_rejects_second_token` value-test exactly this shape); the
  key-existence reading (dict subscript asserts presence) =
  `map-contains-key`, with strict `map-value-of-key` as the KeyError
  alternative (`test_mo_strict_lookup_fails_closed_on_missing_key`).
- The accepted artifact stays byte-frozen; a future re-render may narrow
  the recorded fail-open corners (mint cardinality, zero-diff missing
  mint entry) with the landed compositions.
- No artifact byte change — correct posture.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=5 accepts=0/0 rejects=4/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-115-teddyswap-uada_battery.py.
- Disclosure: Spending tag+datum gate only; withdrawal/NFT coupling dropped (disclosed); no honored accept (withdrawal+NPT beyond certain construction).

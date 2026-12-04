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

- Lane l88 r27 (batch F1, verified centrally):
- RECORDED GAP: Fail-open (guard-free Withdraw/ContractInteraction/Nothing arms accept withdraw-less, NFT-less and wrong-arm spends the source rejects); located refusal, no artifact ships
- Withdraw honest guard WithdrawalInvokedForOwnStakingCredential: check_withdrawal_invoked (uada.py:155, own staking credential in tx withdrawals) - no withdrawal/credential accessor (PAS-15(10)); unique-NFT leg (uada.py:159-162) dies with it
- ContractInteraction honest guard NoContractInteractionPathAtSpendingPurpose: source asserts False at spending (uada.py:214-215); the arm stays dropped with the False path recorded in prose.
- Nothing honest guard NoNothingDatumPathAtSpendingPurpose: source asserts False at spending (uada.py:214-215); the arm stays dropped with the False path recorded in prose.
- Battery refs: CU-115.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-115.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED)

- Single-purpose artifact: the tri-purpose source (minting/spending/rewarding dispatch, uada.py:138-215) renders only the spending leg; the minting leg (spellable purpose, sole policy = withdrawal invocation :142) is the disclosed dropped alternative - net acceptance relation weaker
- PAS-15(13): the surface offers a spending-only clause inventory - the rewarding leg holding the circulating-supply invariant and treasury fees (:163-213) is dropped
- Redeemer ABI shift (PAS-18): source wire positions 1/2/6 (pinned blueprint anyOf) bind to surface positions 0/1/2 - Withdraw 1->0, ContractInteraction 2->1, Nothing 6->2
- Fail-open arms: source-rejected spending redeemers ContractInteraction(2) and non-union constructor 0 accept here; Nothing(6) and constructors 3,4,5 match no branch and reject (aligned)
- Redeemer operands dropped (unique_nft_input_index, parameter_auth_nft_ref_utxo_index, treasury_payout_tx_out_index): this surface binds redeemer payloads only through predicate checks (PAS-13); none applies
- check_withdrawal_invoked (:70-80, own staking credential in the withdrawals map, demanded at :142 and :155) dropped - no withdrawal or credential accessor form (PAS-15(10))
- Unique-NFT presence check (:159-162 with util.py token_present_in_output:170-180) dropped - input indexing by a redeemer integer, Value dictionary lookups (PAS-15(6)/(12))
- Datum ABI uncarried: union [UAdaStakingPosition@1 (policy_id, token_name bytes), Nothing@6] has no surface form (PAS-15(3)/(8)/(10)); no datum record declared (CU-016/CU-110 convention) - datum-malformed transactions accept [CAP:DATUM-NESTED]
- Rewarding-leg policy dropped wholesale: lovelace locked/unlocked sums (:37-67), mint-exactly-diff (:169-181) on b"uADA" under own script hash. The check uses check_mint_exactly_n_with_name (util.py:137); auth-NFT reference-input check (:184-189), UAdaFeeParams read (:190-193), Fraction-ceiling fee arithmetic (:83-96), 1_000_000 threshold (:110), treasury payout checks (:99-116) - PAS-15(5)-(8),(11),(12) gaps
- UAdaFeeParams datum (CONSTR_ID 5, :19-31) has no declarable form (constructor-payload record with Address/OutputDatum fields) [CAP:DATUM-NESTED]
- Compile-time parameter parameter_auth_nft_policy_id left unconsumed - it feeds only the inexpressible rewarding leg; nothing fabricated per PAS-21(3)
- Assert message strings dropped - no reject channel (PAS-15(4)); a failed require is the only abort form (PAS-07)
- Parse gate not run: the ask forbids running parsers/builds; controller verifies

Lane uncertainties for the reviewer: License recorded verbatim as `unknown`: this is a W7 user-ruling promotion row whose corpus license record is empty - disclosed per the ask, never upgraded or invented. Purpose selection is grounded in the pinned checkout's build/uada/blueprint.json (validators[0] datum purpose 'spend', parameter purpose 'spend'); a reviewer could prefer the minting leg (the other spellable purpose) - the rewarding leg, the source's invariant core, is unspellable per PAS-15(13). Nothing's CONSTR_ID=6 comes from the pinned build/uada/blueprint.json redeemer anyOf (the pinned uada.py imports Nothing from opshin.prelude without an explicit CONSTR_ID), not from the pinned file itself. Posture PAS-19(c) is lane-proposed; senior review sets it. Parse gate NOT run: the ask forbids running parsers/builds; the controller verifies. Shell 2 is a parse-expected route-register arrangement per PAS-17.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-115 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2218] at line 136 of the .abas. Needs source guard per the in-body RECORDED GAP comment.
- Diagnostic-vs-capability: the [ABAS-E2218] diagnostic names the missing capability OwnWithdrawalCount (the own-staking-credential withdrawal coupling census); the gap is the withdrawal coupling every source arm requires per the in-body comment.
- Minting branch unrendered: non-spending purposes have no boundary on the locked surface (ABA-20); withdrawal-coupling check owed (uada.py:138-145, :70-80).
- Rewarding branch unrendered (ABA-20): supply invariant (uADA mint == lovelace locked minus unlocked at own credential, uada.py:163-181) recorded in comments only.
- Fee leg unrendered: auth-NFT reference-input check, UAdaFeeParams decode, fee = max(min, ceil(percent*volume)) with Nothing->min, 1_000_000-lovelace threshold, treasury payout with exact datum (uada.py:99-116, :184-213).
- Spending leg's withdrawal coupling unrenderable: no withdrawal-map context projection (ABA-08).
- Spending leg's NFT-presence check unrenderable: no indexed input access, no value lookup by policy/token name (ABA-08/ABA-13); redeemer field unique_nft_input_index unreadable (bare SELECT CASE only, ABA-12/ABA-20).
- Datum guard 'datum is UAdaStakingPosition, not Nothing' unenforceable: no USES/DIM — datum types are in-source, no schema module exists, a stand-in would fabricate (ABA-03).
- parameter_auth_nft_policy_id not carried: no sanctioned constant-literal spelling (ABA-16) and no datum record to relocate into (ABA-24).
- Fraction/ceiling arithmetic (mul_fraction_int/ceil_fraction) and quantity subtraction/negation unspellable over value-derived operands: operands unreadable (no value reads, ABA-08-ctx-outputs.abas); integer arithmetic spells (ABA-20-let-arith.abas) but has no operands here.
- Recorded gap (ABA-22 rung b): the unit ships no artifact, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it (the source accepts WithdrawUAdaStakingPosition spends). Nothing here may be deployed in the source's place.
- CASE ELSE folds Nothing/ContractInteractionRedeemer under the source's combination-assert message rather than explicit CASE arms; acceptance relation unaffected.
- license 'unknown' is verbatim from the W7-promoted row (empty corpus license record); not invented or upgraded.

Lane uncertainties for the reviewer: License 'unknown' recorded verbatim per the row; CC-0115 is a W7 user-ruling promotion whose corpus license record is empty — no upgrade attempted. Posture choice: REJECT ladder (ABA-22 rung b, CU-017 shape) over a bare single-REJECT (CU-113 shape); both sit below the check refusal (unreached) and deploy nothing — the reviewer may prefer the bare form since the source's primary dispatch is purpose-first. CASE ELSE folds the two non-spending redeemer variants (Nothing, ContractInteractionRedeemer) into the source's combination-assert message; spelling a CASE Nothing arm is unsanctioned. Purpose header lists all three source purposes in branch order with 'built as spending' disclosure (CU-113 convention). ceil_fraction/dict-raise semantics grounded in the pinned corpus opshin copy (OpShin/opshin@870817746fec opshin/std/fractions.py:247-248), not a repo authority. Parser route not run — per ask, the controller verifies (route rejects the locked surface at base; A5/A6).

## karda

- No on-chain entry registered (no-export posture): the minting and rewarding arms have no locked combinator (KRD-15(2) frozen extension list) -- artifact accepts nothing, strictly stronger than the source; KRD-17 net relation stated in-artifact.
- spendingValidator registration rejected: UAdaStakingPosition's PolicyId/TokenName byte-string fields (util.py:36-46, off-surface citation) have no attested constrType field type (authority names only PubKeyHash/POSIXTime) -- the CU-113 ground; an always-accept body would be forbidden fail-open (KRD-17).
- Spending arm's withdrawal leg needs the tx withdrawals-map view and StakingHash(ScriptCredential(...)) construction (uada.py:77,135) -- unattested; rendered only as withdrawalInvoked over relocated parameters.
- Spending arm's NFT leg needs the tx inputs view, positional indexing (uada.py:159), and two-level value lookup -- unattested; rendered only as positionTokenPresent (0<qty) over the relocated resolved quantity.
- Redeemer union dispatch (WithdrawUAdaStakingPosition/Nothing/ContractInteractionRedeemer, CONSTR_ID 1/2, uada.py:34,5-15) is in-policy constructor dispatch -- pre-lock only (KRD-15(4)); kept as contract.
- all_lovelace_unlocked/locked sums (uada.py:37-67) and expected_diff = locked - unlocked (uada.py:178) need inputs/outputs views, payment-credential inspection, value lookup, and scalar subtraction -- unattested; kept as contract (CU-105 arithmetic record).
- Mint check's fetch legs -- tx mint view, own-policy id (uada.py:169), b"uADA" byte literal (uada.py:170) -- are unstatable (KRD-15(6), KRD-12 byte-literal gap); rendered only as uAdaMintMatchesDiff over relocated quantities.
- compute_fee (uada.py:83-96): fraction multiply/ceiling (ext_fraction.py:4-6; ceil_fraction from opshin.std.fractions, not vendored at the pinned commit) and the max selection are unattested (KRD-07 conditional); kept as contract, no surrogate.
- check_pays_fee_to_treasury (uada.py:99-116): the expected_fee >= 1_000_000 gate is an implication with no surface spelling (no scalar |) and its body needs outputs indexing and address/value/datum inspection; rendering the body unconditionally would overstate sub-threshold behavior -- kept as contract, not rendered.
- Fee-parameter fetch (uada.py:184-193): reference-inputs view, auth-NFT token presence, resolve_datum_unsafe, and UAdaFeeParams (CONSTR_ID 5, uada.py:18-31, Fraction unions/Address/OutputDatum) have no sanctioned view or constrType spelling -- kept as contract.
- Validator parameter parameter_auth_nft_policy_id (uada.py:120, 32-byte PolicyId) has no frozen identity-literal spelling (KRD-12) and no datum module to relocate into on this no-export path (KRD-19(3)) -- named contract parameter only.
- get_script_hash's purpose-dependent own-hash extraction (util.py:21-33) needs purpose discrimination and credential unwrapping -- unsanctioned (KRD-15(2),(6)); part of the contract notes.
- No route check run: this lane's ask forbids parsers/compilers; the artifact carries the A6 accepted-pending-route note and the controller verifies at the integration gate.
- Source docstring (uada.py:127) names the parameter one_shot_nft_policy_id vs the actual parameter_auth_nft_policy_id -- prose discrepancy, not translated (CU-083 prose precedent).

Lane uncertainties for the reviewer: License recorded exactly as the ask gave it (unknown): CU-115 is a W7 user-ruling promotion (post-acceptance makeup wave, rulings of 2026-09-30) whose corpus license record is empty -- disclosed per the ask's caveat, never invented or upgraded. Reviewer left 'queued' per A11/A12; no self-acceptance. The three rendered kernels use the accepted parameter-relocation device (CU-083/CU-084/CU-085/CU-089/CU-060): each states its decision conditionally on a fetch the surface cannot spell; if the senior reviewer prefers the stricter CU-113 all-contract shape, demoting the kernels to comments would not change the no-export acceptance relation. No syntax route check was run -- this lane's ask forbids running parsers/compilers; verification is A6 accepted-pending-route, deferred to the controller's integration gate. Kernel op provenance: +/0<> from accepted CU-084, scalar & from accepted CU-060 (CU-088 note), in from the locked fixture.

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

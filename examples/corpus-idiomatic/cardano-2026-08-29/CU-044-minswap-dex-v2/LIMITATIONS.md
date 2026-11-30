# LIMITATIONS — CU-044-minswap-dex-v2

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- validate_pool_batching (rewarding subject, 141-391) dropped: apply_orders recursion and validate_swap_multi_routing_order are CBL-25 gaps; total-reject on that purpose via the boundary decode - batches/multi-routed swaps cannot execute under this artifact alone
- settings NFT gate (pool_validation.ak:48-52) dropped - no reference-input value probe; forged settings UTxO at the authen address authenticates (fail-open)
- has_only_pool_and_author leg 2 (558-576) dropped - no universal per-input credential scan; txs spending other scripts alongside the pool pass (fail-open)
- whole-mint is_zero (84,128) restated as mint-entry census == 0 - explicit zero-quantity entries reject where source accepts (tightened)
- address-unchanged legs (302-303,329-330,375): only payment-credential half expressible; output address stake half unreadable (fail-open)
- whole-value equality (251,421) restated per-name (A,B,LP,ada,NFT); junk assets in pool UTxOs pass (fail-open)
- whole-datum equality (332,377-378) restated per-field over fields 0-9; extra-field datums pass (decode-arity corner)
- fee-sharing expected-value legs (pool_validation.ak:396-421): the source's min_pool_ada retention is A-side only (value_reserve_a_in subtracts it when asset_a is ada, 396-403; value_reserve_b_in at 404-405 is the raw quantity, no ada branch; get_batching_pool 141-157 repeats the same asymmetry), so expected out-B == reserve_b unconditionally - the artifact matches the source; the reverse corner (B is ada while A is not) is unrealizable on factory-created pools (sorted_asset puts the empty ada policy strictly first, factory_validator.ak:35/authen_minting_policy.ak:66); an earlier W7 draft added +4500000 on the B side and was corrected in review round 1
- withdrawals-key shape uncertain: bare Credential compared; wrapper-wrapped wire keys never match (fail-closed)
- arithmetic width S9(18) COMP-5 (CBL-22): beyond-18-digit quantities out-of-spec where Aiken Int stays exact
- validator parameters authen_policy_id and the pool's own script hash relocated to WS placeholders VALUE SPACES (CBL-30(3)); as shipped arms 2-3 reject all (fail closed); arm 1 live — R4-P2 (2026-10-13): AUTHEN-POLICY-ID is external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS; the pool's own script hash — this placeholder is the script's OWN identity (hash/policy id) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- source's find_input leg (49,104) subsumed by the spending boundary, not separately rendered
- locked forms are expected to be rejected by today's pre-lock route (A6); no parse/build run per work order - controller verifies

Lane uncertainties for the reviewer: License GPL-3.0-only recorded exactly as the work order directs; the row is a user-ruling W7 promotion (corpus license record empty/copyleft family) - disclosed in banner and here. Withdrawals-key wire shape (bare Credential vs StakingHash-wrapped) is not pinned in-repo; rendered bare per the same-wave CU-083 disclosure - if the wire wraps keys the withdrawals checks never fire (fail-closed). Whole-mint is_zero restated as entry census == 0: tightened (explicit-zero mint entries reject where source accepts). Inputs-as-output-references wire reading (pool input address unreadable) follows the same-wave CU-043 treatment, flagged there. Peer citations (CU-043/083/115/128) are marked same-wave in the banner; load-bearing cites are accepted-wave (CU-004..CU-225). No parse/build run per work order - locked-form accepted-pending-route per A6; controller verifies.

## pascard
- Lane l88 r27 (batch C3, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The r22 bare-accept body was FAIL-OPEN: every source reject on all three arms became an accept (value-proven, CU-044.prefail: unauthorized Batching, UpdatePoolParameters and WithdrawFeeSharing transactions accept at default and -O1).
- Batching leg (:34-38): withdrawals-dict probe keyed by the datum's pool_batching_stake_credential stays unmapped — the transaction withdrawals field lies outside the read surface and StakeCredential has no field-type form (PAS-15(6)/(7)/(10)). [CAP:REF-INPUT]
- UpdatePoolParameters leg (:39-93): GlobalSetting reference-input read and per-action authorizer derivation, the three-way PoolAuthorizationMethod disjunction, the has_only_pool_and_author input scan, the zero-mint check, and the continuing-output datum re-validation all inexpressible (PAS-15(3)/(6)/(8), PAS-11, PAS-15(12)); the runtime-derived authorizer is unbindable by SignedBy (PAS-08). [CAP:REF-INPUT] [CAP:INPUT-ENUM] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- WithdrawFeeSharing leg (:94-136): same conjunct set with the fee_sharing_taker authorizer — inexpressible. [CAP:REF-INPUT] [CAP:INPUT-ENUM] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Honest guards: require(PoolBatchingWithdrawalPresent(ctx.TxInfo, ctx.Redeemer)), require(PoolUpdateLicensed(ctx.TxInfo, ctx.Redeemer)), require(FeeSharingWithdrawalLicensed(ctx.TxInfo, ctx.Redeemer)) spell the source's per-arm authorization legs. None has a surface predicate, so check/compile refuse located [PASC-EP-E008] naming the Batching guard (the redeemer stands in as a shape placeholder; no key or policy id fabricated, PAS-21(3)).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships). Review sets the posture (PAS-19).

- - Dropped sibling: validate_pool_batching (pool_validator.ak:141-391) executes as WithdrawFrom/rewarding — unexercised purpose on this surface (PAS-15(13)); (PAS-15(13)); its batching policy (batcher-by-index authorization, order application, <=3-pool multi-routing swap validation) renders nowhere; subject choice disclosed, never swapped
- Batching leg (:34-38): withdrawals-dict probe at the datum's pool_batching_stake_credential stays unmapped — the transaction withdrawals field lies outside the read surface and StakeCredential has no field-type form (PAS-15(6)/(7)/(10)) — branch is bare accept, fail-open [CAP:REF-INPUT]
- UpdatePoolParameters leg (:39-93): all conjuncts inexpressible — GlobalSetting reference-input read and per-action authorizer derivation (PAS-15(6)/(8); runtime-derived authorizer unbindable by SignedBy, PAS-08), authorize_pool_license three-way disjunction (PAS-15(3)), has_only_pool_and_author input scan (PAS-15(6)), zero-mint check (PAS-11/PAS-15(12)), validate_update_pool_parameters output/datum re-validation (PAS-15(6)/(3)) — bare accept, fail-open [CAP:REF-INPUT] [CAP:INPUT-ENUM] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- WithdrawFeeSharing leg (:94-136): same conjunct set with fee_sharing_taker authorizer and validate_withdraw_fee_sharing — inexpressible, bare accept, fail-open [CAP:REF-INPUT] [CAP:INPUT-ENUM] [CAP:MINT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Net acceptance relation vs source validate_pool: strictly weaker on every path — every source reject (missing pool-batching withdrawal, unlicensed/mis-authorized update, foreign script input, non-zero mint, altered pool-parameter or fee-sharing outputs) accepts here; compensating strengthening exists nowhere on this surface.
- PoolDatum record not declared: field types StakeCredential/Asset/Option<Int> take surface forms never (PAS-15(8)/(10)) and expressible guards consume fields never (CU-110/CU-016 convention); datum ABI uncarried.
- Redeemer payload dropped: UpdatePoolParameters{action} renders as a bare constructor (PAS-15(3)); UpdatePoolParametersAction order (UpdatePoolFee 0 / UpdateDynamicFee 1 / UpdatePoolStakeCredential 2, types.ak:52-56) recorded in header only
- Parameter authen_policy_id: PolicyId recorded, not relocated or instantiated — no policy-id literal fabricated (CU-048/CU-055 precedent); dropped sibling's pool_payment_cred: Credential likewise
- Parse gate not run: ask forbids running parsers/compilers (controller verifies); artifact is PAS-17 shell 2, the route-register shape expected to parse

Lane uncertainties for the reviewer: License GPL-3.0-only recorded exactly as the W7 row gives it; this is a user-ruling W7 makeup row and I did not independently verify the upstream license beyond the row value (the ask's license caveat applies — disclosed here). PoolRedeemer/PoolDatum/PoolAuthorizationMethod shapes and constructor orders are cited from sibling files of the pinned snapshot (lib/amm_dex_v2/types.ak:20-75,300-343; utils.ak:518-547; pool_validation.ak:19-39) because the pinned source-path is only validators/pool_validator.ak — the accepted CU-055 ABI-facts-only device. shasum -a 256 run before reading: exact match (f6a2d12f…382b4). Parse gate NOT run — the ask forbids running parsers/compilers; the controller owns verification. Reviewer queued; never self-accept.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 3-arm constr dispatch. Verdict battery pairs-3.json CU-044 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.
## adabasic

- purpose gap: the source's second validator validate_pool_batching is a WithdrawFrom (rewarding) script; REWARDING CONTEXT validators spell and evaluate on this surface (probe ABA-20-rewarding.abas) but this file renders no rewarding arm, so the entire order-application policy (batcher authorization, get_batching_pool continuity, apply_orders, SwapMultiRouting) is unrendered
- Batching spending leg: the withdrawals-key membership of datum pool_batching_stake_credential (pool_validator.ak:34-38) is inexpressible (no withdrawals projection) - fail-closed REJECT (probe ABA-08-ctx-withdrawals.abas)
- UpdatePoolParameters leg: GlobalSetting reference-input read, action->authorizer selection, authorize_pool_license, has_only_pool_and_author, zero-mint, and validate_update_pool_parameters datum/value pins all inexpressible - fail-closed REJECT (probe ABA-08-ctx-withdrawals.abas)
- redeemer payload binding: UpdatePoolParameters.action cannot be read (bare SELECT CASE only, ABA-12/ABA-20); the three action variants and their datum pins are described in comments, not enforced
- WithdrawFeeSharing leg: fee_sharing_taker authorization and validate_withdraw_fee_sharing exact earned-fee payout (pool_validation.ak:349-422) inexpressible - fail-closed REJECT (probe ABA-08-ctx-outputs.abas)
- signer arm of authorize_pool_license also fail-closed: every authorizer identity comes from a GlobalSetting reference input, never the datum, so Ctx.Signers has no expressible operand (ABA-15)
- validator parameters authen_policy_id and pool_payment_cred cannot be carried: no sanctioned constant-literal spelling (ABA-16/ABA-24); datum relocation set aside per the CU-128 posture (no expressible consumer)
- USES PoolDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema product resolves at base 2c2700dcc
- net acceptance relation: this validator accepts nothing - strictly stronger than the source (accepts strictly fewer transactions); must not be deployed in the source's place

Lane uncertainties for the reviewer: License recorded exactly as the work order directs (GPL-3.0-only) under the W7 user-ruling promotion; the pinned repo carries a LICENSE.md but the ask's value governs - the promotion is disclosed here for the controller's record, not re-derived. Purpose header says spending/rewarding: the second validator's Aiken purpose is WithdrawFrom(stake), which campaign vocabulary (CU-115) calls rewarding; a reviewer may prefer 'withdrawing'. DIM local named PoolState follows CU-128; source types.ak:325 also defines a PoolState 5-tuple - cosmetic, metadata-level only. Every line citation was verified against the pinned source during this lane; sha256 verified via `shasum -a 256` (match). Reviewer queued; no self-acceptance. Parse route not run (lane law: controller verifies; artifact is locked-surface, expected accepted-pending-route).

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-044-minswap-dex-v2.abas:154:22 (ledger diagnostic; r29 B4 record).

## karda

- WithdrawFrom endpoint unspellable: no locked combinator for non-Spending purposes (KRD-15(2)); validate_pool_batching registers no entry and its full obligation set lives in the artifact header (no-export posture, KRD-17).
- Redeemer boundary-invisible (KRD-15(4)): the three PoolRedeemer legs never reach the policy; no leg is expressible, so the policy states no rule and fails closed 0b — net acceptance strictly stronger than the source (admits nothing, liveness loss only).
- Batching leg's withdrawals-dict has_key check (pool_validator.ak:37) needs an unsanctioned TxInfo withdrawals view (KRD-15(6)).
- Update/Withdraw legs need unsanctioned input/reference-input/output traversal, find-input-by-ref, payment-credential projections, output-datum compares, and the mint view (pool_validator.ak:49-56, 84, 128; KRD-15(5)-(6)).
- The GlobalSetting oracle read from a reference script input (get_and_validate_global_setting, pool_validation.ak:19-56) has no locked counterpart.
- authorize_pool_license's PAMSignature signer arm is a membership check but its pkh operand lives in the unreachable GlobalSetting datum, so no signer leg is stated; PAMSpendScript/PAMWithdrawScript arms need input/withdrawal views (gaps).
- The batching core (get_batching_pool value reconstruction, sha3_256 LP-name derivation, apply_orders over the ten OrderStep variants, validate_swap_multi_routing_order) needs value construction/comparison, hashing, list index/zip, and scalar arithmetic — all outside the locked set.
- Validator parameter authen_policy_id relocates into the datum module record as appended field authenPolicyId (KRD-19(3) default; no locked parameter construct, no sanctioned identity-literal spelling) — instance/trust-model change; the appended 11th field makes the required-Just decode fail on real 10-field Minswap pool datums (moot under fail-closed).
- validate_pool_batching's parameters (authen_policy_id, pool_payment_cred) have no datum-module carrier (that endpoint takes no datum); disclosed in the header only.
- Datum-module field spellings beyond the attested PubKeyHash/POSIXTime (StakeCredential sum, nested Asset records, integers, Option<Int>, Bool, byte-string PolicyId) are owned by the module record per the adjudicated CU-011/CU-019/CU-103/CU-144 convention — recorded gap.
- The required-Just datum decode adds a well-formed-datum requirement on the spending face (the source's typed Aiken datum argument shares it; CU-212 precedent).
- must_get_current_time_approximation (utils.ak:482-494) belongs to the unspellable withdrawing endpoint only; no time fence exists on the expressible face, so KRD-16 helper mappings are not engaged.
- No syntax route run — prohibited to this lane; locked-surface conformance verified by construction and mechanical form checks, controller re-verifies at the wave gate (A6 accepted-pending-route).

Lane uncertainties for the reviewer: License GPL-3.0-only recorded exactly as the work order gives it; per the ask this row is a user-ruling W7 promotion whose corpus license record is empty or copyleft — not independently verified (not permitted). date 2026-09-30 written verbatim from the work order (today 2026-10-02). The withdrawing endpoint's parameters (authen_policy_id, pool_payment_cred) have no datum-module carrier because that endpoint takes no datum; disclosed in the header only. Sibling-language artifacts (.abas/.clog/.pascard) from parallel W7 lanes sit in the unit directory; untouched and not consulted as authority. No syntax route run — prohibited to this lane; conformance is by-construction against fixture/authority forms, per A6 accepted-pending-route for the controller's gate.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. every Batching/UpdatePoolParameters/WithdrawFeeSharing leg needs withdrawals, mint, input and output traversal with no locked form, so the pre-gap form rejected every source-shaped input including the credential-carrying Batching spend the source accepts (value-proven: r34 battery CU-044-minswap-dex-v2.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no withdrawals, mint or output views); converted to the located KARD-E2905 refusal (BatchingWithdrawalAndValuePreserved[tx;datum]), no artifact ships. Battery CU-044-minswap-dex-v2.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-044-minswap-dex-v2.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Whole rendered policy is reject-all (CLG-17(b)): no clause satisfies minswap_pool/1; net acceptance strictly STRONGER than the source, which conditionally accepts three legs (Batching, UpdatePoolParameters, WithdrawFeeSharing); artifact must not be deployed in the source's place
- validate_pool_batching (withdrawal purpose, source :141-391) is not rendered: no attested withdrawal purpose constructor in the locked head schema (CU-085 record; this session's sweep found zero code-position occurrences of any non-spending constructor across all 143 campaign .clog artifacts)
- Batching leg (source :34-38): dict.has_key over the transaction withdrawals field has no attested relation (the CU-083 withdrawals record)
- transaction.find_input by output reference (source :49, :104): positional/reference input lookup has no Horn spelling (CU-083 gap-5)
- Global-setting resolution (pool_validation.ak:19-56): reference inputs, input-credential inspection, quantity_of value read and inline-datum decode are all unattested (CU-165 gap-1/2; value algebra; output-datum gap)
- Authorizer selection (source :63-68) reads the UpdatePoolParameters action payload — redeemer-pattern clause heads are a CLG-15 gap
- authorize_pool_license (utils.ak:518-547): required key is non-ground (rides the gapped global-setting datum or redeemer payload) so no tx_signer goal is spelled (CLG-10/LD-D4 never-unify rule); extra_signatories unexposed; PAMSpendScript input scan and PAMWithdrawScript withdrawal check gapped
- has_only_pool_and_author (pool_validation.ak:536-576): single-pool-input filter and list.all credential walk have no input-field relations (CU-128 leg-5)
- Mint-emptiness checks (source :84, :128): tx mint field unexposed (CU-084/CU-104/CU-108/CU-113 disposition)
- validate_update_pool_parameters (pool_validation.ak:219-334): single-output lookup, pool-NFT quantity read, value equality, inline output-datum decode and per-action datum-preservation equalities all gapped; fee-percent bounds (5..2000 trading, 1666..5000 sharing) are expressible comparisons whose operands are unreachable output-datum fields
- validate_withdraw_fee_sharing (pool_validation.ak:349-422): expected-value construction with subtraction and value.add folds is arithmetic construction beyond ground comparisons (CU-025/CU-026/CU-205 census)
- Parameters authen_policy_id and pool_payment_cred relocate nowhere: deployment anchors with no cardalog call site; no pkh/1 applies (policy id and mixed key-or-script credential) and no literals fabricated (CLG-19.3, CLG-10)
- UpdatePoolParametersAction ladder (0/1/2), PoolAuthorizationMethod variants (0/1/2), PoolBatchingRedeemer payload and PoolState tuple are recorded in the header only, not kept as facts (CU-047 practice)
- Locked forms are not verifiable on today's check route: accepted-pending-route per A6; this lane ran no builds, parsers, or compilers per the work order (controller owns the route check); the only check executed was shasum -a 256 of the source, which matched the pinned hash

Lane uncertainties for the reviewer: License is a W7 user-ruling promotion: corpus row CC-0044 has no license column; pinned LICENSE.md is GPL v3 (29 June 2007) while aiken.toml:3 declares Apache-2.0 — token recorded exactly as the work order pins it (GPL-3.0-only), inconsistency disclosed. Corpus row records repo-level purpose 'Spending + minting'; the header records the pinned file's own purposes (spending+withdrawal). The purpose-constructor sweep (143 artifacts; 199 code-position spending_script; zero code-position non-spending) was run this session; its 199 equals CU-043's earlier count coincidentally. Checks not run: any parser/compiler route (forbidden by the work order — the controller verifies A6 accepted-pending-route); senior review pending (reviewer: queued; no self-acceptance).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #2: - settings NFT gate (pool_validation.ak:48-52) dropped - no reference-input value probe; forged settings UTxO at the authen address authenticates (fail-open)
- pascard #3: - UpdatePoolParameters leg (:39-93): all conjuncts inexpressible — GlobalSetting reference-input read and per-action authorizer derivation (PAS-15(6)/(8); runtime-derived authorizer unbindable by SignedBy, PAS-08), authorize_pool_license three-way disjunction (PAS-15(3)), has_only_pool_and_author input scan (PAS-15(6)), zero-mint check (PAS-11/PAS-15(12)), validate_update_pool_parameters output/datum re-validation (PAS-15(6)/(3)) — bare accept, fail-open
- adabasic #3: - UpdatePoolParameters leg: GlobalSetting reference-input read, action->authorizer selection, authorize_pool_license, has_only_pool_and_author, zero-mint, and validate_update_pool_parameters datum/value pins all inexpressible - fail-closed REJECT
- adabasic #6: - signer arm of authorize_pool_license also fail-closed: every authorizer identity comes from a GlobalSetting reference input, never the datum, so Ctx.Signers has no expressible operand (ABA-15)
- karda #4: - Update/Withdraw legs need unsanctioned input/reference-input/output traversal, find-input-by-ref, payment-credential projections, output-datum compares, and the mint view (pool_validator.ak:49-56, 84, 128; KRD-15(5)-(6)).
- cardalog #4: - transaction.find_input by output reference (source :49, :104): positional/reference input lookup has no Horn spelling (CU-083 gap-5)
- cardalog #5: - Global-setting resolution (pool_validation.ak:19-56): reference inputs, input-credential inspection, quantity_of value read and inline-datum decode are all unattested (CU-165 gap-1/2; value algebra; output-datum gap)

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

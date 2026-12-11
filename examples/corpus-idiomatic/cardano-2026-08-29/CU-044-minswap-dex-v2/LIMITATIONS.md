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

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-044-minswap-dex-v2.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-044-minswap-dex-v2.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-08-redeemer-key-view.abas (ABA-08), ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-20-function-helper.abas (ABA-20), ABA-20-keyhash-eq.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-rewarding.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20).

## karda

- Wave 4c-2 (FAITHFUL): `PlutusV3.spending[D; R; logic]` with the script parameter authen_policy_id (`PlutusV3.param[`bytes28]`, sidecar r36-batteries/CU-044-minswap-dex-v2.params.json) for the file's spending validator validate_pool (pool_validator.ak:22-139). The datum is the ten-field PoolDatum (types.ak:28-50), the redeemer is Batching / UpdatePoolParameters { action } / WithdrawFeeSharing (types.ak:58-62); a non-spending purpose rejects.
- Batching (pool_validator.ak:34-38): the datum pool_batching_stake_credential is a key of the withdrawals. The V2 Inline(cred) is the V3 withdrawal key cred; a Pointer stake credential never matches in V3 (no row).
- UpdatePoolParameters and WithdrawFeeSharing are modelled in full: the global setting reference input (pool_validation.ak:19-56), the three authorization methods (utils.ak:518-547), has_only_pool_and_author (pool_validation.ak:536-576), a zero mint, the single pool output (pool_validation.ak:438-452), the inline output datum, the MSP token, value equality, the per-action datum field equality and fee bounds (pool_validation.ak:219-334) and the earned fee-sharing amounts (pool_validation.ak:349-425).
- Scope: the file's second validator, validate_pool_batching (rewarding, pool_validator.ak:141-391, with the order processing of order_validation.ak and math.ak for swaps, deposits, withdrawals, zaps and multi-routing), is a separate script with its own parameters (authen_policy_id, pool_payment_cred) and is not stated here; this artifact is the spending script validate_pool, and a rewarding purpose rejects here as it does there. No battery row carries a rewarding purpose from the second script, so the scope note has no DIFF row.
- Value equality (UpdatePoolParameters, WithdrawFeeSharing) is the order-insensitive Plutus value equality with zero entries absent; the source compares the dictionaries structurally. The WithdrawFeeSharing expected value is checked per asset (A, B) and for every other entry in both directions; a zero earned amount on an asset absent from the pool value is not row-tested.
- Datum shape rows (match): the PoolDatum decode is strict. A datum with the wrong tag (tag-1) and a nine-field datum both reject, matching the source typed decode of PoolDatum (types.ak:28-50).
- Net relation: 54-row original-shaped battery, 11 original accepts, 43 original rejects, 54 MATCH + 0 disclosed DIFFs at default and -O1.

## cardalog

- Wave 3f open-world re-expression (PARTIAL): the spending face validate_pool (pool_validator.ak:22-138), Batching arm only (:34-38): the transaction withdrawal map has the PoolDatum pool_batching_stake_credential as a key, nothing else checked. PoolDatum is declared from the sibling types module imported at :21 (Constr 0 [psc, assetA, assetB, totalLiquidity, reserveA, reserveB, feeA, feeB, feeSharingOpt, allowDynamicFee], psc Inline/Pointer credential variant); the gate fires only for an Inline credential equal (as Data) to a withdrawal key. 26-row battery: 5 of 9 original accepts and 17 of 17 original rejects matched, 4 disclosed rows, passing live at default and -O1 with dflt/-O1 agreement.
- Dropped: UpdatePoolParameters (:39-93, three actions) and WithdrawFeeSharing (:95-137) - they read the GlobalSetting oracle from a reference input paid by the authen policy, authorize pool licenses (signature/spend-script/withdrawal-script), require an empty mint and single-pool inputs, and validate output datums/values through sibling pool_validation/utils modules outside the pin. Battery rows 10-12 and 19 are valid specimens of those arms (original accepts, artifact rejects fail-closed); their invalid specimens reject in both. The file's second validator validate_pool_batching (:141-391, WithdrawFrom purpose, sibling order-validation fold) is a separate script with its own pool_payment_cred parameter and is not rendered. The authen_policy_id parameter (:24) is not bound by this artifact because the rendered arm never reads it.
- Net acceptance relation: equal to the Batching arm on every battery row; the update/withdraw arms and the batching validator have no accepting counterpart here (fail-closed by absence).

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

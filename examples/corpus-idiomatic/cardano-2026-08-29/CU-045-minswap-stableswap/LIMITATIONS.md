# LIMITATIONS — CU-045-minswap-stableswap

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Stableswap core inexpressible: get_d/get_y/get_y_d are 255-round Newton iterations with recursion (pool_utils.ak:29-128); all five order steps (454-616, 618-1161) reduce to them - not restated (fail-open on order correctness); CBL-25/28(a)
- License gate (151-165, 1191-1198): license token NAME read + bytearray_to_int + both deadline comparisons unexpressible - not restated; only the finite-validity-range decode is rendered
- ApplyPool batching bookkeeping: input_indexes non-empty (31), uniqueness/length legs (199-209), index-reversed ordering (180-189), user input/output pairing (190-197) - no list algebra; not restated
- check_pool_value output-value census (1171-1189; 315, 417) - no value-flatten/length probe; not restated
- WAF redeemers-dict==1 unique-script leg (310, 412) - no probe; the input census covers this script only (weaker)
- WAF value_balances_out==pool_in_balances (319), accumulated admin-fee difference (321-329), exact withdrawal at fee_to output (330-340) - per-asset list algebra over PoolParams assets; not restated
- Admin-token legs (341-348, 442-448): runtime-index read unexpressible; rendered as value-spent-of-asset(admin)==1 - weaker on index exactness (exact for a supply-1 token spent from the admin input)
- Mint-zero legs (350, 450) rendered as the LP mint entry only - mints of other assets pass (weaker; ADA unmintable)
- UpdateAmp balances list equality (420) inexpressible - only total_liquidity/order_hash compared; amp unconstrained as in source (TODO 419)
- UpdateAmp pool-value-unchanged leg (pool_validator.ak:424-441, expect at :441) - per-asset value algebra over the PoolParams asset list; no probe; not restated (fail-open on that leg)
- Spending-datum decode covers the INLINE datum only - witness/hash-datum pools reject (weaker)
- Continuation-datum probes require an INLINE output datum (source also resolves hash datums via must_find_script_datum, 118-122/280-284/386-390 - weaker) and re-assert only the 3 scalar fields, not the output balances list (weaker)
- Pool output matched by payment credential only vs ApplyPool/WAF full-address filters (95-102, 275-276) - stake-credential corner fail-open (UpdateAmp filter 374-382 payment-only, matches exactly); input census matches the source's payment-credential filter (107-116) exactly
- S9(18) COMP-5 arithmetic ceiling vs the source's unbounded Ints - beyond-18-digit quantities out of spec for the surface
- from_minted_value (254) rendered as signed LP-mint equality; aiken/std positive-part semantics boundary-owned, not re-asserted
- PoolParams has no locked construct and datum relocation would change the PoolDatum ABI: WS-POOL-HASH + NFT/LP/Admin asset identities are disclosed VALUE SPACES placeholders; license_symbol, maximum_deadline_range, assets, multiples, fee, admin_fee, fee_denominator deliberately undeclared (feed only gapped legs) - CBL-30(3) instance/trust-model change — R4-P2 (2026-10-13; clause corrected at the R2 fix round per lane review — the round-1 text misfiled WS-POOL-HASH as external configuration, when it is the pool address's OWN script hash, the artifact's census key): the NFT/LP/Admin asset identities (WS-NFT/LP/ADMIN-POLICY/NAME — other policies' policy ids and token names) are external configuration — the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for these deployment-configuration placeholders — a sidecar value configures what the policy checks, never what the script IS; WS-POOL-HASH — this placeholder is the script's OWN identity (the pool address's own script hash; a spending validator has no self-hash binding) — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the seven deliberately-undeclared parameters stay undeclared: a declared-but-unconsumed parameter adds sidecar obligation, not capability — the consumers are the recorded gaps, not the parameter channel; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- WS-POOL-HASH is a deployment placeholder (no self-hash binding on the spending subject): unresolved, censuses read 0 and every invocation rejects (fail-closed, total)

Lane uncertainties for the reviewer: License: W7 user-ruling promotion row (copyleft/empty corpus record); GPL-3.0-only recorded verbatim as directed, promotion disclosed here per the ask. types.ak/pool_utils.ak/utils.ak were read from the same pinned checkout (commit 0f093d5) to pin constructor tags, field orders, and the Newton-iteration gap; only pool_validator.ak is sha-pinned, and shasum -a 256 matched 3ca2f971...715dc exactly (run this ask). from_minted_value (254) is rendered as signed LP-mint equality; the aiken/std positive-part semantics could not be checked (std not vendored in the checkout) - flagged in banner. Parse/compile NOT run (ask forbids; controller verifies per A6 - locked forms are expected to fail today's pre-lock route). Static checks run this ask: header tokens exact/ordered, zero tabs, IF 17/END-IF 17, EVALUATE 1/1, 14 distinct REJECT literals with intentional within-leg reuse, all 10 CALL names in transform.ml:3568-3584, column ladder matches LOCK, both >72 lines byte-match accepted CU-110 shapes. Reviewer queued; never self-accept.

## pascard
- (retired form, superseded w4c2b) Lane l88 r27 (batch C3, verified centrally):
- (retired form, superseded w4c2b) RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The prior nobody-key body was vacuous (it rejected the source-accepted licensed swaps, deposits, withdrawals, admin-fee withdrawals and amp updates the battery names).
- (retired form, superseded w4c2b) ApplyPool order engine (pool_validator.ak:30-40,454-616): input_indexes/license_index are redeemer payloads with no operand channel (PAS-15(3), PAS-13); OrderDatum decode, OrderStep dispatch, apply_orders fold inexpressible (loops/recursion PAS-15(6)/(7), variants PAS-15(3), Option PAS-15(8)) [CAP:LOOPS].
- (retired form, superseded w4c2b) Stableswap invariant solvers (get_d/get_d_mem/get_y/get_y_d) inexpressible: arithmetic (PAS-15(11)) — branches spell as if-expressions. [CAP:ARITH]
- (retired form, superseded w4c2b) License fence (:151-165, :1191-1198): input-by-index reads, value.tokens lookup, bytearray_to_int and deadline-window arithmetic inexpressible (PAS-15(6)/(11)/(12)); no deadline const fabricated.
- (retired form, superseded w4c2b) Value algebra, address/credential comparisons, datum continuation checks, redeemers-dict single-script census (:95-149, :275-340, :310, :412) inexpressible (PAS-15(6)/(8)/(10)/(12)). [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- (retired form, superseded w4c2b) Honest guards: require(StableSwapInvariantHolds(ctx.TxInfo, ctx.Redeemer)), require(AdminFeeWithdrawalValid(ctx.TxInfo, ctx.Redeemer)), require(AmpUpdateLicensed(ctx.TxInfo, ctx.Redeemer)) spell the source's per-arm policy legs. None has a surface predicate, so check/compile refuse located [PASC-EP-E008] naming the ApplyPool guard (the redeemer stands in as a shape placeholder; no license deadline, admin key or asset policy fabricated, PAS-21(3)).
- (retired form, superseded w4c2b) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is all pool liveness. Review sets the posture (PAS-19).

- (retired form, superseded w4c2b) Redeemer constructor payloads (input_indexes, license_index, admin_index, fee_to_index) have constructor-payload carriers on this surface; every index-driven input/output selection leg is dropped — no input enumeration or output scan form (PAS-15(6), PAS-12) [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN].
- (retired form, superseded w4c2b) ApplyPool's order engine — apply_orders fold, OrderDatum decode, OrderStep dispatch (pool_validator.ak:454-616) — inexpressible: loops/recursion (PAS-15(6)/(7)), variant payloads (PAS-15(3)), Option (PAS-15(8)). [CAP:LOOPS] [CAP:DATUM-NESTED]
- (retired form, superseded w4c2b) Stableswap invariant math (get_d/get_d_mem/get_y/get_y_d, pool_utils.ak:4-140; calculate_exchange/deposit/withdraw_one_coin, pool_validator.ak:618-1092) inexpressible: arithmetic (PAS-15(11)) — branches spell as if-expressions. [CAP:ARITH]
- (retired form, superseded w4c2b) Value algebra — quantity_of/flatten/from_minted_value/tokens; NFT quantity-1 identity, check_pool_value, balances mapping, mint==LP-delta — inexpressible (PAS-15(12)). [CAP:VALUE-SUM] [CAP:MINT]
- (retired form, superseded w4c2b) License fence — license_idx-th input, single license token, bytearray_to_int name decode, deadline window vs validity range (:151-165, :1191-1198) — inexpressible (PAS-15(6)/(11)/(12)); no deadline const fabricated.
- (retired form, superseded w4c2b) Address/credential comparisons — pool address identity, order_hash script-input filter, payment-credential-only output match — stay off-surface (PAS-15(10)).
- (retired form, superseded w4c2b) Datum continuation checks (record equality, inline-or-hash resolution via must_find_script_datum) inexpressible (PAS-15(8)/(11)). [CAP:OUTPUT-SCAN] [CAP:DATUM-NESTED]
- (retired form, superseded w4c2b) dict.size(redeemers)==1 single-script uniqueness (:310, :412): the artifact constrains the spending leg without enumerating redeemers.
- (retired form, superseded w4c2b) PoolDatum/OrderDatum undeclared: List<Int>/ValidatorHash/Address/Option/variant fields undeclarable (PAS-15(3)/(8)/(10)); no expressible guard consumes a datum (CU-016/CU-110 convention). [CAP:DATUM-NESTED] [CAP:DATUM-LIST]
- (retired form, superseded w4c2b) Compile-time PoolParams (nft/lp/admin assets, license_symbol, assets, multiples, fee, admin_fee, fee_denominator, maximum_deadline_range) have no const form and feed only inexpressible legs — nothing fabricated (PAS-21(3)).
- (retired form, superseded w4c2b) Source pins zero signers (authorization is token-gated); the per-branch require Context.Tx.SignedBy(nobody) is the PAS-19(b) fail-closed mechanism (CU-106/CU-103 line), not a translated signer.
- (retired form, superseded w4c2b) Net acceptance: strictly stronger — the artifact accepts nothing; all pool liveness (swaps, deposits, withdrawals, admin-fee withdrawal, amp/stake-credential update) is unreachable (disclosed, not silent).
- (retired form, superseded w4c2b) Assert/expect message strings dropped — no reject channel (PAS-07).

Lane uncertainties for the reviewer: License recorded verbatim as the row states (GPL-3.0-only) per the W7 caveat; this is a user-ruling promotion row, disclosed in the header. Note the pinned checkout itself is split: LICENSE.md is GPLv3 while aiken.toml:3 declares Apache-2.0 — disclosed, not resolved. Reviewer stays `queued`; no self-acceptance. Sibling files of the pinned commit (lib/stableswap/types.ak, utils.ak, pool_utils.ak, plutus.json) were read for ABI ground truth only (CU-115/CU-128 practice); the translated subject is pool_validator.ak alone; lp_minting_policy.ak and order_validator.ak are separate validators and not rendered (single-subject row). Parse gate NOT run — the ask forbids running parsers; the controller owns verification. Shell 2 form matches accepted route-register precedents (CU-103/CU-110/CU-128/CU-043) and is expected to parse.
- (retired form, superseded w4c2b) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 3-arm constr dispatch. Verdict battery pairs-3.json CU-045 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.


- Wave 4c-2b (FAITHFUL, 2026-12-11): the r27 refusal form is retired
  and the unit ships the full `validators/pool_validator.ak`
  spending validator on the original wire shape: PoolParams bound
  whole through the sidecar (`r37-batteries/CU-045.params.json`),
  PoolDatum Constr 0 [balances, total_liquidity, amp, order_hash]
  (types.ak:45-50), OrderDatum and OrderStep over the five kinds
  (types.ak:24-39), PoolRedeemer ApplyPool / WithdrawAdminFee /
  UpdateAmpOrStakeCredential (types.ak:52-56). ApplyPool is rendered
  in full (pool_validator.ak:63-258): the unique pool output and
  pool-credential input, the output datum inline or by hash
  (acc-apply-pool-datum-by-hash), the NFT and pool-value census,
  amp and order_hash continuation (rej-apply-amp-changed), the
  license fence with the decimal deadline read from the license
  token name (acc-apply-exchange; rej-apply-license-expired,
  rej-apply-license-name-nondigit), the reversed input_indexes fold
  (acc-apply-two-orders-reversed; rej-apply-duplicate-indexes) and
  the five order steps with the StableSwap math of pool_utils.ak
  (acc-apply-exchange, acc-apply-deposit, acc-apply-deposit-empty,
  acc-apply-withdraw, acc-apply-withdraw-imbalance,
  acc-apply-withdraw-one-coin; rej-apply-exchange-underpaid,
  rej-apply-deposit-below-minimum), closing on the pool-state
  equality and the LP-only mint (rej-apply-mint-extra-token,
  rej-apply-pool-output-missing, rej-apply-order-receiver-mismatch).
  WithdrawAdminFee (acc-wfee-valid, acc-wfee-datum-by-hash;
  rej-wfee-fee-underpaid, rej-wfee-datum-changed,
  rej-wfee-second-redeemer, rej-wfee-admin-token-missing) and
  UpdateAmpOrStakeCredential (acc-upd-amp-changed,
  acc-upd-stake-changed; rej-upd-value-changed,
  rej-upd-pool-output-two) render the redeemers-map size leg through
  the Tx.Redeemers fold. Every other purpose rejects
  (rej-purpose-minting).
- Battery refs: r37-batteries/CU-045.json (28 rows: 12 accepts,
  16 rejects; runner reports CLAIM-VERIFIED FAITHFUL at default and
  -O1 under the pinned pluc) plus CU-045.params.json and CU-045.log.
- Disclosed corners: the LP mint equality tolerates a single
  explicit zero-quantity LP mint entry when the liquidity delta is
  zero (the source's from_minted_value zero-entry shape is not
  row-tested); trace and assert message strings are dropped (no
  message channel).

- Datum encoding (consumed-subset rule, decided subset, review r31 B2(a)): the spending rows carry the pool datum as Constr 0 [balances, total_liquidity, amp, order_hash], four-field, the PoolDatum wire (types.ak:45-50); the datum-shape check anchors instead on OrderDatum, a six-field record (types.ak:31-38) the order inputs carry, not the spending datum, so the Constr 0 four-field spending rows fall under the consumed-subset rule.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-045-minswap-stableswap.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-045-minswap-stableswap.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-16-const-bytes.abas (ABA-16), ABA-20-function-helper.abas (ABA-20), ABA-20-keyhash-eq.abas (ABA-20), ABA-21-validity-end-fence.abas (ABA-21).

## karda

- Wave 3f (PARTIAL): `PlutusV3.spending[D; R; logic]` with the PoolParams script parameter `pp` (types.ak:58-69, bound through the sidecar r36-batteries/CU-045-minswap-stableswap.params.json) for validate_pool (pool_validator.ak:19-56). The datum is PoolDatum Constr 0 [balances, total_liquidity, amp, order_hash] (types.ak:45-50) and the redeemer is ApplyPool / WithdrawAdminFee / UpdateAmpOrStakeCredential (types.ak:52-56); a non-spending purpose rejects.
- WithdrawAdminFee (pool_validator.ak:259-352) is modelled in full: one output at the pool address, inline or datum-hash datum, NFT held once by input and output, check_pool_value, output datum equal to the input datum, output value balances equal to the datum balances, the fee_to output pays exactly value balance minus datum balance per asset, the admin input holds the admin token once and the mint is zero.
- UpdateAmpOrStakeCredential (pool_validator.ak:355-452) is modelled in full: one output at the pool payment credential (the stake part may change), balances, total_liquidity and order_hash unchanged (the amp may change), NFT held once, check_pool_value, pool value balances unchanged, admin token held once, zero mint.
- Disclosed DIFF (fail closed): ApplyPool (validate_apply_pool, pool_validator.ak:63-258, and the order steps :454-1162: Exchange, Deposit, Withdraw, WithdrawImbalance, WithdrawOneCoin, with the stable-swap D and y Newton iterations of pool_utils.ak:5-95 and the per-order pool-state threading) is not modelled. Every ApplyPool redeemer rejects, so every batch the source accepts is a DIFF row (applypool-withdraw-batch-diff states a one-order Withdraw batch). The ApplyPool reject rows match only because both sides reject; they do not discriminate the artifact.
- Disclosed DIFF (wrong accept) and missing surface: `dict.size(redeemers) == 1` (pool_validator.ak:310 and :412) needs a count of the redeemers map; Karda offers only the keyed lookup `tx.redeemers @ purpose`, and `#tx.redeemers` is refused with KARD-E1024. The artifact does not check it, so a transaction that also runs a second script is accepted for WithdrawAdminFee and UpdateAmpOrStakeCredential (row wfee-extra-script-redeemer-diff). Minimal failing snippet: `logic: {[tx;d;r;own] (#tx.redeemers) = 1 };`.
- Asset lists are walked with `PlutusV3.forRange` bounded at eight pool assets (the pools of this protocol have two or three).
- Datum kinds: the live PoolDatum is Constr 0 [List, I, I, B] (order_hash is a 28-byte hash, a bytes field on the wire) while the wire cite reads the ValidatorHash alias as a Constr kind; every row carries the live kinds, the rows match the source verdict, the fail-closed ApplyPool batch row rejects where the source accepts, and the wrong-accept redeemers row accepts where the source rejects.

- Datum shape rows (match): the PoolDatum decode is strict. A datum with the wrong tag (tag-1, Constr 1 [List, I, I, B]) and a three-field datum (Constr 0 [List, I, I]) reject, matching the source typed decode of PoolDatum (types.ak:45-50).
- Net relation: 39-row original-shaped battery, 6 original accepts, 33 original rejects, 37 MATCH + 2 disclosed DIFFs at default and -O1.

## cardalog

- Wave 3f open-world re-expression (PARTIAL): validate_pool (pool_validator.ak:19-56) parameterized by PoolParams (bound whole from the sidecar, SUB-PARAM-1). Rendered: WithdrawAdminFee (:259-352) and UpdateAmpOrStakeCredential (:355-452) in full - unique pool output (Wfee at the pool input's full address; Update at its payment credential, stake part may change), pool output datum inline or resolved by hash through the datums map, pool NFT quantity 1 in and out, check_pool_value entry shape (:1171-1189: positive stable assets plus two), Wfee's unchanged datum with output balances equal to datum balances and the fee_to output holding exactly input-minus-datum-balance per asset, Update's unchanged balances/total-liquidity/order-hash and pool value balances, the admin token quantity 1 on the admin input, empty mint. 31-row battery: 5 of 5 original accepts and 25 of 26 original rejects matched, 1 disclosed row, passing live at default and -O1 with dflt/-O1 agreement.
- Dropped: ApplyPool (:63-258 with the order steps :692-1162; stable-swap D/y Newton iteration over sibling utils) - every ApplyPool redeemer rejects here (its invalid specimens reject in both). The dict.size(redeemers)==1 conjuncts (:310, :412) are unchecked because the surface reads redeemers only by purpose key: battery row 26 (valid WithdrawAdminFee with a second script redeemer present: the original rejects, the artifact accepts) is the disclosed fail-open row. PoolParams/PoolDatum shapes are the sibling types module imported at :16 (field orders as quoted in LIMITATIONS.md of the Karda lane for the same pin).
- Net acceptance relation: equal on every rendered-leg battery row except the disclosed redeemers-size row; ApplyPool has no accepting counterpart here (fail-closed by absence).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cardalog #2: - Gap: transaction.find_input reference input lookup (pool_validator.ak:28) — no positional/reference input relation on the locked surface.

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
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the ApplyPool pool-output, NFT/value, license, admin-fee and amp legs need output/value traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-045-minswap-stableswap.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-045-minswap-stableswap.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 ApplyPoolKeepsPoolOutput).


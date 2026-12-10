# LIMITATIONS — CU-056-cardano-swaps

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Companion beacon_script endpoints (publish 201-209, mint 211-253, withdraw 255-302) unhostable at the one-purpose LINKAGE boundary (LD-C3): policies recorded in banner only, invocations reject at boundary decode; dapp_hash parameter undeclared (CBL-30(3), CU-055 precedent)
- staking_credential_approves (common/utils.ak 36-59) inexpressible on both Spend arms: no probe reads the own input address's staking credential - pubkey signatory branch (49), script withdrawals branch (53), and the no-staking auto-approve (45) all untestable (CU-055 gap)
- SpendWithMint fails closed after its spelled mint leg: total reject where the source accepts approved opens - strictly stronger, liveness loss (CBL-28(b))
- SpendWithStake rejects totally: approval leg plus has_beacon_script_staking_execution withdrawals has_key (78-86) have no probe spelling
- has_beacon_script_minting_execution (71-76, non-empty mint dict under policy) proxied as value-of-mint-asset(beacon_id, pair_beacon) != 0 - pair-beacon pin where source accepts any token name under the policy (affects reject reason only, arm rejects regardless) — R4MV (2026-10-13): the source-exact form is count-mint-assets-under-policy(beacon_id) >= 1 (CBL-42, the per-policy mint census); the accepted artifact is byte-frozen this wave (goal §0.7) and keeps the proxy as history.
- Own-input find_input hoisted to count-tx-inputs-at-script == 1 census - stronger: rejects txs spending several swap UTxOs that the source validates per input (CU-013 disclosure)
- Corresponding-output scan (swap_output_value 401-477) replaced by count-tx-outputs-at-script == 1 + first-output read probes - stronger: source tolerates other outputs at the swap address; first-position read (CU-050 disclosure)
- Whole-datum equality (utils.ak 424) spelled as twelve per-field pins; the output datum's root Constr tag is unpinned (read-probe caveat, CU-050 disclosure)
- Expiration fence compares tx-valid-to's effective inclusive upper bound against the source's raw Finite bound (get_upper_bound 43-48): one-tick fail-open on open upper bounds, exact on closed; infinite upper errors the probe = reject, matching the source's (Some, None) error (521)
- extract_ask_and_offer_quantity's value-shape expects not restated: extraneous assets in a swap UTxO (utils.ak 141/151/160/164/179/190/197) and a missing ada entry (119) are not rejected - sum probes ignore extraneous tokens and read absent assets as 0 (weaker corners)
- WS-OWN-HASH is the disclosed CBL-30(3) placeholder (VALUE SPACES): unresolved, the census reads 0, the read probes error, and every arm rejects fail-closed — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Beacon-hash generation (54-74) and sorted-pair legs (61-69, 267-271) are valid_swap_output (mint/withdraw) discipline - recorded, not rendered, with their unhostable endpoints
- Wave 3f (lane w3f-cu-056-cabol, 2026-12-09): artifact byte-identical. Battery extended 3 -> 7 rows, all verified with the approved pluc at default and -O1 (14/14 observed == expect_cabol: 0 accept, 5 reject/reject, 1 gap, 1 purpose). The 4 new wire REJECT rows pin the SpendWithMint/Stake keyed rejects, the redeemer dispatch and the datum gate on fully-formed SwapDatum shapes. The Wave 3e-1 CALL "own-script-hash" was trialled as the FAM-2 unblock for WS-OWN-HASH and REVERTED: the CALL compiles but its bound value faults on every typed consumption (bytes positions via EQUALS-BYTES/hash-keyed probes and Data positions via data-equals; only unused/moved/self-compared shapes pass — probes in /tmp/w3f-C1/probe_ownhash*.cabol). The zero-arg own-identity census family (count-tx-inputs-at-own-address, count-tx-outputs-at-own-script, value-paid-to-own-script) covers census/output sums only; input sums and output-datum reads still need a working runtime hash. Class stays RECORDED GAP (take1 gap row preserved).
- Datum gate and own-input census hoisted above the redeemer dispatch - conjunct reorder only, no acceptance change
- Net acceptance relation (CBL-28): neither weaker nor strictly stronger overall - weaker on the open-bound tick, value-shape corners, and the unpinned root tag; stronger on multi-input spends, extra swap-address outputs, and all SpendWithMint/SpendWithStake acceptances; exact on datum gates, continuation pins, closed-bound fence, ada leg, price flux, ask-not-taken

Lane uncertainties for the reviewer: Parser/build not run (the ask prohibits running parsers or compilers; the controller verifies) - locked-surface forms are expected pending-route per A6; I checked margins, block balance, PERFORM targets and intrinsic spellings mechanically. EQUALS-BYTES comparing a datum-bound empty policy id against the x"" sentinel (and cross-width byte operands) assumes the raw-bytes semantics CU-050 relies on when passing x"" probe operands; no prior artifact compares against x"" directly. MOVE of BYTE-STRING LINKAGE children into WS scratch (role setup) is elementary COBOL but not verbatim-attested in the canonical set. tx-valid-to on an infinite upper bound is documented to error (= reject), matching the source's (Some, None) error direction. The purpose token 'certifying' is new to the cabol corpus census (Aiken publish -> Plutus CERT mapping); chosen over CU-055's three-purpose pattern for honesty.

## pascard
- Lane w3f (FAITHFUL, 2026-12-09): the r27 refusal form is retired and the unit ships an artifact on the original wire shape. SwapDatum (twelve fields, two_way_swap/types.ak:5-20), SwapRedeemer (SpendWithMint = Constr 0, SpendWithStake = Constr 1, TakeAsset1 = Constr 2, TakeAsset2 = Constr 3, two_way_swap/types.ak:22-27) decode strictly; dapp_hash is the deployment parameter DappHash from r37-batteries/CU-056.params.json. SpendWithMint and SpendWithStake check extra_signatories (staking_credential_approves, common/utils.ak:36-59, plus the beacon mint or the beacon withdrawal, rows acc-spend-with-mint-key-signed, acc-spend-with-mint-no-staking-credential, acc-spend-with-mint-script-stake-withdrawn, rej-spend-with-mint-pointer-stake, rej-spend-with-mint-no-beacon-mint, acc-spend-with-stake-key-signed, rej-spend-with-stake-no-beacon-withdrawal, rej-spend-with-stake-key-withdrawal-is-not-script); TakeAsset1 and TakeAsset2 (valid_swap, two_way_swap/utils.ak:480-592: expiration rows acc-take1-expiration-boundary, rej-take1-expired, rej-take1-expiration-no-upper-bound; the first output carrying the input datum with prev_input = Some(input_ref) at the whole swap address, rows rej-take1-prev-input-missing, rej-take1-output-at-other-stake-address, rej-take1-first-matching-output-binds; the beacon and extraneous-asset checks of extract_ask_and_offer_quantity, rows rej-take1-extra-asset-in-output, rej-take1-beacon-missing, rej-take1-beacon-quantity-two, acc-take1-same-policy-assets, acc-take1-ada-pair; the ada rule, rows acc-take1-ada-deposited, rej-take1-ada-withdrawn; the cross-multiplied price with the price of the asset taken, rows rej-take1-underpaid, acc-take2-price-asset2, rej-take2-uses-asset2-price-not-asset1; ask not taken, row rej-take1-ask-taken); beacon_script mint and withdraw (beacon_destination_check, two_way_swap/utils.ak:322-396: rows acc-mint-valid, acc-mint-two-valid-outputs, rej-mint-beacons-without-staking, rej-mint-only-two-beacon-kinds, rej-mint-four-beacon-kinds, rej-mint-wrong-beacon-id, rej-mint-assets-unsorted, rej-mint-unsorted-by-name, rej-mint-prefix-name-order, acc-mint-prefix-name-order, rej-mint-wrong-pair-beacon, rej-mint-wrong-asset1-beacon, rej-mint-wrong-asset2-beacon, rej-mint-asset1-price-denominator-zero, rej-mint-asset2-price-numerator-negative, rej-mint-expiration-not-minute, rej-mint-extra-asset, acc-withdraw-valid, rej-withdraw-from-key) and publish (rows acc-publish-register, rej-publish-unregister, rej-publish-delegate). The asset order check is a lexicographic bytearray compare built from padded big-endian integers (no compiler change).
- Battery refs: r37-batteries/CU-056.json ({N} rows: {A} accepts, {R} rejects; runner reports CLAIM-VERIFIED {CLS} at default and -O1 under the pinned pluc).
- Disclosed corners: the ledger's normalised Values never hold duplicate policy or token keys, so entries are walked without the Aiken Dict duplicate handling; a certificate counts as RegisterCredential iff its constructor index is 0 (its fields are not inspected; no battery row has a malformed registration); the beacon script's redeemers are ignored as in the source; trace and error strings are dropped (no message channel); off-chain code is not rendered; the one-way swap (one_way_swap.ak) is a separate unit.
- (retired form, superseded w3f) Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w3f) RECORDED GAP: this unit ships no artifact. All four swap arms accept unconditionally: each accepts source-rejected transactions (CU-056.prefail.json logs three mismatches). Staking-credential approval, beacon mint/stake execution and valid_swap terms are inexpressible (PAS-10/11/12).
- (retired form, superseded w3f) Honest guard: per-arm require(SwapStakingMintApproved / SwapStakingStakeApproved / SwapTakeAsset1Valid / SwapTakeAsset2Valid (ctx.TxInfo)), naming staking_credential_approves and valid_swap (two_way_swap.ak:21-196).
- (retired form, superseded w3f) Measured refusal: proposed-CU-056.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 132:15; no artifact is written. See CU-056.verification.md for commands, exits and the runner logs.
- (retired form, superseded w3f) Batteries: CU-056.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-056.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w3f) Whole swap_script policy inexpressible: all four redeemer branches are bare-accept dead branches (PAS-19(c) documented fail-open); net acceptance relation strictly weaker on the spending subject - every source-accepted spending tx is accepted and source-rejected ones (wrong price, no swap output, no staking approval, no beacon execution, missing datum) also pass [CAP:OUTPUT-SCAN].
- (retired form, superseded w3f) beacon_script (two_way_swap.ak:200-303) unmapped entirely - certifying publish (:201-209), minting (:212-253), rewarding withdraw (:256-302) - one program/one purpose per file (PAS-01/PAS-17); certifying/rewarding are additionally unexercised purposes (PAS-15(13)).
- (retired form, superseded w3f) Staking-credential-approval leg (common/utils.ak:36-59): the staking key hash is runtime-derived from the input address, outside SignedBy's reach; the approval leg stays uncarried.
- (retired form, superseded w3f) Beacon mint-execution leg (common/utils.ak:71-76) inexpressible: no mint-value access (PAS-15(12)); MintsExactlyOne deliberately not reused - it would fabricate a quantity condition the source never states (CU-104 wording).
- (retired form, superseded w3f) Beacon stake-execution leg (common/utils.ak:78-86): the artifact carries no beacon-execution leg; spends invoking the beacon path pass unconstrained.
- (retired form, superseded w3f) TakeAsset corresponding-output search (two_way_swap/utils.ak:401-477) inexpressible: output iteration/recursion (PAS-15(6)/(7)), datum construction prev_input=Some(input_ref) (PAS-15(8), no OutputReference type), address equality (PAS-15(10)) [CAP:OUTPUT-SCAN].
- (retired form, superseded w3f) Swap extraction legs (extract_ask_and_offer_quantity with beacon_check foldl over the beacon args, two_way_swap/utils.ak:79-212) and price checks (offer_taken * price ratio with ask_given >= 0, :563-591) are inexpressible: Value operations and arithmetic beyond >= (PAS-15(11)/(12)). [CAP:VALUE-SUM] [CAP:ARITH]
- (retired form, superseded w3f) Expiration fence invalid-hereafter <= expiration is not rendered on this arm (hereafter <= expir over the (expiration, invalid_hereafter) pair, two_way_swap/utils.ak:517-522). The artifact renders no time fence on this arm (expiration Option<Int> has no surface type); the arm stays time-unconstrained, fail-open.
- (retired form, superseded w3f) 1-minute expiration-interval rule expir % 60000 == 0 is unmapped ((expiration_, invalid_hereafter) check with expir % 60000, two_way_swap/utils.ak:256-262) (modulo arithmetic, PAS-15(11)); sits in the unmapped beacon path.
- (retired form, superseded w3f) Datum record dropped: all twelve SwapDatum fields (two_way_swap/types.ak:5-20) are typed outside {PaymentKeyHash, Integer} (PAS-15(10)) and none feeds an expressible guard - nothing fabricated (PAS-21(3), CU-104/CU-113 wording); the expect Some(SwapDatum) missing/malformed-datum rejection (two_way_swap.ak:28/50/94-107/160-173) is not carried.
- (retired form, superseded w3f) beacon_script's dapp_hash: ScriptHash parameter outside the PAS-26 evidenced type set (`PaymentKeyHash`, `Integer`, raw `Data`); recorded in the header, not instantiated (CU-047 precedent). R4-P2 sharpening (2026-10-13): the PAS-26 parameter channel exists but does not serve this parameter: `ScriptHash` is outside the PAS-26 evidenced type set (`PaymentKeyHash`, `Integer`, raw `Data` — a `dapp_hash: ScriptHash;` item refuses PASC-E2322 naming that set), and the mapped spending validator never consumes the parameter (the beacon_script legs are unmapped, bullets above), so a raw-`Data` declaration applies through the sidecar yet stays unread (PASC-E2323, probe-measured). Named residual: type outside the sanctioned set plus a missing consuming shape in this artifact.
- (retired form, superseded w3f) Aiken trace message strings (trace_if_false diagnostics) dropped - no reject channel (PAS-07).

- (retired form, superseded w3f) Lane uncertainties for the reviewer: Subject selection: the pinned file holds two validators; I rendered the spending swap_script (the row's DeFi subject; CU-050 precedent) and dropped the beacon_script's three legs - a reviewer could prefer the minting beacon leg (the W3-token-shaped half); the dual-validator split is disclosed in the header for controller reconciliation. Form choice: an all-accept exhaustive case (mirrors the source's total when, pins the 4-constructor ABI) vs a redeemer-unconstrained bare accept (CU-113 shape) are semantically identical; I chose the dispatch. Datum: a coerced `expiration: Integer` field could document part of the ABI but would invent a None-sentinel; I kept nothing (PAS-21(3)). Parse gate NOT run by this lane (lane law: controller verifies); the sha256 check ran and matched.
- (retired form, superseded w3f) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: none (accept-all); 4-arm constr dispatch. Verdict battery pairs-3.json CU-056 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 13 contexts.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-056-cardano-swaps.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-056-cardano-swaps.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-16-empty-sentinel.abas (ABA-16), ABA-20-arith-mul.abas (ABA-20), ABA-20-certifying.abas (ABA-20), ABA-20-function-helper.abas (ABA-20), ABA-20-infile-type.abas (ABA-20), ABA-20-int-mod.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-rewarding.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20), ABA-21-validity-end-fence.abas (ABA-21).
- Refused by the open-world frontend: ABA-21-bound-value.abas (ABA-21): a validity bound read as a value is refused: Ctx.Validity is only a fence argument (validity bound fence).

## karda

- Spending face fails closed: the policy states no rule and rejects every spend (0b) — net acceptance relation strictly stronger than the source, which admits authorized, beacon-carrying, correctly priced swap spends (KRD-17(b), CU-019 posture).
- No redeemer reaches the policy (KRD-15(4)): the SpendWithMint/SpendWithStake/TakeAsset1/TakeAsset2 dispatch is unstatable; obligations inventoried in policy comments.
- Staking-approval signer leg (common/utils.ak:50) has no expressible subject — the spent output's staking credential is address-derived, neither a validator parameter nor a datum field, so no KRD-19(3) relocation exists.
- Mint/withdrawal inspection (tx.mint, withdrawals) is unstatable (KRD-15(6)): both beacon-execution legs of SpendWithMint/SpendWithStake are dropped.
- Input/output/value traversal and per-output inline-datum reads are unstatable (KRD-15(5)): the TakeAsset legs' beacon-completeness, continuation-output, and datum-equality checks are dropped.
- Price-flux arithmetic (offer_taken * price.numerator <= ask_given * price.denominator) and the ask-flux >= 0 leg are unstatable — no arithmetic in the sanctioned set (CU-089 precedent).
- The validity-range upper bound has no sanctioned view (CU-089 precedent): the expiration-vs-invalid-hereafter legs of valid_swap and beacon_destination_check are unstatable; only tx[`validity;`from] is documented.
- No minting/certifying/rewarding combinator exists (KRD-15(2)): beacon_script's three faces take the no-export posture (CU-084/CU-201); the dapp_hash parameter (200) drops with the faces — no datum module exists to receive it and no identity-literal spelling exists to pin it (KRD-12).
- beacon_script's sha2_256 beacon derivations, price positivity, asset1<asset2 ordering, and mod-60000 expiration intervals are kept as contract-in-comments only, not approximated.
- SwapDatumV1 field spellings beyond PubKeyHash/POSIXTime (policy-id/asset-name byte strings, rational records, option fields) are module-record-owned per the adjudicated convention — unattested on the locked contract.
- Parse gate not run — lane law L-4 forbids lane builds/parsers; the controller verifies (A6 accepted-pending-route).

Lane uncertainties for the reviewer: Purpose token: the source carries four purposes; the header spells spending/minting/certifying/rewarding (rendered face first, then the beacon faces; CU-016 precedent) — the controller may normalize per the CU-037 F-2 referral. Stand-in module name SwapDatumV1 is reused from CU-097 for a different record; per-unit stand-ins are the convention and this unit's record is pinned in the banner. Datum field spellings beyond PubKeyHash/POSIXTime (byte strings, rationals, options) are module-record-owned per the adjudicated CU-011/CU-019/CU-144 convention. Helper-leg semantics are cited from the corpus snapshot's lib modules at the same pinned commit; they are context for the pinned validator file, not separately pinned rows. Parse gate NOT run (lane law L-4; locked forms are accepted-pending-route per the style guide's verification note).


## cardalog

- SpendWithMint/SpendWithStake staking-credential approval (staking_credential_approves, common/utils.ak:36-59) is a recorded gap: no attested relation reads tx inputs or exposes addresses/credentials, so both branches accept without it.
- SpendWithMint beacon mint-execution check (tx mint field, common/utils.ak:71-76) is a recorded gap: the mint field is unexposed on the locked surface (CU-084/CU-201 disposition).
- SpendWithStake beacon staking-execution check (withdrawal keyed by Script(beacon_id), common/utils.ak:78-86) is a recorded gap: no withdrawals relation exists.
- Expiration-backing check (hereafter <= expiration, utils.ak:517-522 and 256-262) is a recorded gap: no validity UPPER-bound relation exists on the locked surface (only tx_validity_start/2 attested; CU-089 gap).
- Value-flux extraction (extract_ask_and_offer_quantity, utils.ak:79-212: exactly-one beacon counts, wrong-beacon/extraneous-asset errors, offer/ask/ada split) is a recorded gap: no value/token-quantity relations.
- Continuing-output discovery (swap_output_value, utils.ak:401-477: same-address output whose inline datum equals the input's except prev_input=Some(input_ref)) is a recorded gap: no outputs relation, no whole-datum equality.
- Ada-deposit-only rule (utils.ak:569-577) is a recorded gap: subtraction comparison over computed flux is unattested.
- Price bound offer_taken*numerator <= ask_given*denominator and ask guard ask_given >= 0 (utils.ak:582-591) are recorded gaps: multiplication/subtraction over computed flux is unattested.
- beacon_script certifying publish leg (RegisterCredential-only, two_way_swap.ak:201-209): no certifying purpose head constructor and no certificate shape -> no clause, header-carried (reject-all there).
- beacon_script minting leg (beacon_destination_check utils.ak:322-396 + valid_swap_output utils.ak:215-317: exactly three beacons one of each, DApp script address with staking, inline datum, sha2_256 pair/asset beacon derivations with empty-id 00 substitution, byte concatenation, sorted pair, price positivity, 1-min expiration granularity): no minting head, no output walk, no sha2_256 -> no clause, header-carried (reject-all there).
- beacon_script rewarding withdraw leg (policy_id re-extracted from the Script credential, two_way_swap.ak:291-294, plus the same destination check): no rewarding head constructor -> no clause, header-carried (reject-all there).
- Net acceptance relation (CLG-17): weaker than the source on all four spending branches; strictly stronger on the three beacon_script purposes (stated in the header per CLG-17).
- dapp_hash parameter: recorded only, not relocated to a datum, no deployment fact or hex literal fabricated (CLG-19.3; CU-051/CU-095 disposition).
- Redeemer dispatch rides the pre-lock tx_redeemer_constr (pending-route): redeemer-pattern clause heads are unattested (CLG-15).
- LD-D3 directive declarations on tag/selected relations: authority-sanctioned supplemental forms, unattested in canonical .clog sources (CLG-12).
- Datum module swap_datum_v1 is a named import but not a resolvable product at base commit (accepted-pending-route, A6); Rational/Option datum substructure kept as single fields (documented shape choice).
- No traversal_bound declared: no clause enumerates signatories (the only signer-shaped condition rides the gapped address read); unused bounds are located errors (LD-D2, CLG-13).
- Accepted-pending-route per A6: the locked fixture itself fails today's check route; per the work order this lane ran no builds/parsers/compilers - the controller verifies.

Lane uncertainties for the reviewer: 1) Aiken's publish handler is read as the certifying (certificate) purpose from the source's Certificate/RegisterCredential types (two_way_swap.ak:4,201-207); the purpose token records 'certifying'. 2) Tag numbering 0-3 follows Aiken constructor declaration order, the CU-005/CU-089/CU-095 convention; no runtime check of actual constructor indices was possible (no builds allowed). 3) swap_datum_v1 is a named locked-surface import, not a resolvable product: the 12-field order and byte-typing of policy-id/asset-name positions are this artifact's documented declaration pending the schema product. 4) The mint handler's policy_id argument (the script's own policy id) is described in the header but has no call site (gapped leg). 5) Rung (a) expressible-subset clauses for the four spending branches follow the accepted CU-097 Swap-leg and CU-005 BID-leg precedents; a senior reviewer preferring rung (b) for SpendWithMint/SpendWithStake can drop those clause bodies without touching the dispatch skeleton. 6) Reviewer is queued; no review ran in this lane.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cardalog #6: - Continuing-output discovery (swap_output_value, utils.ak:401-477: same-address output whose inline datum equals the input's except prev_input=Some(input_ref)) is a recorded gap: no outputs relation, no whole-datum equality.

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

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (compile refusal E3103 at :227 stands), rows=0.
- Verify: agent-verify-w1w3 7-row probe table (4 over-accept demos reproduce ONLY with a 12-field probe sidecar; the in-tree unit does not compile to an artifact).
- Located blockers: withdrawals/mint reads, datum equality, price mul/div, value flux. CAP-DATUM-PRODUCT retired (schema exists, arity-mismatched at use site).
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the TakeAsset continuation-output, staking-approval, mint/withdrawal and price-arithmetic legs need output/value traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-056-cardano-swaps.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-056-cardano-swaps.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 TakeAssetSettlesBeaconsToContinuation).

# LIMITATIONS — CU-043-sundaeswap-v3-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- CreatePool A-reserve leg (T-31-grade r2 fresh-eyes find, controller-applied): the source's ada branch has no A-quantity slot
  (pool.ak:616-647 folds every ada-policy asset into the lovelace slot; pool_quantity_a feeds only the expected-lovelace sum and the
  zero-LP expect, both spelled separately) — the artifact's A-quantity comparison now reads the raw reserve (WS-A-AMT), trivially consistent
  in both branches exactly as the source's a-slot is; the earlier sans-fee comparison would have rejected every ada-pair CreatePool with
  positive initial protocol fees (r2 dossier CU-043-...-cabol R2-F1).
- Spend entry (PoolScoop + Manage arms) is a dropped subject: total (reject) at the boundary decode; the process_orders batch executor, order-count census, amortized fees, protocol-fee accounting, market-open gate, authorized-scooper check, stake-credential and datum immutability legs are recorded in the banner, not rendered.
- The separate manage validator (WithdrawFees/UpdatePoolFees via sundae/multisig.satisfied) is a dropped subject: total (reject).
- System consequence: LP deposits/withdrawals and pool burns cannot complete under this artifact alone (their spend-side authorizer rejects all).
- Mint whole-value equality (CreatePool pool.ak:443; BurnPool 553) restated per-name only: extra mint entries under the own or any other policy pass (fail-open). — R4MV (2026-10-13): the exact whole-value mint equality is now expressible (per-name value-of-mint-asset + count-mint-assets-under-policy = 1 + count-mint-assets = 1, CBL-42); the accepted artifact is byte-frozen this wave (goal §0.7), so the sharper restatement stays recorded, not rendered.
- Settings authentication re-keyed from the (settings_policy_id, "settings", 1) NFT gate to first-reference-input-at-placeholder-address — a CBL-30(3) trust-model relocation: fake datums paid at that address authenticate (fail-open); a settings UTxO elsewhere fails; as shipped (VALUE SPACES) the CreatePool arm rejects all (fail closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — a declared SETTINGS-POLICY-ID parameter with the policy id applied from the sidecar is the sanctioned spelling for the source's settings NFT gate; the re-keyed first-reference-input trust-model deviation stands as recorded history (goal §0.7).
- authorized_staking_keys leg (pool.ak:504-508) dropped: pool outputs with unauthorized stake credentials pass (fail-open).
- Metadata reference-token quantity leg (pool.ak:467-472) dropped: the admin output need not carry the (100) token (fail-open).
- has_expected_pool_value distinct-token-count legs dropped: junk tokens in the pool output pass (fail-open; the pool.ak:268 freeze concern).
- PoolDatum arity cast not re-asserted beyond read fields 0-4/7: extra-field datums pass (the CU-010 corner).
- Inline-only decodes for settings and pool datum — matches the source's own expect InlineDatum (same verdict, not a deviation).
- S9(18) COMP-5 width: is_sqrt and reserve products exceed 18 digits on large pools where Aiken's unbounded Int stays exact (out-of-spec corner).
- Stronger-than-source substitutions disclosed: census==1 pinning (two outputs at the pool script reject) and explicit negative-index rejects (same verdict as the source's expects).
- Source TODO comments dropped (non-policy annotations).

Lane uncertainties for the reviewer: Source sha256 verified this ask: shasum -a 256 on the pinned pool.ak returned exactly ceaa909e...8cc8d5a. License recorded exactly as given ('unknown') — a W7 user-ruling promotion whose corpus license record is empty; disclosed here per the ask. No builds, parsers or compilers were run (work-order prohibition; controller verifies) — locked-form artifacts are accepted-pending-route per A6. Compositions flagged in the banner for the queued senior review: FUNCTION SLICE-BYTES argument order (start, length, bytes — attested by accepted CU-060/CU-213/CU-228/CU-229), APPEND-BYTES with width-exact x-literal VALUE prefixes, the Void = Constr 0 pin (Aiken single-constructor rule, not an in-repo wire pin), TxOutRef reads of TX-INPUTS on the V3 wire (each input element is a Constr whose field 0 is the OutputReference; the locked SPENDING-REF form applies to that nested field), and data-equals on whole Address payloads (CU-115 flagged, pending-review idiom). This lane never self-accepts.

## pascard
- (retired form, superseded w4c2b) Lane l88 r27 (batch C3, verified centrally):
- (retired form, superseded w4c2b) RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The market-open fence (pool.ak:261, spelled StartsAfter) is necessary but not sufficient; the authorizing remainder is inexpressible, and the prior nobody-key body was vacuous (it rejected the source-accepted scoops and manage invocations the battery names).
- (retired form, superseded w4c2b) Authorized-scooper leg (pool.ak:243-255) inexpressible: settings datum rides reference inputs (no accessor, PAS-15(6)/(8)) and the scooper/signatory match indexes two lists by redeemer payloads (PAS-15(6), PAS-13) [CAP:REF-INPUT].
- (retired form, superseded w4c2b) Honest guards: require(AuthorizedScooperPresent(ctx.TxInfo, ctx.Redeemer)) spells the PoolScoop authorization leg (:243-255); require(ManageStakeAuthorized(ctx.TxInfo, ctx.Redeemer)) spells the manage authorization leg (:305-333). Neither has a surface predicate, so check/compile refuse located [PASC-EP-E008] naming the scooper guard (the redeemer stands in as a shape placeholder; no key hash fabricated, PAS-21(3)).
- (retired form, superseded w4c2b) Scoop execution, fee arithmetic, mint census, value census and continuing-output legs (:117-118, :137-140, :226-231, :288-303, :577-681) remain dropped as recorded (recursion, value algebra, output reads — PAS-15(6)/(7)/(8)/(11)/(12)).
- (retired form, superseded w4c2b) Oracle note: the pinned pool.ak fetch returns 404 this round; the verdicts rest on the SOURCE.md pin plus the LIMITATIONS.md line quotes above.
- (retired form, superseded w4c2b) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the pool's liveness. Review sets the posture (PAS-19).

- (retired form, superseded w4c2b) Authorized-scooper leg (pool.ak:243-255) inexpressible: settings datum rides reference inputs (no accessor, PAS-15(6)/(8); CU-165 recording) and the scooper/signatory match indexes two lists by redeemer payloads (PAS-15(6), PAS-13) - carried as fail-closed SignedBy(56-zero nobody), PAS-19(b); the FC03 const-set form would need fabricated key hashes (A7/PAS-21(3))
- (retired form, superseded w4c2b) Scoop execution (process_orders, pool.ak:166-217 + lib/calculation/process) dropped: recursion over ordered inputs/outputs/datums/withdrawals needs loops and recursion (PAS-15(6)/(7))
- (retired form, superseded w4c2b) Fee arithmetic dropped: amortized base fee ceiling division (:137-140), expected_fees_collected (:226-227), protocol-fee equalities (:230-231, :290-292) - arithmetic beyond the evidenced >= (PAS-15(11)); the :140 >= 0 guard has no reachable operand [CAP:ARITH]
- (retired form, superseded w4c2b) Mint check minted_correct_pool_tokens (:577-599) dropped: mint-token dict operations; PAS-11 bars invented accessors and MintsExactlyOne/AuthoritySpent would fabricate quantity/reference conditions the source never states (CU-104/CU-113 wording)
- (retired form, superseded w4c2b) Value census has_expected_pool_value (:603-681) dropped: value flatten/fold/quantity algebra (PAS-15(6)/(11)/(12))
- (retired form, superseded w4c2b) Continuing-output checks dropped: pool payment-credential equality (:117-118), field-unchanged datum conjunction and stake-credential equality (:295-303), circulating_lp equality (:288) - no output/output-datum reads on this surface (PAS-15(8) family) [CAP:OUTPUT-SCAN]
- (retired form, superseded w4c2b) Manage spend arm (pool.ak:305-333) dropped: transaction.redeemers fold, Withdraw(Script(..)) script-purpose pattern, ManageRedeemer decode, own-input-index equality (PAS-15(3)/(6)/(8))
- (retired form, superseded w4c2b) Mint entry not rendered (dual-purpose disclosure): CreatePool/MintLP/BurnPool wholly inexpressible - output-by-index reads, InlineDatum decode, blake2b_256/bytearray ops, asset-class ordering compare, value/mint algebra, sqrt check; PAS-01 one program per file; PoolMintRedeemer wire order MintLP=0/CreatePool=1/BurnPool=2 recorded here only (lib/types/pool.ak:64-88) [CAP:OUTPUT-SCAN] [CAP:HASH-BLAKE] [CAP:VALUE-SUM] [CAP:MINT] [CAP:ARITH] [CAP:CONCAT]
- (retired form, superseded w4c2b) Manage validator (pool.ak:703-871) not rendered: withdraw-0 stake script = rewarding purpose, unexercised on this surface (PAS-15(13)); multisig.satisfied recursive tree, outputs list.at, lovelace/value algebra, datum reconstruction inexpressible [CAP:LOOPS] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH]
- (retired form, superseded w4c2b) Datum record is the consumed subset (market_open: Integer only); the other seven PoolDatum fields are non-declarable (ByteArray/pair/Option - PAS-15(3)/(8)/(10)) or non-consuming - artifact datum decode weaker than the source's full PoolDatum expect (pool.ak:61)
- (retired form, superseded w4c2b) Redeemer payloads (signatory_index, scooper_index, input_order): fields bind via constr (CU-022 precedent); the index operands stay unread because their uses need list indexing and input enumeration [CAP:INPUT-ENUM]. Spend validator orders datum then redeemer (validators/pool.ak:55-57). PoolScoop=0, Manage=1 wire order comes from sibling files off the pinned path, no shift - see lane uncertainties
- (retired form, superseded w4c2b) Validator parameters manage_stake_script_hash/settings_policy_id have no form on this surface and feed only dropped legs; nothing fabricated (PAS-21(3))
- (retired form, superseded w4c2b) Posture: both branches fail closed (nobody placeholder) - net acceptance relation strictly stronger than the source; the pool's liveness (scoops, manage actions) is unreachable on this artifact; the market-open fence stays live but is unreachable in effect
- (retired form, superseded w4c2b) License recorded `unknown` exactly as pinned by the work order (empty corpus record; W7 user-ruling promotion) - never invented, upgraded, or omitted
- (retired form, superseded w4c2b) Parse gate not run (forbidden for this lane: no parsers/compilers/builds); shell-2 route-register form expected to parse - controller verifies (accepted-pending-route convention)

Lane uncertainties for the reviewer: License recorded exactly `unknown` per the work order — the row is a W7 user-ruling promotion with an empty corpus license record; controller owns the registry disclosure. ABI facts (PoolRedeemer/PoolMintRedeemer/ManageRedeemer constructor order, PoolDatum field types, market_open: Int) and the StartsAfter ground (vendored aiken-lang/stdlib v2.1.0, interval.ak:389-399; SundaeSwap pins v2 unvendored) come from sibling files off the pinned path/sha, per the CU-165 convention. The datum record is the consumed subset (market_open only), so the artifact decode is weaker than the source's full PoolDatum expect — CU-107/CU-128 records-when-fields-feed-guards convention. Requires are ordered nobody-then-StartsAfter mirroring source guard order; net relation identical either way. Parse gate NOT run (ask forbids parsers/compilers/builds); shell-2 route-register form expected to parse; controller verifies. Pre-existing modifications visible in git status (lode/STATE.md, src/cli_args.ml, src/midnight/backend.ml, migration-ledger.json) are not mine; my only footprint is the new CU-043 directory.
- (retired form, superseded w4c2b) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), StartsAfter(market_open); 2-arm constr dispatch. Verdict battery pairs-3.json CU-043 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.

- Wave 4c-2b (FAITHFUL, 2026-12-11): the r27 refusal form is retired
  and the unit ships the pool multivalidator on the original wire
  shapes: one multi-purpose program dispatching Spending (PoolScoop,
  Manage) and Minting (CreatePool, MintLP, BurnPool), with
  manage_stake_script_hash and settings_policy_id bound through the
  sidecar (`r37-batteries/CU-043.params.json`). PoolScoop renders
  the batch in full (pool.ak:84-304; lib/calculation/process.ak):
  the settings datum first (for every redeemer), the pool output
  census, the order census and amortized fee, the uniqueness flag,
  order-datums inline or by hash (acc-scoop-order-datum-by-hash),
  and the five kinds (acc-scoop-donation, acc-scoop-swap-offer-full,
  acc-scoop-swap-bid, acc-scoop-swap-partial-takes,
  acc-scoop-deposit, acc-scoop-withdraw, acc-scoop-record) plus
  Strategy with the signed execution (acc-scoop-strategy-signature
  over the serialised execution; acc-scoop-strategy-script over the
  withdrawals fence), closing on the fee collection, the minted-LP
  census, the authorized scooper, the market-open fence
  (rej-scoop-market-closed, rej-scoop-unauthorized-scooper,
  rej-scoop-order-missing, rej-scoop-fee-undercollected,
  rej-scoop-max-fee-too-low, rej-scoop-swap-overpaid,
  rej-scoop-datum-changed, rej-scoop-duplicate-order) and
  has_expected_pool_value. Manage reads the manage stake script's
  WithdrawFees / UpdatePoolFees redeemers through the Tx.Redeemers
  fold (acc-manage-withdraw-fees, acc-manage-update-fees;
  rej-manage-wrong-pool-input, rej-manage-no-withdrawal). Mint
  renders CreatePool with the canonical byte order, the derived
  pool id and the bounded-`for` is_sqrt (acc-createpool-token-pair,
  acc-createpool-ada-pair; rej-createpool-lp-not-sqrt,
  rej-createpool-assets-unordered, rej-createpool-fee-too-low,
  rej-createpool-wrong-identifier, rej-createpool-stake-without-inline),
  MintLP (acc-mintlp-valid;
  rej-mintlp-nft-minted) and BurnPool (acc-burnpool-valid;
  rej-burnpool-extra-mint); other purposes reject
  (rej-purpose-certifying).
- Battery refs: r37-batteries/CU-043.json (35 rows: 17 accepts,
  18 rejects; runner reports CLAIM-VERIFIED FAITHFUL at default and
  -O1 under the pinned pluc) plus CU-043.params.json and CU-043.log.
- Disclosed: the separate `manage` stake validator (the withdraw-0
  rewarding script, pool.ak:702-871, with the multisig walk) is a
  distinct script and is not rendered; this program renders the
  pool validator whose Manage spend arm consumes that script's
  redeemers. The settings datum's nested multisig, address,
  rational and credential fields are carried as the decoded record
  fields the pool reads; malformed nested settings shapes beyond
  the pool-read fields are not row-tested. Explicit
  zero-quantity value entries are tolerated by the value-equality
  legs (every row's ledger value shape is canonical). Trace and
  assert strings are dropped (no message channel).

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-043-sundaeswap-v3-contracts.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-043-sundaeswap-v3-contracts.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-08-redeemer-key-view.abas (ABA-08), ABA-13-foreach-ok.abas (ABA-13), ABA-20-function-helper.abas (ABA-20), ABA-20-function-ok.abas (ABA-20), ABA-20-let-arith.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-rewarding.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20), ABA-21-validity-end-fence.abas (ABA-21).

## karda

- Wave 3f (PARTIAL): `PlutusV3.dispatch[PlutusV3.spending[PD; PR; spendLogic]; PlutusV3.minting[MnR; mintLogic]]` for the dual validator `pool` (pool.ak:41-561) with the script parameters manage_stake_script_hash and settings_policy_id (sidecar r36-batteries/CU-043-sundaeswap-v3-contracts.params.json); other purposes reject (else(_) { fail }, pool.ak:558-559). The spend datum is Some(PoolDatum) (lib/types/pool.ak:6-34); a missing datum rejects.
- Spend Manage (pool.ak:305-333) is modelled in full, including the settings datum read that runs for every redeemer (find_settings_datum, lib/types/settings.ak:41-52: the first reference input, exactly the lovelace entry plus one entry of settings_policy_id, the token `settings` once, inline SettingsDatum of twelve fields): the redeemers map holds the withdrawal of the script credential manage_stake_script_hash, its ManageRedeemer is decoded and names this pool input index. The source folds over the whole redeemers map; the artifact looks up the one key, which is the same result because purposes are unique keys.
- Mint is modelled in full: MintLP (pool.ak:533-546), BurnPool (pool.ak:547-554) and CreatePool (pool.ak:343-518 with has_expected_pool_value pool.ak:603-682, is_sqrt and fees_in_legal_range of shared.ak): canonical asset order, the pool id blake2b_256(first input txid ++ "#" ++ index byte) with four bytes dropped, the exact ref/NFT/LP mint, the pool output value entry count and lovelace, the metadata output address, ref token and Void datum, the authorized staking key and the payment credential.
- Disclosed gap (DIFF row): PoolScoop (pool.ak:84-304 with calculation/process.ak, swap.ak, deposit.ak, withdrawal.ak, donation.ak and strategy.ak: the batch order processing and the pool state math) is not modelled. Every PoolScoop redeemer rejects (fail-closed; the spend arm accepts only Manage). The row `diff-poolscoop-donation-batch-accepted` is the disclosed DIFF: a one-order Donation batch with authorized_scoopers None, market open, a 200000 fee (100000 base + 100000 simple) and the exact final pool value, which the source accepts (process.ak:279-304, lib/calculation/donation.ak:30-89, pool.ak:55-304) and the artifact rejects. Four single-fault PoolScoop rows where the source also rejects (market not open, order missing from input_order, protocol fees not collected, order max fee too low) match. Rendering the swap, deposit, withdrawal, strategy and fee-decay math with the input_order walk is outside this unit.
- Datum-shape deviation (disclosed): the spend datum this artifact decodes is Constr 0 [B, List, I, I, I, Constr, I, I], and the truncated spending datum is Constr 0 [B, List, I, I, I, Constr, I]; the original PoolDatum wire (lib/types/pool.ak:6-34) is Constr 0 [Constr, Constr, I, I, I, Constr, I, I]. The identifier field arrives as bare bytes and the asset pair as a list where the original wire carries nested constructors. Every battery row on these shapes matches the source verdict under this encoding, and the one disclosed DIFF row rejects where the source accepts (fail-closed); no source-shaped Constr-wired datum is claimed.
- Disclosed gap: the `manage` stake validator (pool.ak:696-871, WithdrawFees and UpdatePoolFees with the multisig walk and the treasury allowance) is a separate script and is not modelled.
- Settings datum: the twelve-field SettingsDatum is decoded for its arity and the fields the pool reads (metadata_admin, authorized_staking_keys, pool_creation_fee); the nested MultisigScript, Address and Rational fields are carried as Data and are not decoded strictly.
- CreatePool with zero circulating liquidity (an empty pool) follows the source expected-value tuple for the empty case but is not row-tested. Both pair kinds are row-tested otherwise: the ADA pair (where the source pool-value check is a tautology on lovelace, so an extra lovelace on the pool output is accepted by both: `createpool-ada-pair-pool-output-extra-lovelace-accept`) and the token pair (lovelace must equal protocol_fees: `createpool-token-pair-accept`, `createpool-token-pair-lovelace-not-protocol-fees`).
- Datum shape rows (match): the PoolDatum decode is strict. A datum with the wrong tag (tag-1) and a seven-field datum both reject, matching the source typed decode of PoolDatum (lib/types/pool.ak:6-34).
- Net relation: see the ledger disclosure for the row tallies at default and -O1.

## cardalog

- Whole-policy posture is CLG-17(b) reject-all: entry pool/1 has no satisfying clause, so every context rejects where the source conditionally accepts (net relation strictly stronger; not deployable in the source's place).
- The one expressible conjunct, the market-open gate pool.ak:261 (tx_validity_start strict From > MarketOpen per CLG-16), is pinned in the header but spelled in no clause (CU-047 sufficiency ruling).
- Mint purpose (pool.ak:337-556; PoolMintRedeemer MintLP 0/CreatePool 1/BurnPool 2) is unrenderable: no minting_script purpose constructor exists on the locked surface (sweep this session: zero in 141 artifacts).
- Companion withdraw-zero stake validator manage (pool.ak:703-871) is not rendered: one export per module (CU-083/CU-161 practice), withdrawal purpose has no attested purpose constructor; drop disclosed per A2.
- Authorized-scooper gate (pool.ak:243-255) unspellable: redeemer-payload indexes into extra_signatories and the settings datum's authorized_scoopers (no redeemer-pattern heads, no positional indexing, reference inputs unexposed); no tx_signer goal spelled (CLG-10/LD-D4 never-unify rule).
- Order engine process_orders (pool.ak:166-217 over lib/calculation/process.ak:331-375) — recursion, higher-order continuation, per-order datum-dict lookups, withdrawals field, input_order walk, uniqueness bit-flag — recorded gap.
- All value algebra (reserves via pool_input_to_state :148-161, has_expected_pool_value :269-282, mint-value construction :435-443, manage negation/merge :784/:806) gapped: no value-content relations.
- All fee/count arithmetic (ceiling-division amortization :137-140, fee equalities :221/:226-231/:291-292, is_sqrt :430-432, Rational allowance :758-759) gapped: arithmetic beyond ground comparisons.
- Settings reference-input resolution (pool.ak:88-89 over settings.ak:88-101) and all output-datum reads (find_pool_output :563-573, metadata output :464-479) gapped: no reference-input or output-datum relations.
- Credential/address reads (pool.ak:83, :117-118, :302, :503, :504-508) gapped: no address/credential relations.
- Pool identifier derivation blake2b_256 + bytearray concat/drop (pool.ak:386-391) gapped: no hash/serialise relations.
- Tx mint-field checks (pool.ak:236-237 over :577-599; MintLP/BurnPool :533-554) gapped: no mint-field relation.
- Manage leg's transaction-level redeemers-map fold and Withdraw purpose vocabulary (pool.ak:305-333) gapped; manage validator's multisig tree interpretation (sundae/multisig.satisfied, :744-750/:854-861) likewise (the CU-061 ruling).
- Parameters manage_stake_script_hash and settings_policy_id (pool.ak:51-54) not relocated to the datum and no literals fabricated (CLG-19.3 decline, CLG-10); recorded deployment anchors only.
- pool_datum_v1 imported as stand-in but no head pattern uses it (reject-all posture); datum schema modules not resolvable products at base (CLG-15 last row) — artifact is accepted-pending-route per A6.
- No traversal_bound declared (no tx_signer call site, LD-D2); PoolMintRedeemer and ManageRedeemer contracts recorded header-only rather than as facts (the CU-047 practice).

Lane uncertainties for the reviewer: License: the row pins unknown, recorded exactly; but aiken.toml:3 in the pinned tree declares Apache-2.0 and .corpus-provenance.json:9 shows license_files empty — disclosed here, never upgraded in the artifact. The CLG-16 pin grounds interval.is_entirely_after in the aiken-lang/stdlib v2 interval body fetched from the v2 branch head this session; aiken.lock:38 etags stdlib@v2 by content hash but the snapshot does not vendor the package, so the fetch is not byte-pinned to that etag. sundae/multisig is absent from the pruned tree; its MultisigScript/satisfied facts are recorded from call sites only. Posture judgment: the market-open conjunct IS expressible; reject-all rests on CU-047's sufficiency ruling — a reviewer could instead demand a partial clause; the header states both the pin and the refusal for that review. No builds/parsers/compilers run (work order); the controller owns route verification.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #6: - Settings authentication re-keyed from the (settings_policy_id, "settings", 1) NFT gate to first-reference-input-at-placeholder-address — a CBL-30(3) trust-model relocation: fake datums paid at that address authenticate (fail-open); a settings UTxO elsewhere fails; as shipped (VALUE SPACES) the CreatePool arm rejects all (fail closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — a declared SETTINGS-POLICY-ID parameter with the policy id applied from the sidecar is the sanctioned spelling for the source's settings NFT gate; the re-keyed first-reference-input trust-model deviation stands as recorded history (goal §0.7).
- pascard #1: - Authorized-scooper leg (pool.ak:243-255) inexpressible: settings datum rides reference inputs (no accessor, PAS-15(6)/(8); CU-165 recording) and the scooper/signatory match indexes two lists by redeemer payloads (PAS-15(6), PAS-13) - carried as fail-closed SignedBy(56-zero nobody), PAS-19(b); the FC03 const-set form would need fabricated key hashes (A7/PAS-21(3))
- adabasic #4: - All PoolScoop conjuncts inexpressible: context projections beyond Ctx.Signers/Ctx.ValidityStart (outputs, reference inputs, mint, withdrawals, datums, extra signatories, input-by-outref) unspellable (ABA-08)
- karda #3: - Settings fetch find_settings_datum over reference inputs (pool.ak:89; types/settings.ak:88-101) needs the reference-inputs view — unsanctioned (KRD-15(6)); recorded, not rendered.
- cardalog #5: - Authorized-scooper gate (pool.ak:243-255) unspellable: redeemer-payload indexes into extra_signatories and the settings datum's authorized_scoopers (no redeemer-pattern heads, no positional indexing, reference inputs unexposed); no tx_signer goal spelled (CLG-10/LD-D4 never-unify rule).
- cardalog #9: - Settings reference-input resolution (pool.ak:88-89 over settings.ak:88-101) and all output-datum reads (find_pool_output :563-573, metadata output :464-479) gapped: no reference-input or output-datum relations.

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


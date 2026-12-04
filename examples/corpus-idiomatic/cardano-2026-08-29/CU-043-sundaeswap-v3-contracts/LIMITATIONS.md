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
- Lane l88 r27 (batch C3, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The market-open fence (pool.ak:261, spelled StartsAfter) is necessary but not sufficient; the authorizing remainder is inexpressible, and the prior nobody-key body was vacuous (it rejected the source-accepted scoops and manage invocations the battery names).
- Authorized-scooper leg (pool.ak:243-255) inexpressible: settings datum rides reference inputs (no accessor, PAS-15(6)/(8)) and the scooper/signatory match indexes two lists by redeemer payloads (PAS-15(6), PAS-13) [CAP:REF-INPUT].
- Honest guards: require(AuthorizedScooperPresent(ctx.TxInfo, ctx.Redeemer)) spells the PoolScoop authorization leg (:243-255); require(ManageStakeAuthorized(ctx.TxInfo, ctx.Redeemer)) spells the manage authorization leg (:305-333). Neither has a surface predicate, so check/compile refuse located [PASC-EP-E008] naming the scooper guard (the redeemer stands in as a shape placeholder; no key hash fabricated, PAS-21(3)).
- Scoop execution, fee arithmetic, mint census, value census and continuing-output legs (:117-118, :137-140, :226-231, :288-303, :577-681) remain dropped as recorded (recursion, value algebra, output reads — PAS-15(6)/(7)/(8)/(11)/(12)).
- Oracle note: the pinned pool.ak fetch returns 404 this round; the verdicts rest on the SOURCE.md pin plus the LIMITATIONS.md line quotes above.
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is the pool's liveness. Review sets the posture (PAS-19).

- Authorized-scooper leg (pool.ak:243-255) inexpressible: settings datum rides reference inputs (no accessor, PAS-15(6)/(8); CU-165 recording) and the scooper/signatory match indexes two lists by redeemer payloads (PAS-15(6), PAS-13) - carried as fail-closed SignedBy(56-zero nobody), PAS-19(b); the FC03 const-set form would need fabricated key hashes (A7/PAS-21(3))
- Scoop execution (process_orders, pool.ak:166-217 + lib/calculation/process) dropped: recursion over ordered inputs/outputs/datums/withdrawals needs loops and recursion (PAS-15(6)/(7))
- Fee arithmetic dropped: amortized base fee ceiling division (:137-140), expected_fees_collected (:226-227), protocol-fee equalities (:230-231, :290-292) - arithmetic beyond the evidenced >= (PAS-15(11)); the :140 >= 0 guard has no reachable operand [CAP:ARITH]
- Mint check minted_correct_pool_tokens (:577-599) dropped: mint-token dict operations; PAS-11 bars invented accessors and MintsExactlyOne/AuthoritySpent would fabricate quantity/reference conditions the source never states (CU-104/CU-113 wording)
- Value census has_expected_pool_value (:603-681) dropped: value flatten/fold/quantity algebra (PAS-15(6)/(11)/(12))
- Continuing-output checks dropped: pool payment-credential equality (:117-118), field-unchanged datum conjunction and stake-credential equality (:295-303), circulating_lp equality (:288) - no output/output-datum reads on this surface (PAS-15(8) family) [CAP:OUTPUT-SCAN]
- Manage spend arm (pool.ak:305-333) dropped: transaction.redeemers fold, Withdraw(Script(..)) script-purpose pattern, ManageRedeemer decode, own-input-index equality (PAS-15(3)/(6)/(8))
- Mint entry not rendered (dual-purpose disclosure): CreatePool/MintLP/BurnPool wholly inexpressible - output-by-index reads, InlineDatum decode, blake2b_256/bytearray ops, asset-class ordering compare, value/mint algebra, sqrt check; PAS-01 one program per file; PoolMintRedeemer wire order MintLP=0/CreatePool=1/BurnPool=2 recorded here only (lib/types/pool.ak:64-88) [CAP:OUTPUT-SCAN] [CAP:HASH-BLAKE] [CAP:VALUE-SUM] [CAP:MINT] [CAP:ARITH] [CAP:CONCAT]
- Manage validator (pool.ak:703-871) not rendered: withdraw-0 stake script = rewarding purpose, unexercised on this surface (PAS-15(13)); multisig.satisfied recursive tree, outputs list.at, lovelace/value algebra, datum reconstruction inexpressible [CAP:LOOPS] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM] [CAP:ARITH]
- Datum record is the consumed subset (market_open: Integer only); the other seven PoolDatum fields are non-declarable (ByteArray/pair/Option - PAS-15(3)/(8)/(10)) or non-consuming - artifact datum decode weaker than the source's full PoolDatum expect (pool.ak:61)
- Redeemer payloads (signatory_index, scooper_index, input_order): fields bind via constr (CU-022 precedent); the index operands stay unread because their uses need list indexing and input enumeration [CAP:INPUT-ENUM]. Spend validator orders datum then redeemer (validators/pool.ak:55-57). PoolScoop=0, Manage=1 wire order comes from sibling files off the pinned path, no shift - see lane uncertainties
- Validator parameters manage_stake_script_hash/settings_policy_id have no form on this surface and feed only dropped legs; nothing fabricated (PAS-21(3))
- Posture: both branches fail closed (nobody placeholder) - net acceptance relation strictly stronger than the source; the pool's liveness (scoops, manage actions) is unreachable on this artifact; the market-open fence stays live but is unreachable in effect
- License recorded `unknown` exactly as pinned by the work order (empty corpus record; W7 user-ruling promotion) - never invented, upgraded, or omitted
- Parse gate not run (forbidden for this lane: no parsers/compilers/builds); shell-2 route-register form expected to parse - controller verifies (accepted-pending-route convention)

Lane uncertainties for the reviewer: License recorded exactly `unknown` per the work order — the row is a W7 user-ruling promotion with an empty corpus license record; controller owns the registry disclosure. ABI facts (PoolRedeemer/PoolMintRedeemer/ManageRedeemer constructor order, PoolDatum field types, market_open: Int) and the StartsAfter ground (vendored aiken-lang/stdlib v2.1.0, interval.ak:389-399; SundaeSwap pins v2 unvendored) come from sibling files off the pinned path/sha, per the CU-165 convention. The datum record is the consumed subset (market_open only), so the artifact decode is weaker than the source's full PoolDatum expect — CU-107/CU-128 records-when-fields-feed-guards convention. Requires are ordered nobody-then-StartsAfter mirroring source guard order; net relation identical either way. Parse gate NOT run (ask forbids parsers/compilers/builds); shell-2 route-register form expected to parse; controller verifies. Pre-existing modifications visible in git status (lode/STATE.md, src/cli_args.ml, src/midnight/backend.ml, migration-ledger.json) are not mine; my only footprint is the new CU-043 directory.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody), StartsAfter(market_open); 2-arm constr dispatch. Verdict battery pairs-3.json CU-043 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.
## adabasic

- MINTING branch (pool.ak:337-556, CreatePool/MintLP/BurnPool) not rendered:
SPENDING is the chosen vehicle (MINTING CONTEXT spells, probe
ABA-20-minting-own.abas, but the branch legs stay unreadable); dual-purpose gap,
artifact built as spending (CU-165 posture)
- manage stake validator (pool.ak:703-871, WithdrawFees/UpdatePoolFees, withdraw-0
trick) not rendered: the endpoint's legs (withdrawal lookup, credential equality)
are a recorded gap (REWARDING CONTEXT itself spells, probe ABA-20-rewarding.abas;
ABA-20)
- Net relation (unreached -- refuses at :189:22, no artifact ships): the text
would accept nothing, strictly stronger vs the source spend arm (would accept
strictly fewer transactions); mint and manage endpoints not exercised; must not
be deployed in the source's place (ABA-22)
- All PoolScoop conjuncts inexpressible: context projections beyond Ctx.Signers/Ctx.ValidityStart (outputs, reference inputs, mint, withdrawals, datums, extra signatories, input-by-outref) unspellable (ABA-08, pinned by ABA-08-ctx-outputs.abas which refuses [ABAS-E2218] naming the absent TxOutputs field)
- count_orders and the process_orders batch recursion inexpressible (probe ABA-13-foreach.abas refuses general scans): no general per-output scan on the locked surface (bounded sanctioned-body loops
spell, probe ABA-13-foreach-ok.abas; ABA-13, pinned by ABA-13-foreach.abas which refuses [ABAS-A4G-UNSUPPORTED-BODY] on an otherwise-sanctioned body)
- Fee/reserve/count legs need named intermediates, value flattening and address/credential equality: LET-bound intermediates, named FUNCTIONs and asset predicates INPUTS_/OUTPUTS_PAY_ASSET_AT_LEAST(policy, name, min) exist
(probes ABA-20-let-arith.abas, ABA-20-function-ok.abas,
ABA-20-value-predicate.abas), but no flattening or address/credential-equality
operands are sanctioned (ABA-20, arm restriction pinned by ABA-20-let.abas which refuses [ABAS-CTX-CORE]); the legs need predicates+flattening
- Authorized-scooper check (pool.ak:243-255) has no expressible operand: identity indexes extra_signatories and the settings list by redeemer fields, not a decoded-datum field (ABA-15; CU-128 posture)
- Market-open check (pool.ak:261 interval.is_entirely_after) not rendered: sole expressible conjunct of a conjunction, rendering it alone would accept unverified scoops; no ABA-21 helper pin for the aiken helper, so no boundary reading spelled (ABA-22 rung b)
- Output-datum pins (identifier/assets/fees/market_open unchanged, stake credential, pool.ak:295-303) unspellable: output-datum access is a context-projection gap (ABA-08)
- Parameters manage_stake_script_hash/settings_policy_id recorded, not relocated to the datum: all consumer legs already inexpressible, relocation would only distort datum shape and trust model (ABA-24(3), CU-010/CU-113/CU-128 posture)
- USES PoolDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern; no schema product resolves at base 2c2700dcc); DIM mirrors the source decode (CU-128 schema-note convention)
- Source else(_) { fail } default arm (pool.ak:558-560) subsumed by CASE ELSE explicit totality (LD-A4, ABA-12)
- Parse route not run per the ask (no builds/parsers/compilers); verification is controller-owned accepted-pending-route (A5/A6)

Lane uncertainties for the reviewer: License recorded exactly as the row gives it ('unknown') -- a W7 user-ruling promotion whose corpus license record is empty; disclosed here, never invented or upgraded. Aiken stdlib v2 (repo aiken.lock pin) interval.is_entirely_after has no ABA-21 pinned mapping (only vodka/cocktail and opshin helpers are pinned); the market-open leg does not render, so no strict/inclusive reading is spelled anywhere. Same-wave siblings CU-128/CU-165 (W7, review pending) shaped the dual-purpose disclosure and fail-closed ladder; accepted CU-017/CU-083 postures corroborate. process_orders internals (lib/calculation/process.ak) described at interface level from the call site only -- the row pins pool.ak. Parse route NOT run (forbidden by the ask); locked-surface verification is controller-owned accepted-pending-route (A5/A6).

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-043-sundaeswap-v3-contracts.abas:189:22 (ledger diagnostic; r29 B4 record).

## karda

- No minting or withdrawal combinator on the locked surface (KRD-15(2)): the mint endpoint (CreatePool/MintLP/BurnPool) and the manage validator register no entry; their decision cores are stated as contract kernels only.
- Spending policy fails closed (KRD-17(b)): states the market-open require then 0b — net acceptance relation vs the source's spending endpoint is strictly stronger, never weaker.
- Settings fetch find_settings_datum over reference inputs (pool.ak:89; types/settings.ak:88-101) needs the reference-inputs view — unsanctioned (KRD-15(6)); recorded, not rendered.
- Pool-output fetch find_pool_output and payment/stake-credential comparisons (pool.ak:98-110, 117-118, 295-303, 563-573) need outputs/address/credential views — unsanctioned (KRD-15(5)-(6)); recorded.
- Order-batch state walk pool_input_to_state + process_orders (pool.ak:148-217) needs recursion, arithmetic, and inputs/witness-datums/withdrawals views — outside the locked contract; recorded.
- Fee arithmetic legs — amortized base-fee ceiling division (137-140), order-count reconciliation (221), fee-accrual identities (226-231, 290-292), circulating-LP carry (288) — need scalar arithmetic, unspellable (CU-105 record); recorded.
- Mint reconciliation minted_correct_pool_tokens (236-237, 577-599) and pool-value check has_expected_pool_value (269-282, 603-681) need the mint view and a value flatten/fold with per-token dispatch — recorded.
- Manage arm's redeemers fold — Withdraw(Script(...)) purpose construction plus the pool-input index-equality leg (pool.ak:305-333) — needs the redeemers view and a Script-wrapper spelling; recorded.
- CreatePool's canonical asset ordering (compare_asset_class, 359-361, 684-692) is byte-array ordering with no attested locked comparison over byte-string parameters — recorded. — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): the byte views landed (KRD-34 proposal) but add no ordering: byte arrays still have only bytewise equality (probe: datum`asset_policy < datum`asset_name refuses KARD-E2823), so this ordering gap stands. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Pool-id derivation (365-391: first input reference, int_to_ident, blake2b_256, bytearray concat/drop) needs the inputs view and crypto/byte-array intrinsics — recorded. — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): the byte-array fragment is spellable now (concat = bytes[`concat(x;y)], drop/take = bytes[`slice(x;from;to)]; KRD-34 proposal); the inputs view, int_to_ident (no encode direction) and blake2b_256 stay unsanctioned, so the derivation is still unspellable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- CreatePool reserve reads, creation-fee/ada-sans-fees arithmetic, expected-mint value build and FULL-value equality, pool-value check, metadata-output checks, datum-initialization record, address/staking checks (406-508) need the outputs view, value construction/merge and arithmetic — recorded.
- WithdrawFees allowance split (mul/div, 758-760), treasury-output address/void-datum/lovelace checks (766-775), empty-pool burn identity (777-785), fees-only datum/value carry and authorized staking keys (787-812) — beyond sanctioned views/arithmetic; recorded.
- UpdatePoolFees' fees/fee-manager-only datum carry (pool.ak:833-851, with the Some(fee_manager) unwrap at :854 gating the multisig): the output datum must equal the input datum with only bid/ask fees per-10k and fee_manager replaced — equality over relocated operands, kernel-recordable like countSatisfies; recorded, not rendered.
- Multisig Before/After leaves (validity upper-bound view) and Script leaf (withdrawals view) unstatable (multisig.ak:44-62); only Signature/AllOf/AnyOf/AtLeast leaf kernels rendered.
- authorized_scoopers None branch (anyone may scoop, pool.ak:254) is a conditional the surface does not spell (KRD-07); only the Some-case conjunction kernel is rendered.
- Validator parameters manage_stake_script_hash and settings_policy_id remain named contract parameters only (KRD-19(3); no identity-literal spelling, KRD-12/KRD-15(1); datum relocation would change the policy).
- PoolDatumV1 field spellings beyond PubKeyHash/POSIXTime (ByteArray identifier, asset pair, Option feeManager) are the product datum library's implementation contract — the fixture attests only two field types; gap recorded.
- Redeemers (PoolScoop/Manage, PoolMintRedeemer, ManageRedeemer) have no carrier — no redeemer reaches a locked policy (KRD-15(4)); scooper indexes, input_order and amounts unstatable.
- is_entirely_after non-finite bound: the source returns False where the locked validity view aborts on access — the transaction rejects either way (failure-mode deviation recorded).
- CIP-68 token-name byte literals (shared.ak:217-241) unstatable (KRD-12); entryMinted takes expected names by parameter; exactly-one/nothing-else mint walks recorded as value machinery.
- Scoop-arm mint check ignores other policy ids while CreatePool's expected-mint is a full-value equality — kernels state per-entry identity only; the difference is recorded, not rendered.
- Accepted-pending-route per A6: the locked form fails the campaign-base check route (style-guide verification note 2026-09-22); this lane ran no route check (the work order forbids running the compiler) — the controller verifies at the integration gate.
- The mint endpoint and manage validator deploy nothing — they accept nothing and reject nothing; only the spending entry exists on-chain.
- R1 K4 terminal state (recorded-gap, 2026-10-07): the market-open require names datum key `marketOpen` (the pool's UNIX-ms open timestamp, pool.ak:26; banner field 7 of 8), and the installed PoolDatumV1 record declares exactly {identifier, assets, circulatingLp, bidFeesPer10Thousand, askFeesPer10Thousand, feeManager} — its own record leaves positions 7/8 unnamed ("per source, not separately named"), so no declared field carries a POSIXTime open-timestamp slot and KRD-06's located unknown-key refusal is CORRECT (no fallback, no silent omission). Unblocking stage: a queued controller decision extending the mined module set (src/family_datums/, outside every FE lane's ACL) to name the recorded 7th/8th positions; until then the artifact stays refused on the current route (`karda check` re-run 2026-10-07: exit 1, KARD-E2826 at line 300).

Lane uncertainties for the reviewer: W7 makeup promotion: CU-043 enters via the user's 2026-09-30 post-acceptance follow-up, not the original wave selection; the corpus license record is empty, so the header carries 'license: unknown' verbatim — never invented or upgraded. Sibling modules (lib/types/pool.ak, lib/types/settings.ak, lib/shared.ak, lib/calculation/process.ak) are cited facts-only from the same pinned commit; sundae/multisig came from the corpus's aicone dependency snapshot (module path lib/sundae/multisig.ak and satisfied() signature match the source's import and call sites), though its snapshot dir differs from the aiken.lock pin string. is_entirely_after pinned from two vendored stdlib v2 copies (2.1.0 and 2.2.0, identical bodies); the lock pins major v2. Reviewer queued — never self-accepted. No syntax-route check run (work order forbids running the compiler).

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

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2826 line 300: the market-open require names datum key `marketOpen` (the pool's POSIX-ms open timestamp, pool.ak:26, banner field 7 of 8), outside the installed PoolDatumV1 declared set {identifier, assets, circulatingLp, bidFeesPer10Thousand, askFeesPer10Thousand, feeManager}; the mined record leaves positions 7/8 unnamed and no declared field carries a POSIXTime open-timestamp slot. Blocking form (unchanged): datum-record mismatch; unblocks at a queued controller decision extending the mined module set. R4-P2 parameterization finding: the census bullet's parameters manage_stake_script_hash (ScriptHash) and settings_policy_id (PolicyId) are identity-valued — FAM-2 unchanged; KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar, so the KRD-29 channel cannot carry them; datum relocation would change the policy (the bullet's own refusal stands).
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2826 line 300 (marketOpen outside installed PoolDatumV1 declared set); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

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

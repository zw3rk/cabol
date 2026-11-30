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
- Lane l88 r27 (batch C3, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The prior nobody-key body was vacuous (it rejected the source-accepted licensed swaps, deposits, withdrawals, admin-fee withdrawals and amp updates the battery names).
- ApplyPool order engine (pool_validator.ak:30-40,454-616): input_indexes/license_index are redeemer payloads with no operand channel (PAS-15(3), PAS-13); OrderDatum decode, OrderStep dispatch, apply_orders fold inexpressible (loops/recursion PAS-15(6)/(7), variants PAS-15(3), Option PAS-15(8)) [CAP:LOOPS].
- Stableswap invariant solvers (get_d/get_d_mem/get_y/get_y_d) inexpressible: arithmetic (PAS-15(11)) — branches spell as if-expressions. [CAP:ARITH]
- License fence (:151-165, :1191-1198): input-by-index reads, value.tokens lookup, bytearray_to_int and deadline-window arithmetic inexpressible (PAS-15(6)/(11)/(12)); no deadline const fabricated.
- Value algebra, address/credential comparisons, datum continuation checks, redeemers-dict single-script census (:95-149, :275-340, :310, :412) inexpressible (PAS-15(6)/(8)/(10)/(12)). [CAP:VALUE-SUM] [CAP:OUTPUT-SCAN]
- Honest guards: require(StableSwapInvariantHolds(ctx.TxInfo, ctx.Redeemer)), require(AdminFeeWithdrawalValid(ctx.TxInfo, ctx.Redeemer)), require(AmpUpdateLicensed(ctx.TxInfo, ctx.Redeemer)) spell the source's per-arm policy legs. None has a surface predicate, so check/compile refuse located [PASC-EP-E008] naming the ApplyPool guard (the redeemer stands in as a shape placeholder; no license deadline, admin key or asset policy fabricated, PAS-21(3)).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is all pool liveness. Review sets the posture (PAS-19).

- Redeemer constructor payloads (input_indexes, license_index, admin_index, fee_to_index) have constructor-payload carriers on this surface; every index-driven input/output selection leg is dropped — no input enumeration or output scan form (PAS-15(6), PAS-12) [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN].
- ApplyPool's order engine — apply_orders fold, OrderDatum decode, OrderStep dispatch (pool_validator.ak:454-616) — inexpressible: loops/recursion (PAS-15(6)/(7)), variant payloads (PAS-15(3)), Option (PAS-15(8)). [CAP:LOOPS] [CAP:DATUM-NESTED]
- Stableswap invariant math (get_d/get_d_mem/get_y/get_y_d, pool_utils.ak:4-140; calculate_exchange/deposit/withdraw_one_coin, pool_validator.ak:618-1092) inexpressible: arithmetic (PAS-15(11)) — branches spell as if-expressions. [CAP:ARITH]
- Value algebra — quantity_of/flatten/from_minted_value/tokens; NFT quantity-1 identity, check_pool_value, balances mapping, mint==LP-delta — inexpressible (PAS-15(12)). [CAP:VALUE-SUM] [CAP:MINT]
- License fence — license_idx-th input, single license token, bytearray_to_int name decode, deadline window vs validity range (:151-165, :1191-1198) — inexpressible (PAS-15(6)/(11)/(12)); no deadline const fabricated.
- Address/credential comparisons — pool address identity, order_hash script-input filter, payment-credential-only output match — stay off-surface (PAS-15(10)).
- Datum continuation checks (record equality, inline-or-hash resolution via must_find_script_datum) inexpressible (PAS-15(8)/(11)). [CAP:OUTPUT-SCAN] [CAP:DATUM-NESTED]
- dict.size(redeemers)==1 single-script uniqueness (:310, :412): the artifact constrains the spending leg without enumerating redeemers.
- PoolDatum/OrderDatum undeclared: List<Int>/ValidatorHash/Address/Option/variant fields undeclarable (PAS-15(3)/(8)/(10)); no expressible guard consumes a datum (CU-016/CU-110 convention). [CAP:DATUM-NESTED] [CAP:DATUM-LIST]
- Compile-time PoolParams (nft/lp/admin assets, license_symbol, assets, multiples, fee, admin_fee, fee_denominator, maximum_deadline_range) have no const form and feed only inexpressible legs — nothing fabricated (PAS-21(3)).
- Source pins zero signers (authorization is token-gated); the per-branch require Context.Tx.SignedBy(nobody) is the PAS-19(b) fail-closed mechanism (CU-106/CU-103 line), not a translated signer.
- Net acceptance: strictly stronger — the artifact accepts nothing; all pool liveness (swaps, deposits, withdrawals, admin-fee withdrawal, amp/stake-credential update) is unreachable (disclosed, not silent).
- Assert/expect message strings dropped — no reject channel (PAS-07).

Lane uncertainties for the reviewer: License recorded verbatim as the row states (GPL-3.0-only) per the W7 caveat; this is a user-ruling promotion row, disclosed in the header. Note the pinned checkout itself is split: LICENSE.md is GPLv3 while aiken.toml:3 declares Apache-2.0 — disclosed, not resolved. Reviewer stays `queued`; no self-acceptance. Sibling files of the pinned commit (lib/stableswap/types.ak, utils.ak, pool_utils.ak, plutus.json) were read for ABI ground truth only (CU-115/CU-128 practice); the translated subject is pool_validator.ak alone; lp_minting_policy.ak and order_validator.ak are separate validators and not rendered (single-subject row). Parse gate NOT run — the ask forbids running parsers; the controller owns verification. Shell 2 form matches accepted route-register precedents (CU-103/CU-110/CU-128/CU-043) and is expected to parse.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 3-arm constr dispatch. Verdict battery pairs-3.json CU-045 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 15 contexts.

## adabasic

- ApplyPool fully inexpressible (pool UTxO continuity, NFT/value shape, license window, order walk, stableswap invariant, mint equality) — fail-closed REJECT (ABA-22 rung b); net relation: accepts nothing, strictly stronger than source
- WithdrawAdminFee fully inexpressible (single-script check, datum unchanged, surplus withdrawal to fee_to_index, admin asset, no-mint) — fail-closed REJECT (probe ABA-08-ctx-outputs.abas)
- UpdateAmpOrStakeCredential fully inexpressible (only-amp-changes, value balances unchanged, admin asset, no-mint) — fail-closed REJECT (probe ABA-08-ctx-outputs.abas)
- CASE ELSE REJECT "invalid pool redeemer" added for surface totality (ABA-12); the source covers the same shapes via its total when plus typed redeemer decode failure
- PoolParams (10 config fields) not carried: no sanctioned constant-literal spelling (ABA-16/ABA-24) and datum relocation would change the trust model (params pinned at deployment vs spend datum rewritten by every ApplyPool) — recorded gap
- Redeemer payload fields (input_indexes, license_index, admin_index, fee_to_index) unreadable — locked surface sanctions only bare SELECT CASE REDEEMER selection (ABA-20)
- No transaction input/output/reference access or indexed lookup — find_input, single-pool-input/output continuity, batcher/admin/fee-to indexed inputs unrenderable
- No output inline-datum or tx datum-map read — pool/order output datum decodes unrenderable
- No address/credential projection or comparison — payment-credential and full-address equality, ScriptCredential(order_hash) order-input filter unrenderable
- No value access (quantity_of/flatten/from_minted_value/tokens) — NFT counts, pool-value shape, license token, per-asset balances, mint equality unrenderable
- No list operations, iteration, or recursion (ABA-13) — apply_orders walk, length/uniqueness/zip checks unrenderable
- No integer arithmetic — get_d/get_y/get_y_d stableswap math (pool_utils.ak), fee/admin-fee and all balance deltas unrenderable
- No full validity-interval access — license deadline window needs both bounds (pool_validator.ak:156-165); only the effective lower bound (Ctx.ValidityStart) is exposed
- No byte-array-to-integer — license deadline read from the license token name (find_license_deadline :1191-1198) unrenderable
- No dict/redeemer-map size — dict.size(redeemers)==1 single-script checks (:310, :412) unrenderable
- USES PoolDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema product resolves at campaign base 2c2700dcc
- Parser route not run (lanes forbidden builds/parsers this wave); conformance is static self-check only — controller verifies per A5/A6

Lane uncertainties for the reviewer: License: header records GPL-3.0-only exactly as the ask directed (user-ruling W7 promotion); I did not read the repo's LICENSE.md and did not consult or upgrade any corpus license record — the controller owns registry reconciliation and the promotion disclosure. Reviewer stays 'queued' (never self-accept); senior review pending. date 2026-09-30 recorded as the ask pinned (matches sibling W7 artifacts; today is 2026-10-02). Parser route (dune exec adabasic -- parse) NOT run — forbidden for lanes this wave; the artifact is accepted-pending-route material for the controller's A5/A6 verification. Stand-in module name PoolDatumV1 follows the accepted CU-110 precedent; only the USES/DIM spelling changes if the schema registry names it differently.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-045-minswap-stableswap.abas:149:22 (ledger diagnostic; r29 B4 record).

## karda

- Redeemer dispatch (ApplyPool/WithdrawAdminFee/UpdateAmpOrStakeCredential, pool_validator.ak:29-58) has no carrier — no redeemer reaches a locked policy (KRD-15(4)); all three arms fold into one fail-closed policy, and the separate-artifact-per-path idiom is unavailable because no combinator passes a redeemer.
- Ten PoolParams fields uncarried: no sanctioned identity-literal spelling (KRD-12/KRD-15(1)); datum relocation rejected — deploy-time constants would move into the per-spend mutable datum, changing the trust model (unit's AdaBasic ruling kept consistent); they remain named contract parameters consumed by the kernels. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Net acceptance relation: the exported policy rejects every spend — strictly stronger than the source, which admits transactions passing the recorded legs; never weaker; the artifact must not be deployed in the source's place.
- License fence unspellable in-policy: the validity upper bound is not a documented checked view (authority lines 977-981; KRD-15(6)) and the fence needs lower+maximum_deadline_range arithmetic plus the token-name byte-array-to-int read (utils.ak:36); carried by licenseWindow over relocated operands, source comparison directions kept.
- Inputs/outputs/address/credential views unspellable (KRD-15(5),(6)): exactly-one pool output (:95-102) and pool input (:107-116), batcher/admin/fee-to indexed fetches (:151-154, :330, :341, :442), order-input order_hash credential filter (:166-178), user-output filter (:190-197) — recorded, unmapped.
- Value views unspellable (quantity_of/flatten/from_minted_value/tokens): NFT presence (:142-143, :312-313, :414-415), check_pool_value (:1171-1189), mint reconciliation (:241-255, :350, :450), license-token walk (:1191-1198); equality cores carried by exactQuantity as relocated scalars only.
- Datum-map and redeemers-map views unspellable: must_find_script_datum (utils.ak:382) inline-or-witness decodes (:118-135, :280-284, :386-390, :487-491) and dict.size(redeemers)==1 (:310, :412) — recorded; the single-script-run count core arrives by parameter.
- Integer arithmetic (+,-,*,/) is outside the locked contract (CU-105/CU-164 scalar-arithmetic record): the stableswap invariant math (pool_utils.ak get_d 29-38, get_y 61-94, get_y_d 108-128 convergent loops), every fee/LP/balance formula, the fee-difference subtraction (:324-329) and change-LP identity (:1008) — not rendered; no weaker surrogate stated.
- List machinery unspellable (filter/map/zip_with/indexed_map/reduce/fold/push, length, is_list_unique:357, compare_list_length:301, compare_list_with:171): index reordering (:184-189), uniqueness/length alignments (:199-209), per-asset balance walks (:210-225) — recorded.
- Recursion unspellable: apply_orders' batched order walk (:454-616) and the pool_utils converging loops — recorded; no unrolled surrogate.
- Option destructuring unspellable: receiver_datum_hash Some/None coupling (:500-507) — recorded; the hash-equality decision is carried by exactQuantity.
- Full-datum equality unspellable: WithdrawAdminFee's pool_in_datum == pool_out_datum (:317) — carried per-field by fieldUnchanged only; the whole-datum comparison is not claimed.
- PoolDatumV1 stand-in field types (List<Int> balances, ValidatorHash order_hash) exceed the fixture's attested constrType field types — product datum library implementation contract (CU-164/CU-165 datum note); gap recorded.
- Locked-form artifact: accepted-pending-route per A6; this lane ran no route check (the work order forbids running the compiler); the controller verifies the route at the integration gate.

Lane uncertainties for the reviewer: License provenance: CU-045 is a W7 user-ruling promotion row; the work order directs GPL-3.0-only verbatim and I recorded exactly that — the corpus license record may be empty or copyleft; the controller owns the registry. PoolDatumV1's List<Int> and byte-string field types exceed the fixture's attested PubKeyHash/POSIXTime constrType types — spelled as the product datum library's implementation contract (CU-164/CU-165 datum note), gap recorded. Scalar & chains in kernel bodies follow the same-wave locked-layer convention (CU-043/CU-115/CU-165) rather than the fixture's &/-only reduction. The composition (kernel contract records + exported entry + bare-0b policy) follows CU-043/CU-033; CU-165's round disclosed the same composition for review — the reviewer should confirm it. Reviewer field is queued; a senior review is pending; I never self-accept. I ran no route check (the work order forbids compiler runs); accepted-pending-route per A6. A sibling .pascard artifact appeared in the unit directory mid-flight from another lane; I touched only my .karda file.

## cardalog

- Whole-policy posture CLG-17(b): reject-all — no clause accepts any context; net acceptance strictly STRONGER than source (empty set); must not be deployed in the source's place.
- Gap: transaction.find_input reference input lookup (pool_validator.ak:28) — no positional/reference input relation on the locked surface.
- Gap: redeemer payloads input_indexes/license_idx/admin_index/fee_to_index (types.ak:52-56) — redeemer-pattern clause heads unattested (CLG-15).
- Gap: input/output address and payment-credential filter walks (:95-116, :166-178, :374-382) — no input/output field or credential relations.
- Gap: inline-or-datums-dict output datum decode (:118-122, :280-284, :386-390, :487-491) — output-datum reads unexposed.
- Gap: value algebra — quantity_of/flatten/tokens reads and zero-add expected-value construction (:142-165, :210-225, :240-244, :729-732, :906-909, :1131-1134, :1191-1195) — unexposed.
- Gap: tx mint field checks from_minted_value (:253-254) and is_zero (:350, :450) — mint unexposed (CU-084/CU-104/CU-108/CU-113 disposition).
- Gap: dict.size(redeemers) == 1 single-redemption checks (:310, :412) — transaction redeemers map unexposed.
- Gap: license-deadline gate (:151-165) — positional indexing, single-token value read and ASCII-decimal bytearray_to_int (utils.ak:36-64) against BOTH validity bounds (:1163-1167); no CLG-16 pin taken (upper validity bound unexposed, CLG-07).
- Gap: apply_orders recursive pairwise order engine (:454-616) — unrestricted recursion (CLG-15).
- Gap: stableswap math get_d/get_d_mem/get_y/get_y_d — 255-loop Newton-Raphson converging recursions (pool_utils.ak:4-59, :29-128) — arithmetic construction beyond ground comparisons.
- Gap: list helpers zip_with/is_list_unique/compare_list_length/compare_list_with/list_at_index(_step)/verify_positive_ints/verify_non_negative_amounts (utils.ak:74-363) — higher-order predicates and all-style aggregates beyond count/2 and sum/3.
- Gap: datum-preservation and field-level equality conjuncts (:148-149, :317, :319, :420-423, :441) — operands ride the gapped output-datum and value reads.
- Deviation of posture, not policy: source authorization is token-gated (license :155-165, admin :341-348, :442-448), so no tx_signer goal or traversal_bound exists here (unused bounds are located errors, LD-D2).
- Parameters: the ten PoolParams anchors (types.ak:58-69) are neither relocated into the datum nor given a deployment relation — trust-model decline per CLG-19.3 (CU-043/CU-044 record); no literals fabricated.
- Datum module stand-in pool_datum_v1 imported but unused in a head pattern (schema modules not resolvable products at base commit, CLG-15 last row); would-be head spelled in the trailing comment.
- Accepted-pending-route (A6): locked-form artifact; the check route was NOT run by this lane (work order forbids builds/parsers/compilers) — controller verifies.
- Repo sibling validators lp_minting_policy.ak and order_validator.ak are outside the pinned source-path and unrendered (out-of-path, not a dropped leg).
- License recorded exactly as the work order pins (GPL-3.0-only, W7 user-ruling promotion); pinned-tree sibling license facts conflict (LICENSE.md GPL-3 vs aiken.toml:3 Apache-2.0), recorded as found.

Lane uncertainties for the reviewer: License: W7 user-ruling promotion — the ask pins GPL-3.0-only and it is recorded verbatim; the pinned tree's own facts conflict (LICENSE.md = GPL-3 'Version 3, 29 June 2007'; aiken.toml:3 = 'Apache-2.0'; .corpus-provenance.json license_files = [LICENSE.md]) — recorded as found, not reconciled by me. Purpose: header records the pinned file's own purpose (spending, pool_validator.ak:27); the repo's lp_minting_policy.ak carries minting but is outside source-path. Posture: whole-policy CLG-17(b) reject-all — net acceptance strictly STRONGER than the source (empty acceptance set); not deployable in the source's place. No CLG-16 time pin taken (deadline legs fully gapped). Locked-form accepted-pending-route (A6); per the work order no build/parser/compiler was run — the controller verifies the route. Reviewer left 'queued'; never self-accepted.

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

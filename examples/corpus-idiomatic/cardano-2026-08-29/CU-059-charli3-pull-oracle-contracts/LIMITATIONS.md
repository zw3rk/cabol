# LIMITATIONS — CU-059-charli3-pull-oracle-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Dropped subject: oracle_nfts minting policy (oracle.ak:51-207) — total-reject at the boundary decode; oracle instance creation/scaling/destruction unrenderable under this artifact alone
- auth_by_nft platform-authority leg (nft_based_auth.ak:7-27) inexpressible — R4PI 2026-10-13 sharpen: per-input policy-existence IS now probe-readable at runtime indexes (CALL "value-of-nth-input-asset ix policy name" > 0, CBL-31/32; the count guard orders the index first); the leg still fails closed because its address reads and value-map decomposition have no carrier (credential/value classes own the remainder)
- consensus.median (consensus.ak:10-27) uncomputable (sorting + rational quantile; no sort on the surface) — the median == price tie (oracle.ak:303) is not rendered
- check_reward_distribution (checks.ak:475-542) unrendered — IQR/Tukey-fence statistics plus per-node reward dict accounting
- Redeemers-map folds dropped (ScriptPurpose key shape unpinned by any in-repo authority, the CU-083 gap): spends_one_account_utxo_for_aggregation leg (b), spends_one_script_utxo_with_nft equality leg, spends_protocol_nft_inputs, count_dismissed_reward_accounts, check_reward_accounts_in_to_out_mapping
- find_script_inputs_by_token joint address+NFT filter weakened to input census + spent-quantity probes — the arm-1/arm-2 interlock leg is fail-open in the rendered-leg direction (neutralized by the closed verdict)
- find_own_protocol_policy_id's 'exactly one value entry with that name' half not enumerable; the policy id itself relocated to the WS-PROTOCOL-POLICY-ID placeholder
- own_hash (oracle.ak:229-230) relocated to the WS-OWN-HASH deployment placeholder — the spending input's address is unreadable on this surface
- oracle_conf.pause_period_length / reward_dismissing_period_length / fee_token relocated to deployment placeholders (instance/trust change, disclosed); platform_auth_nft not relocated (only consumer is the gapped auth leg)
- convert_reward_prices rate-NFT arm (checks.ak:373-401) rejects (fail-closed corner) — value-keyed reference find and rational ceil conversion unrenderable
- Reference-input settings NFT gate and uniqueness (find_referenced_datum, checks.ak:193-210) weakened to first-at-hash probes — a forged settings UTxO at the own hash authenticates (fail-open, the CU-044 class)
- Whole-value/whole-datum equality restated per-name/per-field — junk assets and decode-arity corners pass (fail-open)
- check_settings_sanity / validate_settings_form / check_nodes_update (checks.ak:585-623, 752-786) recorded not rendered
- does_not_produce_own_nft_outputs (checks.ak:334-347) unrenderable — no policy-keyed output scan
- find_node_by_signature first-signatory read (checks.ak:634-641) unrenderable (signatory read — credential class); arm 3's runtime output-index asset read (list.at(outputs, ix)) is expressible since the VC lane: CALL "value-of-nth-output-asset ix policy name" (CBL-31/32) walks outputs at any runtime index, fail-closed past the end, empty-policy/name literals reading the element's lovelace (value-pinned at every index by the concrete-CEK tests, R4PI 2026-10-13); the accepted artifact keeps its census restatement as history (accepted-row artifacts are byte-frozen this wave)
- WS-MAX-FEEDS=32 and WS-MAX-PAIRS=16 walk bounds are artifact-introduced (source lists unbounded); exceeding rejects, never truncates
- S9(18) COMP-5 arithmetic width vs Aiken unbounded Int (out-of-spec beyond 18 digits)
- Locked forms expected rejected by today's pre-lock route (A6) — no parser/build run by this lane; the controller verifies

Lane uncertainties for the reviewer: License recorded AGPL-3.0-only exactly as the work order directs (user-ruling W7 promotion; disclosed in banner) — note the pinned repo's own aiken.toml header says Apache-2.0; the work order's value stands, the controller owns the registry record. Sibling modules (core/datum, core/redeemer, core/checks, core/consensus, core/multisig, services/*) were read at the pinned commit for shapes/helper bodies under the CU-048/CU-142 convention; only validators/oracle.ak is hash-pinned (shasum -a 256 matched 4fe95cac...). New compositions of attested forms are flagged for review in the banner: EVALUATE MATCHING on the OPTIONAL boundary group, redeemer re-dispatch inside role paragraphs, datum-borne list walks, VALIDATE TIME-RANGE against a WS fence. As shipped (SPACES placeholders) every arm rejects; net relation: accepts nothing — strictly stronger than the source on the spending subject, minting subject total via boundary decode. No parse/build run (work order forbids; controller verifies) — accepted-pending-route per A6.

## pascard


- Lane w4c3 (Wave 4c-3 FAITHFUL, 2026-12-09): the r27 recorded-gap form is retired; The datum encoding is wire-width: the spending datum is RewardAccount Constr 2, 1-field (datum.ak RewardAccount; the unmatched pair fails E3 at oracle.ak:530-541). The compositional surface renders all six oracle_manager arms (oracle.ak:252-260, oracle.ak:347-380, oracle.ak:382-465, oracle.ak:467-498, oracle.ak:500-535) on the authentic Plutus wire shape with every Pairs<K, V> field (AggregateMessage, PriceMap, nodes_to_rewards) decoded as MapData, Gate 4c BF-11/BF-12; the OdvAggregateMsg continuation arm (oracle.ak:252-260, with the co-spent OdvAggregate redeemer's AggregateMessage payload decoded as TPairsBI with full key/value validation, core/checks.ak:90-91) is pinned by rows acc-aggmsg-continuation and rej-aggmsg-value-changed, the RedeemRewards arm (oracle.ak:347-380) by rows acc-redeem-node, rej-redeem-node-amount, rej-redeem-node-reordered-dist, acc-redeem-platform and rej-redeem-platform-duplicate-key (Gate 4c BF-3: both collectors now require exact ledger-order distribution equality — PlatformCollect entry-for-entry against the spent nodes_to_rewards (core/checks.ak:729) and NodeCollect against the first-entry remove_reward_entry remainder (core/checks.ak:644-706) — so duplicate-key erasure and reordered remainders reject), the ManageSettings arm (oracle.ak:382-465) by rows acc-manage-update, acc-manage-add-node, acc-manage-pause, acc-manage-resume, acc-manage-remove, rej-manage-remove-too-early and rej-manage-del-with-add, the ScaleDown arms (oracle.ak:467-498) by rows acc-scaledown-aggstate, acc-scaledown-empty-reward and rej-scaledown-unexpired, and the DismissRewards arm (oracle.ak:500-535) by rows acc-dismiss-rewards and rej-dismiss-too-early, with oracle_conf in the sidecar r37-batteries/CU-059.params.json. The settings are read from the referenced OracleSettings input (oracle.ak:265-267), pinned by rows acc-aggregate-odd-median, acc-aggregate-even-median and rej-aggregate-paused; the continuing RewardAccount output is located by flagging the allowing fee asset (oracle.ak:270-276), pinned by rows acc-aggregate-odd-median and rej-aggregate-output-missing-nft; the message feeds must be non-decreasing with the rank-order median (round-even) equal to the AggState price (oracle.ak:283-314), pinned by rows acc-aggregate-odd-median, acc-aggregate-even-median, acc-aggregate-median-rounds-to-even-down, acc-aggregate-median-rounds-to-even-up, acc-aggregate-single-node, rej-aggregate-wrong-median, rej-aggregate-unsorted-feeds, rej-aggregate-stale-creation, rej-aggregate-wrong-expiration and rej-aggregate-validity-too-wide; the multisig consumes settings nodes and signatories to the required count (oracle.ak:324-336), pinned by rows acc-aggregate-odd-median, rej-aggregate-missing-signer and rej-aggregate-insufficient-signatures; the fee asset net change covers the converted minimum fee (oracle.ak:318-329), pinned by rows acc-aggregate-odd-median, acc-aggregate-rate-conversion, acc-aggregate-rate-ceiling and rej-aggregate-insufficient-fee; the IQR/divergency reward distribution pays exactly node_fee to consensus nodes over carried balances (oracle.ak:337-345), pinned by rows acc-aggregate-divergency-outlier, acc-aggregate-iqr-zero-fallback, acc-aggregate-prior-reward, acc-aggregate-single-node, rej-aggregate-wrong-reward and rej-aggregate-outlier-rewarded; the AggState continuation input must be spent once with OdvAggregateMsg (oracle.ak:336-347), pinned by rows acc-aggregate-odd-median, rej-aggregate-missing-aggstate-input and rej-aggregate-wrong-aggstate-redeemer; an unmatched (redeemer, datum) pair rejects like the source E3 arm (oracle.ak:530-541) in row rej-aggregate-msg-on-reward-account. The oracle_nfts mint validator (oracle.ak:51-207) remains a disclosed dropped subject outside this spending entry. Live battery r37-batteries/CU-059.json: 44 rows at default and -O1 through the pinned pluc, 21 accepts and 23 rejects all matching the source, with zero fail-open rows.
- Gate 4c datum encoding disclosure: the AggState spending datum rows carry Constr 0 [price_data] (one-field) against the datum-shape check's ten-field reading of the source declaration; the consumed-subset rule (decided subset, review r31 B2(a)) licenses the rows' one-field shape against that reading (datum.ak OracleDatum AggState).
- (retired form, superseded w4c3) Lane l88 r27 (batch C4, verified centrally):- Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w4c3) RECORDED GAP: this unit ships no artifact. All six oracle arms demand an unsatisfiable zero-key signature: the unit rejects every source-shaped input (CU-059.prefail.json logs the two accept-mismatches). Node-multisig checks, median consensus, fee accounting and value conservation are inexpressible.
- (retired form, superseded w4c3) Honest guard: per-arm require(OracleAggregatePublished / OracleNodeMedianAccepted / RewardsRedemptionValid / OracleSettingsManaged / OracleScaleDownRewardsValid / OracleScaleDownAggStateValid (ctx.TxInfo)), each arm a gated block of expect bindings and and-combined checks (oracle.ak:252-541).
- (retired form, superseded w4c3) Measured refusal: proposed-CU-059.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 207:15; no artifact is written. See CU-059.verification.md for commands, exits and the runner logs.
- (retired form, superseded w4c3) Batteries: CU-059.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-059.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w4c3) PAS-01 one-program-per-file: only the spending validator oracle_manager rendered; companion mint policy oracle_nfts (MintToken/ScaleToken/BurnToken, oracle.ak:51-207) unrendered and disclosed in the purpose header
- (retired form, superseded w4c3) OracleDatum is a 3-way variant with constructor payloads (core/datum.ak:55-59) — undeclarable (PAS-15(3)); no datum record declared; the source's datum-presence expect (oracle.ak:216) is not carried [CAP:DATUM-NESTED]
- (retired form, superseded w4c3) (redeemer, in_datum) pair dispatch (oracle.ak:250) reduced to redeemer-only dispatch; datum-side halves dropped — fail-closed branches mean no class is loosened [CAP:DATUM-NESTED]
- (retired form, superseded w4c3) Redeemer constructor payloads (AggregateMessage, collector+corresponding_out_ix, SettingsRedeemer, RewardRedeemer) bind on the surface (PAS-15(3)/PAS-13), and the payload-carrying branches are dropped — operands stay unconsumed.
- (retired form, superseded w4c3) All six spending branches fail closed per PAS-19(b) via SignedBy(56-zero nobody placeholder) — the artifact accepts nothing (strictly stronger than source); the oracle's aggregation/reward/governance/scaling/dismissal liveness is unreachable on this artifact
- (retired form, superseded w4c3) is_aggstate_expired fence deliberately not rendered: operand lives in an undeclarable variant payload under Option with or_else(True) default (core/checks.ak:349-357) — recorded decision, not a silence
- (retired form, superseded w4c3) Node multisig check_nodes_multisig (core/multisig.ak:4-52) inexpressible: recursion and list surgery (PAS-15(6)/(7)/(9)) plus datum-configured node hashes — the FC03 const-set CountUnique form is barred (A7/PAS-21(3)) [CAP:LOOPS]
- (retired form, superseded w4c3) All time fences inexpressible: is_aggstate_expired Option/lookup, validate_dismissing_period t+period arithmetic (core/checks.ak:826-836), RemoveOracle pause window (oracle.ak:402-412), get_current_time start end midpoint (time.ak:11-25), (PAS-15(8)/(11), PAS-10) [CAP:ARITH] [CAP:LOOPS]
- (retired form, superseded w4c3) All input/output/reference-input scans inexpressible: auth_by_nft (nft_based_auth.ak:7-31), find_out_datum_and_value function (core/checks.ak:144/193), list.at by redeemer-carried corresponding_out_ix index (oracle.ak:373), find_referenced_datum, count_dismissed_reward_accounts, does_not_produce_own_nft_outputs (PAS-15(6)/(8), PAS-12) [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] [CAP:REF-INPUT] [CAP:LOOPS]
- (retired form, superseded w4c3) Function conserves_utxo_value_strict in_value out_value Value Bool (core/checks.ak:447-450). Value conservation/equality is inexpressible (PAS-15(12)); mint-map token lookups barred (PAS-11); median/fee/IQR arithmetic barred (PAS-15(11)) [CAP:VALUE-SUM] [CAP:MINT] [CAP:ARITH]
- (retired form, superseded w4c3) Validator parameter oracle_conf (platform_auth_nft, pause/dismissing periods, fee_token Option) dropped — script parameters ship (CU-148/PAS-26), while the config record (with Option field) has no declarable parameter type on this surface (PAS-15(3)/(8)/(10)); feeds only dropped legs, nothing fabricated (PAS-21(3))
- (retired form, superseded w4c3) Source fail labels E1/E2/E3 dropped — no reject channel (PAS-15(4)); undeclared redeemers reject by matching no branch, mirroring oracle.ak:530-541/538-540
- (retired form, superseded w4c3) Parse gate not run — prohibited for this lane (controller verifies); artifact replicates the accepted W7 CU-062 shell form

Lane uncertainties for the reviewer: License: row is a user-ruling copyleft promotion (W7-makeup-selection.md:13,43 'AGPLv3 — exception'); header records AGPL-3.0-only exactly as the ask directs, but the pinned snapshot's aiken.toml itself declares license = "Apache-2.0" — provenance conflict disclosed here, header value untouched per instruction. Subject choice: oracle_manager (spend) rendered over oracle_nfts (mint) per the source's own 'main oracle validator' ranking. Oracle reference (oracle.ak:4), and the CU-043/CU-062 multi-validator precedent; a reviewer could prefer the mint half (PAS-20 near-miss shape) — disclosed in header. Parse gate NOT run: the ask prohibits parsers/builds (controller verifies); the artifact copies the accepted W7 CU-062 shell form. ABI facts (redeemer/datum/config token names C3AS/C3CS/C3RA) grounded in dependency modules outside the pinned path/hash, cited for ABI facts only (CU-043 device).
- (retired form, superseded w4c3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 6-arm constr dispatch. Verdict battery pairs-3.json CU-059 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 21 contexts.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-059-charli3-pull-oracle-contracts.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-059-charli3-pull-oracle-contracts.abas:20:19 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-20-infile-type.abas (ABA-20), ABA-20-keyhash-eq.abas (ABA-20), ABA-20-let-arith.abas (ABA-20), ABA-20-minting-own.abas (ABA-20).

## karda

- Minting half oracle_nfts (oracle.ak:51-207) has no locked statement (KRD-15(2)); no-export posture, obligations kept as header contract-not-code (CU-084/CU-201/CU-006).
- No redeemer reaches a locked policy (KRD-15(4)/(6)); the seven-arm (redeemer, in_datum) dispatch (oracle.ak:250-535) and its redeemer-carried payloads have no carrier.
- Every arm's core checks need unsanctioned TxInfo views (outputs/reference-inputs/inputs traversal, value conservation, pair-map arithmetic, midpoint time) — KRD-15(5)/(6); none enforced.
- check_nodes_multisig (multisig.ak:4-52) not spelled even as a surrogate: it consumes tx signatories against the redeemer-carried message; a signatories-only count would state a weaker rule (CU-084).
- Arm-specific time fences (interval.is_entirely_after) not enforced redeemer-blind (the CU-006 contradicting-fences rule); KRD-16 pin recorded: strict > over tx[`validity;`from].
- OracleConfiguration/NftsConfiguration parameters not relocated (KRD-19(3) exception): identity literals have no frozen spelling (KRD-12/KRD-15(1)) and relocation would invert the documented immutability trust model (datum.ak:75-80). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum module mirrors the OracleSettings payload as a single-tag constrType; the three-constructor OracleDatum sum and the Option<PosixTime>/pair-map payloads have no single-tag spelling — the module owns the tag distinction (CU-142/CU-145/CU-006 deviation).
- A spend additionally requires the declared constructor-wrapped record where the source accepts any of the three sum constructors (required-Just boundary, KRD-15(3)) — recorded deviation; it can only narrow acceptance.
- Unattested constrType field types (node-hash lists, rationals, nested records, bare integers) owned by the module record; the fail-closed policy reads no datum field, so none enters artifact code.
- Posture fail-closed (KRD-17(b)): body returns 0b; net acceptance relation strictly stronger — rejects every transaction; accepts nothing the source accepts and nothing it rejects.
- Source failure labels E1/E2/E3 (oracle.ak:205,539,534) have no trace facility on this surface; subsumed by the never-admitting body, not weakened.

Lane uncertainties for the reviewer: License recorded exactly as given (AGPL-3.0-only); the row is a W7 user-ruling promotion and the controller owns the registry record. The repo's aiken.lock pins aiken-lang/stdlib v3.0.0, which is not vendored in the corpus body; the is_entirely_after strict-> pin is grounded in the three vendored v2-era stdlib copies (textually identical, interval.ak:389-399) plus CU-043's v2 record — a v3 semantics change would not alter the fail-closed posture since no fence is enforced. The karda syntax route was not run (the ask forbids builds/parsers; controller verifies), and the style guide's verification note records the base-commit route rejects locked forms anyway (A6 accepted-pending-route). Review is queued; no self-acceptance. Cross-language subject consistency (spending half exported) is controller-owned reconciliation.

## cardalog

- Minting purpose of oracle_nfts unspellable: no minting purpose constructor attested on the locked surface (only spending_script, fixture:14); purpose never swapped — the whole mint policy is a recorded gap
- TxInfo mint-field reads (assets.tokens/dict.get per token name, oracle.ak:56-71,109-113,151,190-191) unexpressible — mint field unexposed
- Input enumeration and find-by-output-reference (utxo_ref membership, oracle.ak:72-76) unexpressible
- Redeemers-list scans (spends_protocol_nft_inputs, spends_one_script_utxo_with_nft, spends_one_account_utxo_for_aggregation, count_dismissed_reward_accounts) unexpressible
- Output enumeration with datum+value (find_out_datum_and_value*, list.at index, oracle.ak:77-82,253-254,270-276,373,420-421) unexpressible
- Reference-input datum reads (find_referenced_datum for core settings, oracle.ak:115-120,154-159,267-268,507-508) unexpressible
- Value algebra unexpressible: auth_by_nft token-dict equality + address round-trip, conserves_utxo_value(_strict), fee net change, minimum fee, utxo_size_safety_buffer, does_not_produce_own_nft_outputs, policy-id/token-name identity; own-hash derivation (oracle.ak:228-230) is an address read
- Redeemer payloads (OdvAggregate message, RedeemRewards collector/corresponding_out_ix, ManageSettings action) unreadable — no redeemer-pattern heads; tag facts record constructor-index surface only
- Node multisig (check_nodes_multisig, multisig.ak:4-85) unexpressible: needs payload feeds + reference-datum node list + distinct-signer threshold; no signer leg expressed and no traversal_bound declared (unused bounds are located errors)
- Median/IQR consensus and reward-distribution arithmetic over data-carried pairs/maps (consensus.ak, checks.ak:475-583,644-825) unexpressible — no iteration construct
- Time fences unexpressible: get_current_time (both bounds + size cap + midpoint, time.ak:11-25) and full-range interval.is_entirely_after vs datum instants (is_aggstate_expired, validate_dismissing_period, RemoveOracle oracle.ak:402-412); no CLG-16 helper mapping lands, tx_validity_start/2 never called
- Two source validators collapse to one exported entry (locked surface: one module, one export_validator) — component census recorded in the header
- Posture is CLG-17 rung (b) reject-all: net acceptance relation strictly STRONGER than the source (nothing accepted where the source conditionally accepts); artifact must not be deployed in the source's place
- Parameters (NftsConfiguration, OracleConfiguration) and config constants (C3CS/C3RA/C3AS, iqr_applicability_threshold 4) recorded header-only, not relocated into datums, no hex literals fabricated (CLG-19.3/CLG-10)
- Datum contracts (OracleDatum/PriceData/OracleSettingsDatum/RewardAccountDatum) recorded header-only — no datum module imported (no resolvable product datum module; no clause references a datum shape)
- Accepted-pending-route per A6: locked-form artifact; today's check route rejects locked forms (HARNESS.md baseline 2026-09-22); this lane ran no builds, parsers, or compilers — the controller verifies
- LD-D3 predicate/argument/determinism directive forms are authority-sanctioned supplemental forms, not fixture-attested (CLG-12)
- OracleRedeemer tag facts do not capture the three payload-bearing constructors — disclosed in header, never silent

Lane uncertainties for the reviewer: License: pinned AGPL-3.0-only recorded verbatim per the W7 user-ruling caveat (promotion disclosed here); it matches the repo LICENSE (AGPL-3) but aiken.toml's metadata field declares Apache-2.0 — tension recorded, value never altered. Constructor ids 0-5/0-2 are grounded in declaration order (the CU-089-recorded Aiken rule; CU-159's PlutusTypeData grounding); the repo's plutus.json blueprint carries no datum/redeemer schemas to cross-check. No sibling-language CU-059 artifact existed to reconcile posture with — this lane is the unit's first artifact. Reviewer is 'queued' per A11/A12; senior review pending, never self-accepted. Checks run this session: shasum -a 256 (match), grep-level header/forbidden-form/directive/scope checks; the check route was NOT run (lane law: no builds/parsers/compilers; controller verifies).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #11: - Reference-input settings NFT gate and uniqueness (find_referenced_datum, checks.ak:193-210) weakened to first-at-hash probes — a forged settings UTxO at the own hash authenticates (fail-open, the CU-044 class)
- pascard #9: - All input/output/reference-input scans inexpressible: auth_by_nft (nft_based_auth.ak:7-31), find_out_datum_and_value/find_referenced_datum (core/checks.ak:144/193), list.at by redeemer-carried index (oracle.ak:373), count_dismissed_reward_accounts, does_not_produce_own_nft_outputs (PAS-15(6)/(8), PAS-12)
- adabasic #7: - Reference-input reads (core settings :267-268/:359-360, rate-NFT fee conversion, ScaleToken core read) inexpressible (ABA-08/ABA-20).
- karda #3: - Every arm's core checks need unsanctioned TxInfo views (outputs/reference-inputs/inputs traversal, value conservation, pair-map arithmetic, midpoint time) — KRD-15(5)/(6); none enforced.
- cardalog #6: - Reference-input datum reads (find_referenced_datum for core settings, oracle.ak:115-120,154-159,267-268,507-508) unexpressible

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
- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. the oracle (redeemer, datum) dispatch, required_node_signatures_count, platform-auth NFT roundtrip and continuing-output legs need traversal the locked surface has no spelling for, so the artifact admitted nothing. Battery CU-059-charli3-pull-oracle-contracts.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-059-charli3-pull-oracle-contracts.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 NodeMultisigAuthorizesSettingsUpdate).

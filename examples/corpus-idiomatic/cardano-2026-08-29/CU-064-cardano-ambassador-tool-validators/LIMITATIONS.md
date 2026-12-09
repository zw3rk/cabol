# LIMITATIONS — CU-064-cardano-ambassador-tool-validators

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired total-reject form is replaced by the whole `proposal.spend` entry (spend.ak:7-28) on the original wire shape. Instance (CBL-41 `SCRIPT-PARAMETERS`, sidecar `CU-064-*.params.json`): ORACLE-NFT (oracle_nft, 7). The handler reads neither its datum nor its redeemer (8-13): both flow as raw Data, so datum-less spends and any redeemer shape validate.
- Oracle lookup (16-17; utils.ak:13-33): the FIRST reference input holding exactly one oracle_nft token under the empty asset name is used; a later reference input never rescues a first match that fails; no match, a quantity other than one, a non-empty asset name, a spent (non-reference) oracle input, a missing datum and a datum hash all reject. The oracle datum is cast strictly to OracleDatum (types.ak:19-39): rebuilt from its nineteen fields and compared whole (extra or missing fields reject), the ByteArray and Int fields are forced, and the admin Address list and the eight Address fields are checked by shape (Address Constr 0 [Credential, Option<Stake>], Credential Constr 0|1 [bytes], Stake Inline Constr 0 [Credential] or Pointer Constr 1 [Int, Int, Int], Option None Constr 1 [] / Some Constr 0). proposal_token is the field kept (18).
- Own input (19): the first input named by the spending out-ref. Token identification (21-22): the own input Value holds exactly one asset name under the proposal_token policy (the quantity is not read, so a quantity of three is accepted, as in the battery). Burn (23): under that policy the mint holds exactly that one name at -1 (other policies in the mint are unconstrained).
- Disclosed library readings: the cocktail helpers `value_policy_info` and `policy_only_minted_token` and `utils.get_oracle_nft_datum` are not in the fetched file; they are read as above, following the battery oracle rows (which exercise only unambiguous shapes: one asset name under the policy, no accepted mint mixing a second name of the policy). Non-spending purposes reject at the tagged LINKAGE boundary (SPENDING-INFO TAG 1), the else(_) fail arm (26-28). Error strings are not carried.
- Net acceptance relation: FAITHFUL. The 32-row battery (8 accepts, 24 rejects, approved pluc, default and -O1) matches the original verdict on every row.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. The proposal burn gate (spend.ak:14-23) is rendered on the original wire shape with oracle_nft as a script parameter (sidecar r37-batteries/CU-064.params.json). get_oracle_nft_datum (utils.ak:13-33): the FIRST reference input holding quantity 1 of oracle_nft under the empty asset name supplies the oracle datum (rows acc-oracle-ref-second and acc-oracle-first-candidate-valid-second-bogus accept; rows rej-no-reference-inputs, rej-oracle-nft-quantity-two, rej-oracle-nft-named-token and rej-oracle-first-candidate-wrong-proposal-token reject), which must be inline (rows rej-oracle-no-datum, rej-oracle-datum-hash reject) and a full 19-field OracleDatum (types.ak:19-39) with every Int, ByteArray and Address walked (rows rej-oracle-datum-short, rej-oracle-admin-bad-stake, rej-oracle-threshold-not-int, rej-oracle-treasury-address-malformed reject; rows acc-oracle-admins-empty and acc-oracle-addresses-pointer-stake accept). find_input (spend.ak:19) takes the spent out-ref (row rej-own-input-missing rejects; row acc-other-inputs-present accepts); value_policy_info (spend.ak:21-22) needs exactly one token under proposal_token in the spent value (rows rej-own-value-no-proposal-policy and rej-own-value-ada-only reject); policy_only_minted_token (spend.ak:23) needs the mint to be exactly that token at -1 (rows rej-no-burn, rej-mint-instead-of-burn, rej-burn-two, rej-burn-wrong-name, rej-burn-wrong-policy and rej-burn-two-names-same-policy reject; row acc-burn-proposal-token accepts). The datum and redeemer are never read (rows acc-redeemer-ignored and acc-spend-datum-present-ignored accept); else(_) fail (spend.ak:26-28) is the SpendingScript cast (row rej-minting-purpose rejects). Disclosed, not row-tested: the cocktail helpers value_policy_info and policy_only_minted_token are not vendored in the pinned snapshot and are read from their call sites; corners that depend on the library (several tokens under the proposal policy in the spent value, other policies minted next to the burn) carry no row and the artifact refuses both. Net acceptance relation: 43-row original-shaped battery, 13 accepts and 30 rejects, 43 MATCH, 0 disclosed DIFFs.
- (retired form, superseded w3d3) Whole source policy stays off-surface on the locked pascard surface; expressible subset is the spending program shell alone (header records this per PAS-19).
- (retired form, superseded w3d3) Oracle leg dropped: no reference-input accessor, no find-with-predicate scan, no Option handling (PAS-15(6), (8)); no Value quantity lookup (PAS-15(12)); no inline-datum decode form. [CAP:REF-INPUT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- (retired form, superseded w3d3) Own-input lookup by output reference (find_input, spend.ak:19) dropped: inputs scan + Option (PAS-15(6), (8)).
- (retired form, superseded w3d3) Token-identity recovery (value_policy_info, spend.ak:21-22) dropped: Value operation (PAS-15(12)).
- (retired form, superseded w3d3) Mint burn check (policy_only_minted_token with -1, spend.ak:23) dropped: no evidenced mint accessor (PAS-11; PAS-15(11), (12)); negative quantity and no-other-policy confinement unspellable; FC04 MintsExactlyOne/AuthoritySpent are minting-purpose forms, not reused under spending (CU-084 twin disposition) [CAP:MINT].
- (retired form, superseded w3d3) Validator parameter oracle_nft: PolicyId has no surface form; no datum-relocation (would change trust model) and no placeholder const fabricated (PAS-21(3), A7).
- (retired form, superseded w3d3) RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): the unit ships no artifact. The bare-accept shell is fail-OPEN (accepts spends lacking the oracle reference input or the exact -1 burn, both rejected by the source; value-proven by r27 battery CU-064.prefail). The burn guard cannot be restored on the locked surface, so the unit declares the honest `ProposalTokenBurnt` predicate and refuses with the located `[PASC-EP-E008] unknown predicate 'ProposalTokenBurnt'`; `pascard parse` still exits 0. R27 battery CU-064.json: CLAIM-VERIFIED RECORDED-GAP.
- (retired form, superseded w3d3) No datum record declared: Option<ProposalDatum> envelope unspellable (PAS-15(8)) and ProposalDatum's receiver: Address / metadata: Data are outside evidenced field types (PAS-04, PAS-15(10)); a typed-datum shell would add a Just/shape rejection the source does not make. [CAP:DATUM-NESTED]
- (retired form, superseded w3d3) No redeemer enum exists in the source; PAS-18 constructor-order preservation not applicable (recorded).
- (retired form, superseded w3d3) Net acceptance relation: artifact strictly weaker than source (bare accept accepts a strict superset; source rejects when any expect/leg fails); no leg stronger - a recorded deviation, not a silence (PAS-19(c)).
- (retired form, superseded w3d3) Parse gate NOT run by this lane (ask forbids builds/parsers; plan L-4/A5) - controller must run 'dune exec pascard -- parse <artifact>' and record VERIFICATION.md.

Lane uncertainties for the reviewer: 1) The cocktail dependency (value_policy_info, policy_only_minted_token) is NOT vendored in the pinned snapshot (aiken.lock lists only stdlib v2.2.0 + vodka 0.1.13; the corpus row records the same), so its helpers are characterized from use sites (spend.ak:21-23), the repo spec (spec/5_proposal/spend.md:16-18), and the pinned lib/utils.ak+types.ak only - the posture is unaffected since every leg is inexpressible on any reading, but the header's cocktail semantics are use-site grounding, not cocktail source. 2) PAS-19 says review sets the posture when the whole policy is inexpressible: the senior reviewer must confirm bare-accept fail-open (CU-084 precedent) is the intended rung here. 3) The units.jsonl note calls the cocktail helper scans 'expressible' (corpus-general sense); on the pascard locked surface they are below the expressive subset (PAS-15(6)/(8)/(12)) - wording difference is deliberate, not a contradiction.
- (retired form, superseded w3d3) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-064-cardano-ambassador-tool-validators agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- Wave 3d-3 state: FAITHFUL. 32-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 8 accept/accept, 24 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR ProposalSpend SPENDING CONTEXT Ctx`) through the shared `Cardano_ir` lowering; the handler and the pinned utils.ak / types.ak helpers are spelled in full, with no per-contract recognizer.
- Deployment and wire: oracle_nft (spend.ak:7) is the PARAMETER `OracleNft` (a `--params` sidecar value, not a source literal). The spent datum (Option<ProposalDatum>, spend.ak:9) and the redeemer (spend.ak:10) are never read, so datum-less spends and any redeemer accept like the source. Other purposes fail (spend.ak:26-28).
- Oracle lookup (spend.ak:16-18, utils.ak:13-33): the FIRST reference input whose value holds exactly one oracle NFT under the empty asset name is the oracle (a later reference input never rescues a failing first match); its datum must be inline and cast to `OracleDatum` (lib/types.ak:19-39, 19 fields). The cast reads every field and both shapes of every Address (credential and optional stake reference, including the pointer form), as `expect` does; `proposal_token` is the field the handler keeps.
- Own input and burn (spend.ak:19-23): the input carrying the spent output reference must hold exactly one asset name under proposal_token (value_policy_info), and the mint must hold exactly that one name under the policy at -1 (policy_only_minted_token); other policies in the mint are unconstrained.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: the exact semantics of the cocktail helpers value_policy_info and policy_only_minted_token (outside the pinned snapshot; the artifact reads them as "exactly one name under the policy" and "exactly that one name at -1", and the rows feed only shapes where that reading is unambiguous), and the quantity held by the own input (value_policy_info returns it and the handler ignores it).

## karda

- Wave 3d-3c2 (FAITHFUL, 2026-12-08): the RECORDED-GAP refusal is retired. `PlutusV3.spending[`data; proposal]` states the proposal burn gate (spend.ak:14-23) with `oracle_nft` as a script parameter (sidecar r36-batteries/CU-064-cardano-ambassador-tool-validators.params.json, instance aa*28). The datum and redeemer are never read in the source (spend.ak:9-10), so the datum-unread spending form is used.
- Stated legs: the reference input holding quantity 1 of oracle_nft under the empty asset name supplies an inline OracleDatum (19 fields, types.ak:19-39, nested Address codecs); the spent input is found by its out ref; the spent Value holds exactly one token under the datum's proposal_token policy; the mint is exactly that token at -1 (rows acc-burn-proposal-token, acc-redeemer-ignored, acc-oracle-ref-second, acc-other-inputs-present, acc-own-value-other-policy-ignored, acc-oracle-ref-carries-other-tokens, acc-empty-asset-name-proposal-token, acc-oracle-admins-empty, acc-oracle-proposal-token-other-policy, acc-spent-quantity-two-burn-one, acc-oracle-first-candidate-valid-second-bogus accept; rej-no-burn, rej-mint-instead-of-burn, rej-burn-two, rej-burn-wrong-name, rej-burn-wrong-policy, rej-burn-two-names-same-policy, rej-no-reference-inputs, rej-oracle-nft-quantity-two, rej-oracle-nft-wrong-policy, rej-oracle-nft-named-token, rej-oracle-no-datum, rej-oracle-datum-hash, rej-oracle-datum-not-constr, rej-oracle-datum-short, rej-oracle-proposal-token-not-bytes, rej-oracle-admin-malformed, rej-oracle-admin-bad-credential-tag, rej-oracle-admin-bad-stake, rej-oracle-datum-wrong-tag, rej-own-input-missing, rej-own-value-no-proposal-policy, rej-own-value-ada-only, rej-oracle-first-candidate-wrong-proposal-token, rej-minting-purpose reject).
- Every `admins` element is validated like the source's typed `expect OracleDatum` (on-chain/lib/utils.ak:31): an each over the decoded list tests the payment and stake credential of each Address (rows rej-oracle-admin-malformed, rej-oracle-admin-bad-credential-tag, rej-oracle-admin-bad-stake reject). The oracle input is the first reference input holding the NFT, stated as a first-match index (`col @ *& mask`) like `list.find` (on-chain/lib/utils.ak:19-23): rows rej-oracle-first-candidate-wrong-proposal-token and acc-oracle-first-candidate-valid-second-bogus match.
- Library semantics not in the fetched source: cocktail `value_policy_info` and `policy_only_minted_token` (the repository vendors only aiken-lang/stdlib and vodka by lock file) are read from their call sites: the spent value must hold exactly one token under the proposal policy, and the mint must be exactly that token at -1. Corners that depend on the library (several tokens under the proposal policy in the spent value, other policies minted alongside the burn) carry no battery row. Whether the Aiken boundary casts the unused `Option<ProposalDatum>` before the body runs is a compiler behaviour not in the fetched file; no row asserts a malformed spent datum, and the battery carries no row with a present spending datum.
- Net acceptance relation: 35-row original-shaped battery, 11 original accepts, 24 original rejects, 35 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL.

## cardalog

- All four source policy gates are unspellable on the locked surface; artifact is reject-all (entry with no clause) and must not be deployed in the source's place.
- Spending-purpose boundary shell deliberately refused (would accept any spend of the proposal UTxO without the burn); rationale recorded in header.
- No datum module imported: source never decodes its Option<ProposalDatum> datum; a stand-in module would fabricate an unused construct.
- Accepted-pending-route per A6: locked-form artifact not checkable by today's cardalog route; per work order this lane ran no builds, parsers, or compilers (controller verifies).
- No LIMITATIONS.md written: the ask restricts this lane to one artifact file; all gap/posture disclosure lives in the % header per the CU-060/CU-116 single-file convention.

Lane uncertainties for the reviewer: 1. cocktail (value_policy_info, policy_only_minted_token) is not vendored in the snapshot (on-chain/aiken.lock:4-24 pins only stdlib v2.2.0 + vodka 0.1.13; no cocktail dir under on-chain/); its semantics are read from call sites alone, with the burn reading additionally grounded by the repo's own spec (spec/5_proposal/spend.md:16-18, 'Proposal token in own input is burnt') — a stronger ground than the sibling .abas had. 2. Base commit 2c2700dcc... cited from the sibling artifacts' headers (the ask prohibits git commands, so HEAD was not checked). 3. Reviewer field left 'queued' per CLG-19.1; controller fills after review.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #2: - Oracle leg dropped: no reference-input accessor, no find-with-predicate scan, no Option handling (PAS-15(6), (8)); no Value quantity lookup (PAS-15(12)); no inline-datum decode form.
- adabasic #1: - Whole policy fail-closed (ABA-22 rung b): oracle reference-input lookup (spend.ak:16-18, utils.ak:13-32), own-input resolution (:19), own-input value match (:21-22), mint burn gate (:23) all inexpressible; artifact accepts nothing, strictly stronger than the source on every input.
- adabasic #2: - No iteration on the locked surface (ABA-13): the reference-input list scan (utils.ak:17-23) is a gap.
- karda #1: - Reference-input, own-input-value, and mint-field TxInfo views do not exist on the locked surface (KRD-15(5)/(6)) — the oracle scan, token identification, and burn legs stay contract, not code.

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

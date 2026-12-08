# LIMITATIONS — CU-052-cip-113-programmable-tokens-core

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Reject-all posture: every source policy leg beyond the boundary decode is inexpressible; the artifact accepts nothing — strictly stronger than source (CBL-28(b); the CU-001/CU-051 shape).
- Withdraw-0 invocation proof (issuance_mint.ak:45-51, 128-135) untranslatable: scan of (Credential, Int) withdrawal pairs comparing against the minting_logic_cred parameter — no typed script-credential identity usage or whole-Data equality on the locked surface (CBL-25).
- verify_registry_node (issuance_mint.ak:178-198) untranslatable: assets.has_nft_strict binding of the registry NFT asset name to own_policy, inline-datum decode to RegistryNode (registry_node.ak:51), datum key == own_policy — no NFT probe, no output inline-datum extraction, no Data equality (CBL-25).
- no_escape custody (issuance_mint.ak:157-176) untranslatable: per-output PLB payment-credential equality, inline-stake-credential expect, seizable shape (lib/assets.ak:230-236: no datum hash, no reference script), dict.is_empty(tokens(value, own_policy)) — no address introspection, output-shape predicate, or token-map emptiness spelling (CBL-25).
- Delegation branch (issuance_mint.ak:107-125, 222-350) untranslatable: coordination UTxO locate by params NFT (params.ak:9), live delegate credentials read from datum fields 2/3 (params.ak:131-141), redeemers-map lookup by Withdraw credential, TokenExists(idx) in TransferRedeemer.proofs (types.ak:10-15) and ThirdPartyRedeemer.registry_node_idx (types.ak:53-59) membership (CBL-25).
- Four validator parameters (programmable_logic_base, registry_node_cs, minting_logic_cred, params_policy) undeclared: no locked construct and no datum to relocate to (minting policy); disclosed placeholders not fabricated because every consumer is itself a recorded gap (CBL-30(3); CU-051/CU-048 precedent).
- No mint census added: the source never inspects the mint delta (custody is output-side via no_escape plus ledger value conservation, issuance_mint.ak:143-156); adding one would strengthen beyond the source (A2).
- Redeemer index binds state the destructuring shape only; indexed list.at access into outputs/reference_inputs with the redeemer index has no expressible range check or element probe (CBL-25 list-length gap).
- Parser not run per work order (controller verifies); locked-surface forms (tagged LINKAGE, EVALUATE MATCHING) are expected to be accepted-pending-route per style-guide A6.

Lane uncertainties for the reviewer: Constructor tags for MintingRegistryProof were taken from the type declaration order at lib/types.ak:115-118 (RefInput = Constr 0, OutputIndex = Constr 1), not the validator's match order (issuance_mint.ak:87-126 lists OutputIndex first) — grounded by reading types.ak, but never parser-checked: the ask forbids running parsers/compilers, so the controller verifies. Whether EVALUATE MATCHING type-checks the PROOF-INDEX bind against PIC S9(18) COMP-5 on the pre-lock route is unverified. Reject-all follows CBL-28(b) and the accepted CU-051 sibling precedent; no leg was made fail-open because every source leg rejects on failure. Net acceptance relation: the artifact accepts nothing — strictly stronger than the source.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. The whole issuance_mint policy is expressed over the ledger: the minting-logic withdrawal proof (any withdrawal keyed by the minting_logic_cred parameter), both MintingRegistryProof modes (OutputIndex reads outputs[index], RefInput reads reference_inputs[index]; verify_registry_node: strict single-NFT value under registry_node_cs named own_policy, inline datum, RegistryNode decode of all seven fields, key == own_policy), no_escape custody over every output (programmable_logic_base outputs need an inline stake credential, no datum hash and no reference script; every other output holds no own_policy token; byte-identical outputs count separately), and delegate_covers_own_registry_node for RefInput (first strict ProtocolParams coordination UTxO, transfer_cred field 2 with TokenExists(index) among the TransferRedeemer proofs, else third_party_cred field 3 with registry_node_idx == index; the or short-circuits custody; every source trap, a missing datum or field, a bad Credential or a malformed redeemer, rejects) (rows acc-o01-outputindex-node-0-plb-output-holds, acc-f01-refinput-node-ref-0-no-coordination, acc-d01-delegate-withdraw-transfer-with-tokenexists-0, acc-p01-delegate-b-third-party-registry-node accept; rows rej-o02-outputindex-no-withdrawal-all, rej-o21-outputindex-minted-tokens-key-address, rej-d02-delegate-proofs-name-another-node-index, rej-d13-delegate-malformed-proof-constr-2-in, rej-x04-spending-purpose-else-fail reject). The parameters programmable_logic_base, registry_node_cs, minting_logic_cred and params_policy are typed script parameters valued from r37-batteries/CU-052.params.json; the redeemer index payload and every datum and redeemer constructor decode on the original wire shape. 100 rows (24 accepts, 76 rejects), default and -O1 agree.
- Disclosed out-of-battery corners (lane w3d3): the library files registry_node.ak, assets.ak (is_seizable_output_shape), utils.ak (expect_inline_datum) and stdlib v3.1.0 (has_nft_strict, tokens) are not in the pinned source blob (the cached originals hold issuance_mint.ak, lib/types.ak and params.ak): their semantics were read at the same commit and tag by the sibling CardaLog lane, which confirmed its 100 source-read verdicts by running the original compiled with aiken 1.1.24 and stdlib v3.1.0; a Constr with MORE fields than a type has is fed to no row; a PasCard record decodes a field only where it is read, so the artifact forces every field the Aiken expect checks (CredOk, IntOk, NodeKeyIs), and a form of non-canonical data outside those casts is outside the battery; the custody scan decodes the whole Address of every output where the source reads only the payment credential of non-PLB outputs (ledger addresses always decode); Values are read as ledger Values (unique policy and token keys, ADA first).
- (retired form, superseded w3d3) Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: this unit ships no artifact. Both issuance arms demand an unsatisfiable zero-key signature: the unit rejects every source-shaped input (CU-052.prefail.json logs the two accept-mismatches). OutputIndex/RefInput registry proofs, delegate cover and no_escape custody are inexpressible (PAS-11/12/13).
- (retired form, superseded w3d3) Honest guard: per-arm require(RegistryNodeOutputAndCustodyValid(ctx.TxInfo)) (OutputIndex) and require(RegistryNodeDelegateCoverValid(ctx.TxInfo)) (RefInput), naming verify_registry_node and custody_ok (issuance_mint.ak:88-155).
- (retired form, superseded w3d3) Measured refusal: proposed-CU-052.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 122:15; no artifact is written. See CU-052.verification.md for commands, exits and the runner logs.
- (retired form, superseded w3d3) Batteries: CU-052.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-052.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w3d3) minting_logic_invoked withdrawal-scan leg dropped — no withdrawal vocabulary or collection iteration on the surface (PAS-15(6)/(7); PAS-11 forbids invented accessors); the arm carrying it fails closed via the unsatisfiable nobody signature (PAS-19(b)).
- (retired form, superseded w3d3) OutputIndex proof leg dropped: registry-node lookup at outputs[index] (list.at + expect Some, PAS-15(8)) and verify_registry_node (has_nft_strict + inline RegistryNode datum key==own_policy, PAS-15(12)/(8)) unspellable. [CAP:OUTPUT-SCAN] [CAP:DATUM-LIST]
- (retired form, superseded w3d3) no_escape custody leg dropped: output scan, payment-credential equality, inline-stake and seizable-shape demands, own_policy token-membership/emptiness checks have no form (PAS-15(6)/(10)/(11)/(12)). [CAP:OUTPUT-SCAN] [CAP:MINT]
- (retired form, superseded w3d3) RefInput proof leg dropped: reference_inputs lookup and the delegate-or-local-custody or-structure (PAS-15(8)/(11)) unspellable. [CAP:REF-INPUT]
- (retired form, superseded w3d3) Delegation leg dropped: coordination-UTxO find by params NFT, unconstr_fields datum decode, find_transfer/find_tp redeemer recursion, transfer_scope_covers TokenExists{node_idx} walk (PAS-15(6)/(7)/(8)) unspellable. [CAP:OUTPUT-SCAN] [CAP:LOOPS]
- (retired form, superseded w3d3) Four validator parameters (programmable_logic_base, registry_node_cs, minting_logic_cred, params_policy) recorded, not relocated or instantiated — no credential or policy-id literal fabricated (PAS-21(3); CU-048 precedent).
- (retired form, superseded w3d3) Constructor payloads index:Int dropped (PAS-15(3)); both constructors kept as dead branches in source declaration order so wire positions RefInput=0/OutputIndex=1 survive (PAS-18).
- (retired form, superseded w3d3) Net acceptance relation vs the source, on the artifact's re-spelled redeemer ABI: strictly stronger on every path — both proof modes carry an unsatisfiable SignedBy(nobody) require (56-zero placeholder const, PAS-21(3); CU-063 precedent) and fail closed (PAS-19(b)); a bare accept would let anyone mint with no registry proof, custody, or withdrawal invocation. [CAP:MINT]
- (retired form, superseded w3d3) Modules imported by the pinned file but outside the pinned source-path (assets, registry_node, types, utils, programmable_logic/params) are off-surface; sibling snapshot files cited for ABI facts only (types.ak:115-118, params.ak:9,131,138).
- (retired form, superseded w3d3) FC04 one-shot guards MintsExactlyOne/AuthoritySpent deliberately not reused — the source mints/burns arbitrary quantities of own_policy tokens under both proof modes (CU-084 precedent); no mint-quantity constraint fabricated.
- (retired form, superseded w3d3) Parse gate not run (lane law forbids running parsers; controller verifies) — reported as not run, not passed.

- (retired form, superseded w3d3) Lane uncertainties for the reviewer: Parse gate not run — the ask forbids running parsers/compilers; the shell-2+type-declaration+case composition rests on attested precedents (FC04 clause order, CU-048 declaration slot, FC05/CU-005 dispatch punctuation), not a parse. The redeemer wire order is taken from lib/types.ak:115-118 in the same pinned snapshot because the pinned source-path file shows only match-arm order; if the corpus registry intended match-arm order as ABI, the two positions swap — declaration order is the Aiken wire fact and PAS-18's rule, so I encoded it. Sibling-language artifacts (.abas/.clog/.karda) appeared in the unit directory from parallel lanes; I did not read or reconcile them — per-unit consistency is controller-owned (PAS-20). Review is queued; I never self-accept.
- (retired form, superseded w3d3) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 2-arm constr dispatch. Verdict battery pairs-3.json CU-052 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 13 contexts.

## adabasic

- Wave 3d-3 open-world re-expression. 100-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 24 accept/accept, 76 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR IssuanceMint MINTING`) through the shared Cardano_ir lowering. The four parameters (`ProgrammableLogicBase AS Data`, `RegistryNodeCs AS ByteString`, `MintingLogicCred AS Data`, `ParamsPolicy AS ByteString`) are bound from the `--params` sidecar. The retired v0.1.0 closed-world spelling refused with [ABAS-E2103] at CU-052-cip-113-programmable-tokens-core.abas:20:15 (expected end of line, found 'AS'). The checked-in program is the open-world re-expression.
- Minting purpose only (issuance_mint.ak:138-140). The redeemer is RefInput Constr 0 [index] or OutputIndex Constr 1 [index]. Some withdrawal key must equal `MintingLogicCred` (issuance_mint.ak:45-51). The indexed output or reference input must hold the strict registry NFT and an inline RegistryNode whose key is the own policy (issuance_mint.ak:178-198).
- OutputIndex always runs custody. RefInput skips custody only when the first strict `(paramsPolicy, "ProtocolParams")` reference input's delegate covers (issuance_mint.ak:222-265): field 2's Withdraw redeemer has TokenExists(index), or, only when that missed, field 3's third-party redeemer names the same index. An absent withdrawal redeemer is not a cover. A present redeemer of the wrong shape traps.
- Custody (issuance_mint.ak:157-176) walks every output. A programmable-logic-base output needs Some(Inline stake), no datum hash and no reference script (the whole output is decoded as address, value, datum, reference script). Every other output holds no token of the own policy. Byte-identical outputs both count.
- Disclosed differences: none (0 rows). A Constr longer than its type is not in the battery. The custody scan decodes the whole address of every output.

## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): no entry stated, nothing exported (recorded gap stands, CU-201/KRD-17 posture); net acceptance relation: the artifact admits nothing — strictly stronger (reject-all by absence of an entry) than the source, which admits a mint when its conditions hold; re-derivation against the landed boundary is open, not pursued in this lane.
- Four source validator parameters (programmable_logic_base, registry_node_cs, minting_logic_cred, params_policy, source lines 22-37) have no locked home (no identity literals per KRD-12; no entry/datum module to relocate into per KRD-19(3)) — recorded as contract comments, not symbols or placeholder literals.
- minting_logic_invoked (withdrawals scan for minting_logic_cred, lines 45-51) not expressed — needs the withdrawals TxInfo view (KRD-15(6)).
- no_escape custody rule (lines 58-60, 157-176) not expressed — needs outputs traversal, address/credential, and value-token views (KRD-15(5)); carries the inline-stake-credential and seizable-shape requirements.
- OutputIndex/RefInput redeemer dispatch (lines 87-126) not expressed — in-policy constructor dispatch is pre-lock only (KRD-15(4)) and positional list.at with expect-Some is unattested; both arms live inside the unstated minting endpoint.
- verify_registry_node (lines 178-198) not expressed — needs NFT-value inspection (has_nft_strict), inline-datum extraction, and RegistryNode datum decode.
- delegate_covers_own_registry_node with find_transfer_redeemer/find_tp_redeemer/third_party_covers_own_registry_node (lines 222-329) not expressed — needs the reference-inputs view, ScriptPurpose construction/matching, redeemer-map lookup, and raw constructor-field access.
- transfer_scope_covers expressed with a recorded deviation: proofs arrive as the node indices of their TokenExists entries instead of RegistryProof values (constructor construction/comparison unattested); exact for the source's equality because a non-TokenExists proof never equals TokenExists(idx) (source lines 343-350).
- Final composition minting_logic_invoked AND valid_minting (lines 128-135) kept as contract comment, not code.
- Syntax check not run: the ask prohibits running builds/parsers/compilers; per the style-guide verification note the base-commit route rejects the locked surface (A6 accepted-pending-route) — controller verifies at the integration gate.

Lane uncertainties for the reviewer: I kept the one expressible kernel (transferScopeCovers) as code per KRD-17 rung (a) and the accepted CU-084 precedent (validateMintMinimal); a reviewer may prefer the pure CU-201 all-contract form — dropping the lambda would not change the acceptance relation (still no-export). list.any is spelled as the threshold-count idiom (CU-084's accepted shape: +/ over a scalar=vector mask); membership (ownRegistryNodeIdx in proofNodeIndices) is the equally sanctioned alternative. The syntax route was not run — the ask prohibits running the compiler/parser; per the style-guide verification note the base-commit route rejects the locked surface (A6 accepted-pending-route), and the controller verifies. The .clog file in the unit directory is a sibling lane's artifact, not mine; untouched.

## cardalog

- Minting purpose has no attested head constructor (would-be minting_script/1, CU-005/CU-084 disposition): the entry cannot state its purpose structurally; purpose preserved in header, never swapped to spending_script.
- Whole mint policy inexpressible on the locked surface, so the artifact takes the CLG-17 reject-all posture: no clause selects either redeemer tag; net acceptance relation strictly stronger than the source (source conditionally accepts custody-proven mints; translation accepts nothing).
- Withdrawals scan for minting_logic_invoked (list.any over self.withdrawals, cred == minting_logic_cred, source lines 45-51): no attested withdrawals relation — capability gap.
- Redeemer payload patterns OutputIndex{index}/RefInput{index} (source lines 88, 107): redeemer-pattern clause heads unattested (CLG-15); only the two constructor tags are expressible and are kept as tag facts.
- list.at(outputs|reference_inputs, index) with expect Some (source lines 101-103, 109-112): no indexed context access relation — capability gap.
- verify_registry_node (source lines 178-198): assets.has_nft_strict value check, inline-datum decode, RegistryNode.key == own_policy — no attested relations — capability gap.
- no_escape custody (source lines 157-176): per-output payment-credential equality, own_policy token emptiness (dict.is_empty(assets.tokens)), inline stake credential requirement, prog_assets.is_seizable_output_shape — no attested relations — capability gap.
- Delegate cover (source lines 222-265): reference-input scan for the params NFT 'ProtocolParams' coordination UTxO (params.ak:9), unconstr_fields datum decode of fields 2/3, tx.redeemers lookup by Withdraw credential (find_transfer_redeemer/find_tp_redeemer, source lines 288-329), transfer_scope_covers TokenExists{node_idx == index} (source lines 343-350), third_party registry_node_idx == index (source lines 273-283) — no attested relations — capability gap.
- Four validator parameters (programmable_logic_base, registry_node_cs, minting_logic_cred, params_policy) have no locked-surface construct or call site: documented as deployment-fixed values with no fabricated hex literals (CLG-19.3).
- No datum/redeemer schema module imported (CU-084 precedent — no clause consumes one) and no traversal_bound declared (unused bounds are located errors, LD-D2/CLG-13).
- Locked-form artifact is accepted-pending-route (A6): today's check route rejects the locked surface (HARNESS.md baseline); the controller owns verification — no compiler/parser was run per the ask.
- No semantic-equivalence claim is made: the translation carries the expressible subset (entry declaration + redeemer tag ladder) only; every custody/delegation decision of the source is recorded as a gap, never silently dropped.

Lane uncertainties for the reviewer: Aiken constructor tag order for MintingRegistryProof taken from declaration order in lib/types.ak:115-117 (standard Aiken semantics: RefInput=0, OutputIndex=1); the source's when-match lists OutputIndex first, which could mislead a different pinning — if the campaign pins tags otherwise, the two tag facts swap. Whether export_validator with zero clauses is accepted by the future locked route is unverified (today's route cannot check locked forms; pending-route A6 per HARNESS.md baseline). CU-017 precedent keeps tag facts for inexpressible legs; if the controller prefers the no-export posture for whole-policy gaps, the fix is dropping export_validator/1 and the export list. The source has no signer or validity-interval constraint (proof of instance is a withdrawal invocation, not a signature), so the absence of tx_signer/tx_validity relations is faithful, not an omission.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: the whole-body MINTING endpoint (the source's only live arm, redeemer MintingRegistryProof): the purpose-combinator family is spending XOR rewarding (KRD-23; the KRD-15(2) amendment keeps minting/certifying/voting/proposing recorded), so no combinator can state it, and a spendingValidator registration would swap the source's declared purpose and fabricate a required-Just datum the source does not carry (KRD-03).
- Unblocks at: re-derivation under the landed minting boundary (KRD-27 retired the named R3-purposes blocker; the KRD-03 purpose-swap bar and the KRD-12 identity-parameter bar in the terminal bullet still stand).
- Net acceptance relation: the artifact admits no transaction — strictly stronger than the source, which admits a mint when its recorded conditions hold (the artifact's own note).
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture; KRD-22 DON'T). Blocking form (updated): the whole-body MINTING endpoint (the source's only live arm, redeemer MintingRegistryProof): exactly one purpose combinator per artifact holds (KRD-05; KRD-27 sanctions mintingValidator; KRD-15(2) minting half retired), and a spendingValidator registration would swap the source's declared purpose and fabricate a required-Just datum the source does not carry (KRD-03). Unblocks at re-derivation under the landed minting boundary (KRD-27 retired the named R3-purposes blocker; the KRD-03 purpose-swap bar and the KRD-12 identity-parameter bar in this bullet still stand). R4-P2 parameterization finding: the four source validator parameters are identity-valued — registry_node_cs (CurrencySymbol), minting_logic_cred (credential), params_policy (PolicyId) — identity literals are unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), so the KRD-29 channel cannot carry them; the expressible transferScopeCovers kernel takes them as lambda binders (recorded deviation), not declared script parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #4: - RefInput proof leg dropped: reference_inputs lookup and the delegate-or-local-custody or-structure (PAS-15(8)/(11)) unspellable.
- adabasic #5: - RefInput arm (:107-125) gapped: reference-input access plus the delegate-covers-OR-custody disjunction.
- karda #7: - delegate_covers_own_registry_node with find_transfer_redeemer/find_tp_redeemer/third_party_covers_own_registry_node (lines 222-329) not expressed — needs the reference-inputs view, ScriptPurpose construction/matching, redeemer-map lookup, and raw constructor-field access.
- cardalog #8: - Delegate cover (source lines 222-265): reference-input scan for the params NFT 'ProtocolParams' coordination UTxO (params.ak:9), unconstr_fields datum decode of fields 2/3, tx.redeemers lookup by Withdraw credential (find_transfer_redeemer/find_tp_redeemer, source lines 288-329), transfer_scope_covers TokenExists{node_idx == index} (source lines 343-350), third_party registry_node_idx == index (source lines 273-283) — no attested relations — capability gap.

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

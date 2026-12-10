# LIMITATIONS — CU-160-wsc-programmable-token-proof-of-concept

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3f (lane w3f-cu-160-cabol, 2026-12-09): artifact byte-identical (fail-closed behind global/seize script-hash placeholders). Battery extended 2 -> 4 rows, all verified with the approved pluc at default and -O1 (8/8 observed == expect_cabol: 0 accept, 2 reject/reject, 1 gap, 1 purpose). The 2 new wire REJECT rows pin the redeemer dispatch. Class stays RECORDED GAP.

- mkProgrammableLogicGlobal (1283-1389) dropped at the one-boundary purpose law; TransferAct legs — params decode (912-926), input aggregation (374-519), transfer proofs (947-1039), mint proofs (1073-1123), output containment (597-752) — inexpressible, recorded not rendered.
- mkProgrammableSeize (1405-1446) dropped likewise: corresponding-pair walk and one-policy delta law (1555-1689, 1832-1947), issuer withdrawal witness (1441-1443), remaining-output containment all outside the surface.
- Parameters globalCred/seizeCred relocated to WS- VALUE SPACES placeholders (CBL-30(3)); as shipped the artifact accepts nothing (fail-closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — GLOBAL-CRED/SEIZE-CRED as declared leading Data binders with the two authority credentials applied from the sidecar (external parties' credentials are configuration, not owning identity); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Credential equality rendered as Script-tag (Constr 1) pin + 28-byte hash equality; degenerate payment-key-parameter deployments the source accepts are rejected here (stronger).
- Renders the base delegation conjunct only — weaker than the module's end-to-end spend authorization, which additionally requires the delegated stake validator's full invariants (764-766).
- Withdrawal entry's lovelace is bound (WS-W-AMOUNT) but unconsumed, matching the source's key-only read (819); no amount policy exists to render.
- Map iteration order is V3 serialization order (plutus_v3.ml via CU-083); the source's credential-sorted-withdrawal-map cost argument (776-781) is a performance note, not enforced policy.
- Host-side constructors absoluteToRelativeInputIdxs / mkSeizeActRedeemerFrom{Relative,Absolute}InputIdxs (1186-1237) are off-chain witness builders, not on-chain policy; not rendered.
- Exported helper library (value unions 194-319, scan baseline 346-358, phasCSH 840-866, tokens-for-policy 1460-1488, pair containment 1505-1537, delta law 1780-1947) is internals of the dropped validators; not rendered (CU-087 helper treatment).
- Non-positive witnessed index relies on DropList n<=0 = list-unchanged semantics pinned outside the mirror; under that standard reading the clamp (target = max(idx+1, 1)) is exact, including the negative case.

Lane uncertainties for the reviewer: License recorded verbatim "unknown" per the work order — CU-160 is a W7 user-ruling promotion whose corpus license record is empty; disclosed, never invented or upgraded. DropList's n<=0 semantics is attributed to the Plutus builtin specification (Haskell drop mirror); the mirror pins only that pdropList IS DropList (Builtins.hs:50-53, read this session) — no mirror test pins the negative case. Subject choice (base spend over the two rewarding validators) follows the CU-060 one-boundary idiom; cross-language unit consistency is controller-owned (CBL-29). Reviewer queued; no builds, parsers, or compilers run (work-order prohibition, A6 accepted-pending-route) — the controller verifies. Static self-checks I ran: sha256 (matched), sed A1-order, grep tab, awk column audit, structure grep counts (all clean); long provenance lines match accepted shapes (CU-052:12=76, CU-052:6=87, CU-053:5=83). Sibling lanes' .abas/.pascard files sit in the unit dir; this lane wrote only the .cabol.

## pascard
- Lane w3f (FAITHFUL, 2026-12-09): the whole base spend validator mkProgrammableLogicBase (ProgrammableLogicBase.hs:793-821) is rendered. The redeemer tag picks the claimed credential, tag 0 the global validator and tag 1 the seize validator (:818; rows acc-global-at-index-0, acc-seize-at-index-1, rej-redeemer-tag-2, rej-redeemer-tag-large); the first redeemer field indexes the credential-sorted withdrawal map (:819; rows acc-global-at-index-1, acc-seize-at-index-0, acc-redeemer-extra-field, rej-wrong-index-points-elsewhere, rej-index-out-of-range, rej-index-huge, rej-no-withdrawals, rej-redeemer-bare-integer, rej-redeemer-no-fields, rej-redeemer-bytes-index); a negative index follows dropList and witnesses entry 0 (row acc-negative-index-is-first); the witnessed credential must equal the claimed one as Data (:820-821; rows rej-global-claim-seize-witnessed, rej-seize-claim-global-witnessed, rej-witnessed-key-credential-same-hash, rej-unrelated-credential-only, acc-withdrawal-amount-ignored). The datum and the ScriptInfo are never read, so the validator behaves alike under every purpose and with or without a datum (rows acc-purpose-agnostic, acc-no-datum). Proven by the 22-row r37 value battery (9 accepts, 13 rejects; pinned pluc, default and -O1; sidecar r37-batteries/CU-160.params.json).
- Datum encoding disclosure: mkProgrammableLogicBase (ProgrammableLogicBase.hs:793-821) reads no datum, so the raw-integer datum on rows acc-global-at-index-0, acc-global-at-index-1, acc-seize-at-index-1, acc-seize-at-index-0, acc-negative-index-is-first, acc-redeemer-extra-field and acc-withdrawal-amount-ignored is a disclosed stand-in datum the source never decodes.
- Battery refs: r37-batteries/CU-160.json (22 rows: 9 accepts, 13 rejects; runner reports CLAIM-VERIFIED FAITHFUL).
- Parameters: globalCred and seizeCred (PAsData PCredential, :793) ride as typed Data script parameters from r37-batteries/CU-160.params.json (battery instance: script credentials aa*28 and bb*28, fixtures and not source values).
- Disclosed dropped alternatives: the stake validators the base spend delegates to, mkProgrammableLogicGlobal (:1283, the transfer logic with its directory proofs and value algebra) and mkProgrammableSeize (:1405), are not rendered; they have no artifact here. The trace message of the failed condition (:821) is dropped: a failed require aborts silently. The negative-index behaviour (dropList returns the list unchanged for n <= 0) was confirmed on the pinned pluc, which stands in for the ledger builtin.
- superseded: the r27 refusal battery and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-160.json.
- (retired form, superseded w3f) Lane l88 r27 (batch E3, verified centrally):
- (retired form, superseded w3f) RECORDED GAP: Fail-open (both redeemer arms bare-accept; every source reject with no witnessed withdrawal becomes an accept); located refusal, no artifact ships
- (retired form, superseded w3f) SpendViaGlobal honest guard GlobalValidatorInvokedAtWitnessedIndex (witnessed withdrawal entry credential == global validator credential, ProgrammableLogicBase.hs:818-821) plus the seize-arm twin; withdrawal-map access and credential equality are below the locked surface (PAS-15(6)/(10)).
- (retired form, superseded w3f) Battery refs: r27 battery CU-160.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: both bare-accept arms (spend with no witnessed withdrawal)) and CU-160.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3f) Rewarding-purpose legs unrenderable: mkProgrammableLogicGlobal (TransferAct) and mkProgrammableSeize are not rendered - purposes other than spending/minting are unexercised (PAS-15(13)) and one program per file (PAS-01); their policies survive only as header narrative.
- (retired form, superseded w3f) Base-spend delegation condition dropped: withdrawal-entry credential equality at the witnessed index (source :818-821) needs withdrawal-map access, list indexing (PAS-15(6)), Option/partial lookup (PAS-15(8)), Credential equality (nominal ledger type PAS-15(10); only >= evidenced PAS-15(11)) - both redeemer arms accept (documented fail-open, PAS-19(c)).
- (retired form, superseded w3f) Net acceptance relation, on the artifact's re-spelled redeemer ABI: strictly weaker on every path - each source reject (claimed stake validator not invoked at the witnessed withdrawal index) becomes an accept; no compensating strengthening exists.
- (retired form, superseded w3f) Redeemer Integer index payloads dropped (variant payloads, PAS-15(3)); wire positions preserved SpendViaGlobal=0/SpendViaSeize=1 per makeIsDataIndexed (:791, PAS-18).
- (retired form, superseded w3f) Validator parameters globalCred/seizeCred (base) and protocolParamsCS (global/seize) have no surface form (PAS-21(3)); recorded, not relocated or instantiated - no credential or policy-id literal fabricated (A7).
- (retired form, superseded w3f) TransferAct mini-ledger invariants unrenderable (owner witnessing by signature or withdrawal index, pvalueFromCred aggregation, positive/covering directory proofs with state-token authentication, Member/NonMember mint classification, unionValue mint merge, lower-bound output containment): value ops PAS-15(12), datum decode/iteration PAS-15(6)/(8), helpers and recursion PAS-15(7).
- (retired form, superseded w3f) SeizeAct invariants unrenderable (corresponding-output address/datum/reference-script preservation, seized-policy-only signed delta with ada-top-up carve-out and non-contamination check, delta-union-mint containment): same gaps plus rewarding purpose PAS-15(13).
- (retired form, superseded w3f) pisRewardingScript withdraw-zero invocation proof unrenderable on a spending program (script-purpose inspection, PAS-15(10)/(13)).
- (retired form, superseded w3f) Host-side Haskell helpers absoluteToRelativeInputIdxs and mkSeizeActRedeemerFrom{Relative,Absolute}InputIdxs (:1186-1237) are off-chain witness builders, off-surface (A7); recorded, not rendered.
- (retired form, superseded w3f) No datum: mkProgrammableLogicBase takes (globalCred, seizeCred, ctx) only (:793); none declared, none invented; source states no fixed signer set, deadline, amount, or hash literal - none added (A7).
- (retired form, superseded w3f) Performance-only code (unrolled psignedByInline, pcondsAll folding, sorted-merge/union fast paths, benchmark-baseline pisScriptInvokedEntries retained though no validator calls it, :339-358) carries no policy and is not translated.
- (retired form, superseded w3f) Parse gate not run (work order bars parsers/builds); conformance is by construction from the locked fixture, route register, and PAS-17 shells; verification is controller-owned.

(retired form, superseded w3f) Lane uncertainties for the reviewer: Unit is a W7 user-ruling promotion; the corpus license record for this row is empty, so license is recorded verbatim as unknown (nothing invented, upgraded, or omitted). Subject choice: the pinned module exports one spending and two rewarding validators; the artifact renders the namesake base spend (purpose never swapped) - a reviewer could weigh the TransferAct stake validator instead, but no rewarding program is exercisable here (PAS-15(13)). Source-path purity: the pinned file imports Plutarch core and SmartTokens.Types modules outside the pinned path; datum shapes (PDirectorySetNode, PProgrammableLogicGlobalParams) are cited only from destructuring sites inside the pinned file. Parse gate NOT run - the work order bars builds/parsers; conformance is by construction from the sanctioned registers (locked fixture, FC00-FC07 route examples, PAS-17 shells); verification is controller-owned. Source hash check ran and matched (shasum -a 256, verified pre-write).
- (retired form, superseded w3f) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked `as` conversions, constr dispatch in source arm order). Preserved checks: accept-all (zero preserved); 2-arm constr dispatch. Verdict battery pairs-3.json CU-160 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- Wave 3f re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR BaseSpend SPENDING CONTEXT Ctx` for mkProgrammableLogicBase) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling and its recorded refusal are replaced. Result: FAITHFUL, 13 battery rows (3 accept/accept, 10 reject/reject, 0 disclosed; approved pluc, default and -O1 agree).
- Redeemer: BaseSpendRedeemer is SpendViaGlobal Integer = Constr 0 [idx] | SpendViaSeize Integer = Constr 1 [idx] (ProgrammableLogicBase.hs:786-791, dispatched ProgrammableLogicBase.hs:811-819); the datum is never read (ProgrammableLogicBase.hs:793-802). The spend witnesses which stake validator it delegates to and at which withdrawal index; the witnessed entry's credential must equal the claimed arm's credential (ProgrammableLogicBase.hs:818-821). A negative or out-of-range index matches nothing and rejects, as the source's dropList/phead failure does.
- The global and seize validators (ProgrammableLogicBase.hs:1283-1446) are the disclosed dropped alternatives; their mini-ledger value algebra, proof verification and reference index walks are not rendered in this artifact (authoring scope, not a missing capability). Other purposes reject.
- Stated limits, none battery-witnessed: the two stake credentials are deployment-applied PARAMETERs bound at compile time as credential CBOR. Fail-open audit: no battery row where the original rejects and the artifact accepts.

## karda

- Wave 3f (FAITHFUL, 2026-12-09): `PlutusV3.dispatch` with one arm per purpose over the base spending validator mkProgrammableLogicBase (ProgrammableLogicBase.hs:793-821). globalCred and seizeCred are `PlutusV3.param[`data]` (Credential Data) from r36-batteries/CU-160-wsc-programmable-token-proof-of-concept.params.json (ScriptCredential 0x81.. and 0x82.., 28 bytes). The redeemer is BaseSpendRedeemer (Constr 0 [i] | Constr 1 [i], :786-791); the claimed credential is globalCred or seizeCred by tag (a tag outside 0..1 rejects, :811-818); `tx.wdrl.cred @ i` is the witnessed key (:819); the single condition is Data equality (:820-821). An index past the end rejects. A negative index reads entry 0, as the dropList builtin returns the list unchanged for a negative count; the program clamps it to 0. The datum is not read. The source never reads the ScriptInfo, so all six purposes run the same check.
- Stated limit: the redeemer decodes strictly (one Integer field); the source reads only the first field, so a redeemer with extra fields would be accepted by the source and rejected here. No ledger-built BaseSpendRedeemer has that shape, and the battery carries no such row.
- NOT rendered: mkProgrammableLogicGlobal (:1283-1389) and mkProgrammableSeize (:1405-1446). They are separate rewarding validators of the same module (value aggregation, directory proofs, CIP-153 union, seize mini-ledger); the artifact is the base spend only, which is the corpus row's subject (:754).
- Net acceptance relation: 21-row battery, 8 original accepts, 13 original rejects, 21 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL for the base spending validator.
- (retired form, superseded w3f) the earlier no-entry posture (KARD-E2832, no artifact) described the locked surface and is withdrawn; the appendix sections below that record it are historical.

## cardalog

- Wave 3f open-world re-expression (FAITHFUL; was RECORDED-GAP): the base validator mkProgrammableLogicBase (ProgrammableLogicBase.hs:793-821) on all six purposes (the source never inspects ScriptInfo). The claimed credential is globalCred (SpendViaGlobal, Constr 0) or seizeCred (SpendViaSeize, Constr 1), bound as bytes hashes from the sidecar CU-160-wsc-programmable-token-proof-of-concept.params.json (verdict-equivalent to the source's Data equality: a key credential with the same hash does not match a script credential, :820-821). The witnessed credential is the withdrawal key at the redeemer index (:819); a negative index reads entry 0 (dropList), a past-end index errors. The datum is unread. 21-row battery (8 accept / 13 reject / 0 disclosed) passes live at default and -O1 with agreement.
- Scope: the withdraw-zero stake validators mkProgrammableLogicGlobal (:1283-1389) and mkProgrammableSeize (:1405-1446) are separate endpoints of the pinned file and are not rendered. Stated limit: the redeemer decode is strict (one Integer field), where the source reads only the first field and ignores extras.
- Net acceptance relation: equal on the battery classes; no row differs.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a THREE-endpoint module (one datum-blind spending base plus two rewarding withdraw-zero stake validators): KRD-05 still fixes exactly one purpose combinator per artifact (KRD-27 sanctions mintingValidator, governance since KRD-28); the spending base reads no datum in source, so a spendingValidator would fabricate a required-Just datum (KRD-15(3)/KRD-03), and its single policy leg needs the withdrawals view and redeemer-tag dispatch — no honest body exists; fail-open is forbidden on a pure security gate (KRD-17).
- Unblocks at: the withdrawals/mint ledger views + redeemer dispatch + a sanctioned multi-entry form.
- Net acceptance relation: no entry is registered — the artifact authorizes no transaction; strictly stronger than the source, never weaker (the artifact's own note).
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): a THREE-endpoint module (one datum-blind spending base plus two rewarding withdraw-zero stake validators): KRD-05 still fixes exactly one purpose combinator per artifact (KRD-27 sanctions mintingValidator, governance since KRD-28); the spending base reads no datum in source, so a spendingValidator would fabricate a required-Just datum (KRD-03). Unblocks at a sanctioned multi-entry form (no missing R3 purpose blocks this row's spending+rewarding endpoints; the KRD-03 datum bar stands). R4-P2 parameterization finding: the census parameters globalCred, seizeCred (credentials) and protocolParamsCS (CurrencySymbol) are identity-valued — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged); the expressible kernels take them as lambda binders (recorded deviation), not declared script parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- karda #5: - Transfer accounting kept as contract: input aggregation with hybrid phase/builtin accumulation, directory-proof walk, mint/burn union, output containment (374-519, 597-752, 947-1039, 1073-1123, 1327-1366) need input/output/reference-input/mint/value views (KRD-15(5),(6)).
- cardalog #7: - Value aggregation and lower-bound containment over inputs/outputs (:374-519, :597-752) beyond attested count/2, sum/3 (CLG-11); reference-input indexing (:912-926, :1425), mint-field classification (:1073-1123) and pairing/delta walks (:1573-1689) all gapped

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

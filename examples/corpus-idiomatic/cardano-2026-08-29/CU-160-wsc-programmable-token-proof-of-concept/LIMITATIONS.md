# LIMITATIONS — CU-160-wsc-programmable-token-proof-of-concept

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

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

- No entry registered: mkProgrammableLogicGlobal and mkProgrammableSeize are rewarding-purpose; no rewarding combinator exists in the locked surface (KRD-15(2)).
- No spending entry either: the base spend is datum-blind in the source, and the locked combinator's required-Just datum type cannot be honestly declared (KRD-15(3); the CU-115 unfaithful-registration ground).
- Base-spend delegation leg unreachable from [tx;datum]: needs the TxInfo withdrawals view (KRD-15(6)) and redeemer-tag dispatch (KRD-15(4)); rendered as delegationWitnessMatch over relocated operands.
- Redeemer unions BaseSpendRedeemer 0/1 (786-791), ProgrammableLogicGlobalRedeemer TransferAct=0/SeizeAct=1 (1142-1172), MintProof Member=0/NonMember=1 (1133-1140): constructor dispatch boundary-invisible; cross-arm rejections (1388-1389, 1413) recorded, not rendered.
- Transfer accounting kept as contract: input aggregation with hybrid phase/builtin accumulation, directory-proof walk, mint/burn union, output containment (374-519, 597-752, 947-1039, 1073-1123, 1327-1366) need input/output/reference-input/mint/value views (KRD-15(5),(6)).
- Owner witnessing for script-owned inputs (withdrawal-index scan-proof design, 448-472) kept as contract; only the pubkey-owner membership arm is rendered (pubkeyOwnerWitnessed).
- Seize clawback kept as contract: corresponding-pair address/datum/refscript preservation, single-policy signed delta, ada top-up arm (needs empty-byte literal, KRD-12), token-pair containment (1505-1611, 1832-1947).
- Sorted value-merge machinery (ptokenPairsUnionFast 207-245, pcurrencyPairsUnionFast 261-306, pvalueUnionFast 319-324) has no locked counterpart; recorded as cost machinery whose containment semantics fall under the transfer/seize contract items.
- State-token authentication phasCSH/phasCSHOrFalse (840-866): the first-non-Ada extraction is unsanctioned value traversal; its equality is covered only inside kernels whose operands arrive by parameter.
- Validator parameters globalCred, seizeCred (793) and protocolParamsCS (1283, 1405) remain named contract parameters: no identity-literal spelling (KRD-12), no datum module on the no-export path (KRD-19(3)).
- Host-side redeemer constructors absoluteToRelativeInputIdxs and mkSeizeAct* (1186-1237) need scalar subtraction (the CU-105 arithmetic record); kept as contract, not rendered.
- pisScriptInvokedEntries (346-358) is dead in the source (line 339: retained benchmark scan baseline) — no policy content, not translated.
- Prose example block of corresponding/remaining outputs (1691-1757) is spec, not policy — not translated (CU-083 docstring precedent).
- Sibling-file facts cited off-surface: ProgrammableLogicGlobalParams fields (Types/ProtocolParams.hs:61-66); no constrType datum module declared since no entry exists.
- Net acceptance relation: no entry — accepts nothing, rejects nothing on-chain; strictly stronger than the source, never weaker; kernels are contract records, not entries.
- Route check not run: the work order forbids running the compiler/parser; locked-form artifact accepted-pending-route per A6, controller verifies at the integration gate.

Lane uncertainties for the reviewer: License recorded exactly as given (unknown); this W7 row is a user-ruling promotion whose corpus license record is empty — disclosed per the work order's license caveat. Posture: the CU-052/CU-053/CU-115 no-export disposition was taken rather than a CU-114-style fail-closed spending entry because the base spend is datum-blind in the pinned source (no datum type exists to declare; KRD-15(3)) and its only leg needs the withdrawals view plus redeemer-tag dispatch; a reviewer preferring reject-all-with-entry would need an invented datum module. The six kernels are relocated-parameter records conditional on unspellable fetches/dispatches. Route check not run (compiler forbidden by the work order) — accepted-pending-route per A6. Sibling-file facts (Types/ProtocolParams.hs:61-66) cited off-surface per the CU-114/CU-083 convention.

## cardalog

- Redeemer payload (BaseSpendRedeemer's claimed withdrawal-index Integer, :786-791) has no attested locked spelling (CLG-15 redeemer-pattern row); only the frozen tag facts SpendViaGlobal=0/SpendViaSeize=1 are kept
- TxInfo withdrawals field (:810) has no attested cardalog relation; no surrogate substituted (the CU-084/CU-083 sweep record)
- Positional list indexing (pdropList + phead, :819) has no Horn spelling
- Claimed/witnessed credential equality (:818-821) has no surface vocabulary; globalCred/seizeCred/protocolParamsCS are unrelocatable deployment parameters with no expressible call site; no hex literal fabricated (CLG-10/CLG-19.3)
- Reject-all posture (CLG-17): export_validator declared, tag facts kept, NO clause selects either; net acceptance strictly stronger than source — accepts nothing where the source conditionally accepts a delegation-witnessed spend; not deployable in the source's place
- Both rewarding validators (mkProgrammableLogicGlobal :1283-1389, mkProgrammableSeize :1405-1446) unrendered: no rewarding purpose constructor (would-be withdraw_script/1, CU-085/CU-083 record); their full policies carried by header prose, disclosed not dropped (A2)
- Value aggregation and lower-bound containment over inputs/outputs (:374-519, :597-752) beyond attested count/2, sum/3 (CLG-11); reference-input indexing (:912-926, :1425), mint-field classification (:1073-1123) and pairing/delta walks (:1573-1689) all gapped
- No datum module imported (rendered endpoint reads no script datum; CU-052/CU-084 posture); no traversal_bound declared (no clause enumerates signatories; unused bounds are located errors, LD-D2/CLG-13)
- Source validator's two credential parameters map onto the one ground V3 context argument of export_validator/1 (nominal arity change, LD-D1; CU-083 note)
- Accepted-pending-route per A6: locked-form artifact not run through any check route (interlock forbids builds/parsers in this lane; the controller verifies)
- License recorded verbatim as 'unknown' per the row's empty record (user-ruling W7 promotion) — never invented, upgraded, or omitted

Lane uncertainties for the reviewer: License: the corpus record is empty (W7 user-ruling promotion); recorded verbatim as 'unknown' per the ask's caveat and disclosed in the header — never invented or upgraded. Purpose token spelled 'spending/rewarding (…)' to match the sibling .abas artifact in the same unit directory; cardalog precedent CU-083 used 'spending+withdrawal' — vocabulary differs across units, semantics identical (V3 Rewarding). Posture call: I chose reject-all (CU-017/CU-052 pattern) over CU-083's weaker-boundary head fact because this validator HAS a concrete acceptance relation (witnessed == claimed) and is the security linchpin (:754-782); a senior reviewer may weigh the library-like reading differently. Checks actually run this session: shasum -a 256 on the source (passed, exact match) and grep form checks on my artifact; the cardalog check route was NOT run (interlock: no builds/parsers; controller verifies), so accepted-pending-route per A6 is claimed, not route-verified.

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

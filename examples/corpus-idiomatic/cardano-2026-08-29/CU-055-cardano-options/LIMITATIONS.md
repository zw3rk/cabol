# LIMITATIONS — CU-055-cardano-options

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Subject selection: only options_script (spending) rendered; address_observer_script, active_beacon_script and proposal_beacon_script are recorded in the banner and reject at the boundary decode (one LINKAGE = one ScriptInfo constructor, LD-C3; CU-050 convention).
- Beacon-name derivation (sha2_256, core.ak 127-167) and contract-id hashing (core.ak 196-203) live in the companion disciplines; not rendered.
- Redeemers-map equality checks (dict.get(redeemers, Mint(policy)), lines 99-108/135-143/169-184; script_executed_with_redeemer utils.ak 126-141) inexpressible — no redeemers-map introspection (CBL-25).
- Staking-credential approval (utils.ak 60-77) inexpressible: credential lives on the spent input's address (tx.find_input, lines 52/160/200); no input traversal or address/credential introspection, so even the pubkey-signatories branch has no nameable key for VALIDATE SIGNATURE.
- Withdrawals scans (utils.ak 75; observer_script_executed utils.ak 145-150) inexpressible — (Credential, Int) entries, no typed scan or lookup (CU-052 precedent).
- value.tokens emptiness gates (lines 69-79, 177-184) inexpressible — no value-map introspection.
- All five redeemer arms fail closed behind their datum-shape expects (CBL-28(b)); reject-all posture (CU-052 shape): net acceptance relation strictly stronger than the source, including the source's automatic approval for addresses without a staking credential (utils.ak 67-69).
- No ACCEPT path by policy — CBL-07's accept-last satisfied vacuously; stated in banner (CU-052 convention).
- desired_terms_index, new_address, deposit_increase bind state the destructuring shape only; their consumers sit in companion disciplines that are not rendered.
- Companion validator parameters proxy_hash/options_script_hash/active_beacon_id not declared (CBL-30(3)); no fabricated placeholders — the rendered validator takes none.
- All datum fields bind opaque USAGE DATA (CU-048 failing-leg convention); expiration/contract_deposit/offer_quantity typed decodes unused because no policy leg survives.
- Parser/build not run (lane scope forbids it; controller verifies) — locked forms expected rejected by today's pre-lock route per A6.

Lane uncertainties for the reviewer: Subject selection: the row pins one file containing four validators; I rendered the spending validator and recorded the companions (CU-050 one-boundary convention). If the controller intended a different validator as row subject, the boundary needs re-derivation. The 'purpose: spending+rewarding+certifying+minting' token extends the prior vocabulary (only spending/minting/none used before) because the file genuinely carries rewarding and certifying endpoints (address_observer registration RegisterAddressObserverScript, 241-247; proposal_beacon registration RegisterProposalScript, 645-651) — banner explains them. Constructor tags assume Aiken declaration order (Aiken standard; same assumption recorded by CU-052). No parser/build was run — forbidden by this lane's scope; locked tagged-LINKAGE forms are expected to be rejected by the pre-lock route (A6 caveat, CBL-09). Controller owns verification.


## pascard
- Lane l88 r27 (batch C4, verified centrally):
- RECORDED GAP: this unit ships no artifact. All five options arms accept unconditionally: each accepts source-rejected transactions missing beacon co-execution (CU-055.prefail.json logs three mismatches). Datum-variant checks and beacon redeemer bindings are inexpressible.
- Honest guard: per-arm require(OptionsProposalBeaconValid / OptionsPurchaseBeaconValid / OptionsExecuteBeaconValid / OptionsExpiryBeaconValid / AddressObserverPresent (ctx.TxInfo)), naming the beacon-script co-execution each arm demands (cardano-options.ak:61-219).
- Measured refusal: proposed-CU-055.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 156:15; no artifact is written. See CU-055.verification.md for commands, exits and the runner logs.
- Batteries: CU-055.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-055.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- Row subject: only options_script (spending) rendered; active_beacon_script (minting), proposal_beacon_script (minting/staking), address_observer_script (staking/Publish) are disclosed dropped subjects (I-6 one-artifact law; PAS-01; PAS-15(13)).
- All five redeemer branches are recorded fail-open accepts; net acceptance relation vs source options_script: strictly weaker on every path (stated in header, PAS-19).
- Writer-approval leg (spent input's staking credential must approve; utils.ak:60-77) inexpressible: no input scan/lookup, no Address/StakeCredential form, no withdrawals vocabulary, SignedBy binds datum/const only [CAP:INPUT-ENUM] (PAS-15(6)/(8)/(10), PAS-08).
- Beacon cross-check legs (redeemer-map dict.get by other scripts' Mint purposes :107/:142; script_executed_with_redeemer/observer_script_executed) inexpressible: PAS-11 forbids invented accessors, PAS-13 bounds redeemer predicates to own redeemer.
- Tokens-present conditional guards (:69-79, :177-184) inexpressible: value-membership scans (PAS-15(12), PAS-11). [CAP:VALUE-SUM] [CAP:MINT]
- Datum-variant re-derivation (ProposalDatum vs ActiveDatum, :56-59 etc.) inexpressible: data variants with payloads are PAS-15(3). [CAP:DATUM-NESTED]
- No datum record declared: OptionsDatum's shared fields 0/1 are PolicyId-typed (no field type, PAS-15(10)); flattening would fabricate a shape neither variant has; Int fields (offer_quantity, contract_deposit, expiration) policy-inert, recorded in header only.
- Redeemer payloads dropped (desired_terms_index: Int; new_address: Address + deposit_increase: Int): PAS-15(3); constructors kept bare in source order (PAS-18).
- Sibling validator parameters (proxy_hash, options_script_hash, address_observer_script_hash, active_beacon_id) recorded, not relocated or instantiated — no hash/policy-id literal fabricated (PAS-21(3), CU-048 precedent).
- Trace/error strings dropped ('Writer did not approve', 'UTxO is not a Proposal/Active UTxO'): no reject channel on this surface (PAS-07).
- Helper modules (proposal_validation, purchase_execute_or_close_expired_validation, address_update_validation, utils, data/core, data/datums, data/redeemers) are off the pinned source-path; cited for ABI facts only (redeemers.ak:4-48, datums.ak:12-76, utils.ak:60-77,126-150), not translated.
- Parse gate not run by this lane (lane law: no parsers/builds — controller verifies); artifact is PAS-17 shell 2 route-register shape.

Lane uncertainties for the reviewer: Row-subject selection is the main judgment call: the pinned path holds four validators spanning spending/minting/staking; I rendered options_script (the hub whose hash the other three take as parameter, the file's namesake, the only validator with in-file approval policy) and disclosed the rest per the CU-051 dual-purpose precedent; a reviewer could prefer the active-beacon mint subject (W3 token precedent) — controller reconciles per unit (PAS-20 consistency). The parse gate was NOT run by this lane (ask forbids parsers/builds); shell 2 is a route-register shape expected to parse, controller verifies. Helper modules off the pinned path were read for ABI facts/citations only, never translated.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all); 5-arm constr dispatch. Verdict battery pairs-3.json CU-055 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 14 contexts.
## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 142 (`DIM OptionsInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the spent-input-lookup, redeemers-map and withdrawals-proof projection per the line-1 comment.
- Only the spending endpoint renders: address_observer_script (REWARDING/CERTIFYING), active_beacon_script (MINTING), proposal_beacon_script (MINTING/REWARDING/CERTIFYING) have no sanctioned boundary (ABA-20); carried in header, never re-headed as spending.
- Recorded gap (ABA-22 rung b): no spending arm is expressible; the unit ships nothing, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it (the source accepts properly composed, writer-approved spends).
- Writer-approval leg (staking_credential_approves, utils.ak:60-77) inexpressible: approving credential comes from the spent input's own address, not a datum field, so no address-derived Ctx.Signers membership is spellable (plain membership spells per probe ABA-20-keyhash-eq.abas); the source's no-staking-credential -> trivially-approve arm is subsumed by reject-all.
- Redeemers-map inspection (Purchase/Execute/CloseExpired beacon-execution entries) has no locked projection (ABA-08).
- Withdrawals-dict inspection (observer_script_executed; script-credential approval arm) has no locked projection (ABA-08).
- Value token inspection (value.tokens beacon gating in CloseOrUpdateProposal/CloseExpiredContract) inexpressible (ABA-08).
- OptionsDatum variant discrimination (ProposalDatum | ActiveDatum per arm, else error) has no rendered arm: SELECT CASE REDEEMER spells (probe ABA-08-redeemer-key-view.abas) but the discrimination here is on datum, which decodes whole-sum at the DIM; per-variant datum arms stay unrendered, so only the typed whole-sum decode renders.
- Boolean conjunction of the two legs per arm (and{...}) has no locked operator (ABA-20).
- Redeemer record payloads (desired_terms_index, new_address, deposit_increase) unreadable beyond bare SELECT CASE tags (ABA-20); matches this file's own dispatch, which ignores them — they matter only inside the delegated modules.
- Delegated lib modules (proposal_validation, purchase_execute_or_close_expired_validation, address_update_validation, utils, data/{core,datums,redeemers}) sit outside the pinned source path; their bodies (sha2_256 beacon-name schemes, expiration enforcement, destination checks) are not translated in this unit.
- USES OptionsDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema products resolve at this base.
- CASE ELSE arm added for explicit totality; unreachable in the source's total five-variant match (CU-047 convention).
- No time-fence leg rendered and ABA-21 not applied: this file's own logic has no time comparison; expiration checks live in the delegated modules (out of unit).
- Parse route not run (prohibited for this lane): verification is the controller's; artifact is accepted-pending-route per A5/A6 protocol.

Lane uncertainties for the reviewer: 1) purpose: header is the first artifact to need rewarding/certifying; spelled per the house six-purpose vocabulary, mapping the source's loose 'staking script' prose (both WithdrawFrom and Publish arms) onto REWARDING/CERTIFYING — mapping disclosed in the header. 2) For the three non-spending validators I followed CU-050/CU-051 (header-only disclosure) over CU-095-style reject-all spending stubs, because the source has a genuine spending endpoint and stubs would be purpose-swapped validators; the alternative is noted here for the controller. 3) Delegated lib modules (proposal_validation, purchase_execute_or_close_expired_validation, address_update_validation, utils, data/*) are outside the pinned source path; I rendered only this file's logic and described helpers at call-site granularity from reading them — their full bodies are separate corpus scope. 4) Parse route not run: the ask prohibits running any parser/build; the controller owns verification.

## karda

- Only the spending endpoint (options_script) renders; address_observer_script (certifying/rewarding), active_beacon_script (minting) and proposal_beacon_script (minting/rewarding/certifying) have no locked statement (KRD-15(2)) and are carried as contract-not-code in the header.
- Five-arm OptionsRedeemer dispatch is inexpressible (no redeemer reaches a locked policy, KRD-15(4)); the artifact is redeemer-blind.
- Per-arm datum-variant discrimination (ProposalDatum vs ActiveDatum @-errors, :56-59/:93-97/:129-133/:163-167/:204-207) is inexpressible; only the required-Just sum decode is kept.
- Writer-approval legs (utils.staking_credential_approves, utils.ak:60-77) dropped: the approving credential is read from the spent input's address via find_input (:52/:160/:200), needing input-address, extra-signatories and withdrawals views; no signatory surrogate written (would state a rule the source lacks).
- Redeemers-map equality checks (:104-108, :139-143, :177-183 and the gated :71-78) dropped: no redeemers-map or ScriptPurpose-construction view (KRD-15(6)).
- Beacon-presence gates on the spent value (:69, :177) dropped: no per-input token-inspection view (KRD-15(5)).
- Address-update observer check (:218-221, utils.ak:145-150) dropped: no withdrawals view (KRD-15(6)).
- Deliberate posture deviation: fail-closed reject-all (KRD-17(b)); net acceptance relation strictly stronger than the source — the artifact rejects every spend, including spends the source would admit.
- Datum module OptionsDatumV1 is the campaign stand-in; the source's two-variant sum has no single-tag constrType spelling and the policy reads no datum field (CU-040/CU-050 precedent).
- Source validator parameters (proxy_hash, options_script_hash, address_observer_script_hash, active_beacon_id) stay documentation-only: all belong to the unrendered validators, no KRD-19(3) relocation target and no identity-literal spelling exists (KRD-12). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's subjects are identity-valued (policy ids / key hashes / credentials / script hashes) and remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged — identity arrives only from the script context). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Delegated lib modules (utils, data/datums, data/redeemers, proposal_validation, purchase_execute_or_close_expired_validation, address_update_validation) sit outside the pinned source path; described at call-site granularity, not translated.
- trace_if_false/error @-message facilities have no locked equivalent; obligations are carried as header/lambda comments instead.

Lane uncertainties for the reviewer: Syntax route not run: the ask forbids builds/parsers/compilers and the controller verifies; per the style guide's verification note the base-commit route still rejects the locked surface (reproduced diagnostic recorded there, 2026-09-22), so the artifact is accepted-pending-route per A6, forms taken verbatim from the locked fixture and CU-050 (W3). Helper semantics (utils.ak) and datum/redeemer shapes (datums.ak, redeemers.ak) were pinned by reading the lib snapshot at the same commit — outside the pinned source path, cited at call-site granularity with their own line numbers. The three unrendered validators' delegated bodies (purchase_execute_or_close_expired_validation, proposal_validation, address_update_validation) were not read; their obligations are recorded only at call-site granularity from the pinned file's own calls and comments.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. writer-approval, beacon and redeemers-map legs are inexpressible on the locked surface, so the pre-gap form rejected every source-shaped input including the beacon-paired PurchaseContract the source accepts (value-proven: r34 battery CU-055-cardano-options.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no redeemers-map, value or withdrawals views); converted to the located KARD-E2905 refusal (PurchaseBeaconRedeemerPairPresent[tx;datum]), no artifact ships. Battery CU-055-cardano-options.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-055-cardano-options.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- All five options_script legs are wholly inexpressible -> whole-policy reject-all (CLG-17 rung b); net acceptance strictly stronger than source, disclosed in header.
- Writer-approval leg (utils.staking_credential_approves, utils.ak:60-77): credential read from spent input's address (find_input :52) — no input-read relation; disjunction and None->True arm have no surface form.
- Cross-script redeemer-map lookups (dict.get by Mint(policy) :104-108/:139-143; script_executed_with_redeemer utils.ak:126-141): no transaction-level purpose relation on the locked surface.
- Tokens-present guards (value.tokens + dict.to_list :69-79, :177-184): no value-algebra relation.
- observer_script_executed withdrawals probe (utils.ak:145-150): no withdrawal vocabulary (TxInfo field 6 unexposed).
- Datum-variant re-derivation over two-variant OptionsDatum (datums.ak:12-76): no data-variant schema form; datum module not imported (would be dead, CU-104/CU-010 precedent).
- Redeemer payloads (desired_terms_index, new_address, deposit_increase) unreadable — redeemer-pattern clause heads unattested (CLG-15).
- Sibling validators address_observer_script/active_beacon_script/proposal_beacon_script are disclosed dropped subjects; their parameters (proxy_hash, options_script_hash, address_observer_script_hash, active_beacon_id) recorded, not relocated, no literals fabricated (CLG-19.3).
- LD-D3 directive forms (:- predicate/argument/determinism) are authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- trace_if_false/error strings dropped — ordinary clause failure is the rejection path; no message channel on this surface.
- Pre-lock tx_redeemer_constr/1 tag-dispatch idiom NOT used (no clause selects tags); artifact is accepted-pending-route per A6 — check route not run by this lane (prohibited; controller verifies).

Lane uncertainties for the reviewer: Redeemer Constr indices 0-4 assume Aiken's declaration-order constructor numbering, the same mapping the PasCard sibling pinned; no compiler was run to confirm (lane is prohibited; controller verifies the route — accepted-pending-route per A6). The purpose header value spending/minting/staking mirrors the PasCard sibling for unit consistency; if the controller prefers subject-only 'spending', it is a one-token edit. Tag-fact retention under whole-policy reject-all follows CU-052/CU-047; CU-010/CU-108 chose no tag facts — both postures are accepted precedent, a reviewer may prefer the minimal one. The three sibling validators' tag ladders (ProposalBeaconsRedeemer, ActiveBeaconsRedeemer, AddressObserverRedeemer) are not spelled since those subjects are dropped; the PasCard sibling likewise rendered only options_script.

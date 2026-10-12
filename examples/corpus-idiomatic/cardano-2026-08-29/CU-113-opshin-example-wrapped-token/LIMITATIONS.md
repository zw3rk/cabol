# LIMITATIONS — CU-113-opshin-example-wrapped-token

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Spending purpose subject dropped (one LINKAGE = one ScriptInfo tag, LD-C3; CBL-29/CU-020 idiom): a spending invocation rejects at the boundary decode — total (reject-all) on the spending subject; spend-side legs 78-82/24-30/33-39 recorded in the banner, not restated
- Census probes key on the script payment credential; source matches the full address Address(ScriptCredential(own_pid), NoStakingCredential()) — outputs/inputs at the same script credential but carrying a staking credential count here and not in the source (fail-open corner)
- Inline-datum assertion (54-56) inexpressible — fail-open, not enforced at all (review round 1, F-1/F-2): the source's expected datum SomeOutputDatum(b"") carries the RAW empty bytestring as its payload (api_v3.py:249 Datum = BuiltinData; :272-277 SomeOutputDatum CONSTR_ID 2 wraps it), not a Constr; every shipped datum probe (read-*-datum-field-*, transform.ml:3626-3634) asserts the inline wrapper (tag 2) then unconstructs the PAYLOAD to index a field (transform_v3_helpers.ml:4644-4657), so on b"" it evaluation-errors — the round-1 probe leg rejected every correct wrap (fail closed on the source's main flow) while a wrong Constr payload with an empty first field passed. No shipped spelling reads an inline datum's raw bytes (CBL-25); leg removed per CBL-26/CBL-28(a); the source's every-output assertion is absent here
- Unresolved policy-id/name placeholders are not runtime-guarded (only the factor is): with both unresolved the censuses read 0/0, the expected mint is 0, and any mint of a differently-named asset passes the invariant (fail-open until deployment fills all three placeholders; review round 1, O-1)
- Zero-factor deployment guard added: WS-WRAPPING-FACTOR = 0 (unresolved placeholder) rejects; a source compiled with factor 0 would accept any tx with minted == 0 — fail-closed posture (CBL-28(b)), a strengthening only in that degenerate corner
- Compile-time parameters token_policy_id/token_name/wrapping_factor (60-66) relocate to WS VALUE SPACES/0 deployment placeholders (CBL-30(3)); datum relocation impossible (source forces script-output datum to b"", 54-56); exact bytes/integer must be supplied at deployment — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the three as declared leading Data binders with exact bytes/integer applied from the sidecar (datum relocation impossible here — the source forces an empty script-output datum); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Dead source dataclass Empty (wrapped_token.py:5-8) is never referenced by the validator; not carried — no policy effect (review round 1, O-2; matches the cardalog section's record)
- Diagnostic print()s (93-95) dropped — non-policy logging
- Net acceptance relation (CBL-28, banner; corrected review round 1, F-2): on the minting subject exact for same-credential no-staking censuses, weaker on the staking-credential corner and on the inline-datum enforcement, which is absent here (accepts some txs the source rejects), stronger on the zero-factor corner; total reject-all on the spending subject
- Parse not run (interlock I-6): controller owns compilation; locked forms expected accepted-pending-route (style guide A6); header lines 6/12 exceed 72 cols exactly as the sibling artifacts' verbatim provenance tokens (CU-112 pilot-accepted; CU-020/CU-107 same-wave cells whose acceptance is controller-owned)

Lane uncertainties for the reviewer: Parse not run — interlock I-6 reserves compilation for the controller; locked forms are accepted-pending-route by design (style guide A6 caveat). CURRENT-POLICY-ID binding from the locked MINTING-INFO TAG 0 group follows the reviewed CU-020 banner claim; the pre-lock preamble binds it under SCRIPT-PURPOSE (transform.ml:4823-4841 working tree), but the locked route remains unverified here. cons-bytestring operand order (byte, bytestring) inferred from transform.ml:3561 (PConsByteString) and UPLC ConsByteString; not executed. Probe argument orders (hash, policy, name) read at transform.ml:1503-1505, 2676-2688, 3196-3199. The round-1 WS-FIRST-DATUM uncertainty (PIC X RETURNING truncation) is moot — the datum probe leg was removed in round 1 (F-1). opshin --force-three-params redeemer-position semantics not re-derived; the redeemer is unconstrained on-chain and in the artifact.


## pascard

- Minting leg of the dual-purpose validator (:74-77, own_pid = purpose.policy_id) dropped - one program per file / one purpose clause (PAS-01, PAS-17); alternative disclosed per PAS-20, spending chosen per the source's documented `opshin build spending` (:66)
- Central invariant (all_locked - all_unlocked) * wrapping_factor == all_minted (:96-98) untranslatable - collection iteration (PAS-15(6)), Value/mint lookups (:11-21, :46-57, :92; PAS-15(12)), arithmetic and byte concat (PAS-15(11)); body is bare accept, documented fail-open (PAS-19(c)); net acceptance relation vs source: weaker
- Output inline-datum assertion txo.datum == SomeOutputDatum(b"") (:54-56) untranslatable (PAS-15(8) Option/Some; no output-datum access form)
- own_policy_id ScriptCredential check and own_address construction (:33-43) untranslatable (no credential/Address forms; PAS-15(10)); pubkey-credential addresses now accepted where the source raises
- Parameters token_policy_id/token_name/wrapping_factor unconsumed - the invariant they feed is inexpressible so no datum field or const could consume them; nothing fabricated per PAS-21(3)
- FC04 mint guards MintsExactlyOne/AuthoritySpent deliberately not reused - would fabricate quantity/reference constraints the source never states (CU-104 reasoning)
- print diagnostics and assert message strings (:93-95, :56, :84, :98, name-error path :29/:38) dropped - no reject channel (PAS-07), no I/O (PAS-15(14))
- Parse gate not run by this lane (controller verifies); shell mirrors accepted route-register shell-4 forms (CU-084:48-54, CU-104:57-63, CU-201:31-39)

Lane uncertainties for the reviewer: Two judgment calls for the controller/reviewer: (1) which leg of the dual-purpose source to render - I chose spending because the source's own build command is `opshin build spending` (:66) and the spending leg owns the address whose credential hash is the policy id (:33-39); the minting leg is disclosed as the dropped alternative (PAS-20) and per-unit cross-language reconciliation is controller-owned. (2) Parse gate not run: lanes are barred from running parsers/builds (controller verifies); the shell is the exact accepted shell-4 form, so route-register parse is expected but unverified here.

## adabasic

- Minting purpose arm inexpressible: only SPENDING CONTEXT sanctioned (ABA-20/LD-A3); no MINTING boundary written.
- Runtime purpose dispatch (Minting/Spending/else assert, wrapped_token.py:73-84) inexpressible: no purpose value or dispatch form on locked surface.
- own_policy_id/own_address (payment-credential -> policy id; Address(ScriptCredential(pid), NoStakingCredential)) inexpressible: no credential/address projection or construction.
- own_spent_utxo out_ref resolution (wrapped_token.py:24-30) inexpressible: no TxOutRef field access or equality.
- Input/output iteration and per-address token sums (all_tokens_unlocked/locked, wrapped_token.py:11-21,46-57) inexpressible: no loop (ABA-13), no tx input/output access (ABA-08), no value map lookup.
- Output inline-datum assertion datum == SomeOutputDatum(b"") (wrapped_token.py:54-56) inexpressible: no output datum access.
- Mint read mint[own_pid]["w"+token_name] (wrapped_token.py:92) inexpressible: no mint-value access, no bytestring concatenation.
- Invariant (all_locked - all_unlocked) * wrapping_factor == all_minted (wrapped_token.py:96-98) inexpressible: no integer arithmetic or quantity equality predicate.
- Three compile-time parameters not relocated into a datum (ABA-24(3)): no in-file type declaration, no schema module; binding them would not make the policy expressible.
- Whole-policy gap -> reject-all posture (ABA-22): artifact accepts nothing, a strict subset of the source's accepted set (fail-closed/stronger); not deployable as the source's spending-validator substitute.
- Source debug print() trace statements dropped: no on-chain policy effect.
- Parse route not run: forbidden by this lane's ask (no parsers/compilers); verification is controller-owned.

Lane uncertainties for the reviewer: 1) Purpose header value: source is dual-purpose (handles Minting and Spending; built via 'opshin build spending' at wrapped_token.py:66), so I wrote 'spending/minting (dual-purpose; built as spending)' rather than picking one arm — sibling precedent (CU-108 'minting', CU-112 'spending') only had single-purpose sources. 2) The parse route was NOT run: the ask forbids running parsers/compilers; conformance rests on fixture/authority forms only (controller verifies per A5/A6). 3) The pattern's nearest siblings CU-108/CU-104 are themselves reviewer:queued — the reject-all recording pattern has wave-consensus but no senior ACCEPT yet; if review diverges from it, this artifact should be revised in step.

## karda

- Minting arm (source 74-77) untranslatable: no minting combinator in the locked extension list (KRD-15(2)); dual-purpose deployment kept as stated contract only.
- Own policy/address derivation (own_policy_id 33-39, own_address 42-43) untranslatable: no credential inspection or address-construction views (KRD-15(5)).
- Input lookup by out_ref (own_spent_utxo 24-30) untranslatable as policy logic: no input traversal view; its product (own_addr) is unreachable even though the combinator nominally owns spent-output resolution.
- Output/input token counting (11-21, 46-52) untranslatable: no input/output traversal or keyed value-lookup views (KRD-15(5)).
- Inline empty-datum enforcement on script outputs (53-56) untranslatable: no output-datum view (KRD-15(5)).
- Mint lookup tx.mint[own_pid]["w"+token_name] (92) untranslatable: no mint view (KRD-15(6)) and no attested byte-concatenation form.
- The invariant (locked - unlocked) * wrapping_factor == minted (96-98) untranslatable: depends on the counting and mint legs; kept as stated contract with both mint and burn directions.
- Compile-time parameters (token_policy_id, token_name, wrapping_factor) have no locked construct; KRD-19(3) datum relocation declined as policy-changing; they remain named parameters (no instance/trust-model change taken).
- No datum module declared: the combinator's required-Just datum type is not declarable without inventing a byte-string field type (KRD-15(3)); therefore no spendingValidator application and no export.
- Net acceptance relation: registers no entry - accepts nothing, strictly stronger than the source, which admits exactly the invariant-satisfying dual-purpose transactions.
- Source comment's --force-three-params is stale at the pinned commit (flag absent; opshin requires exactly one on-chain parameter, opshin/__main__.py:217-236,394-399) - recorded, no translation impact.

Lane uncertainties for the reviewer: Posture judgment: chose no-export over reject-all because a spendingValidator application needs a declarable required-Just datum type and none exists here without invention (no attested PlutusV3 byte-string field type; KRD-19(3) parameters-as-datum relocation declined as policy-changing - it would unbind the parameters baked into the one script shared by both deployments). A reviewer could instead favor a reject-all export over an invented minimal datum type; flagged for senior review. The dune exec karda -- check route was NOT run: the lane forbids running parsers/compilers; the artifact is comment-only and route verification is the controller's A6 gate (the base-commit route rejects the locked surface regardless, per the style guide's verification note). The source comment's --force-three-params flag does not exist at the pinned commit; I state opshin's actual rule (exactly one on-chain parameter, the three parameters applied as compile-time applications, opshin/__main__.py:217-236,394-399).

## cardalog

- Minting-purpose branch (source wrapped_token.py:74-77, 42-43): minting_script/1 head constructor unattested on the locked surface - no clause accepts any minting context (CLG-17(b) fail-closed; CU-104/CU-108/CU-095/CU-052 disposition).
- own_spent_utxo input selection (source:24-30, 80): no attested relation reads tx inputs (CU-026 repo-wide census) - gapped, fail-closed.
- own_policy_id/own_address credential-to-address derivation (source:33-43, 81-82): addresses/credentials unexposed by any locked relation (CU-018/CU-050 recorded sweeps) - gapped, fail-closed.
- all_locked outputs walk with per-(policy_id,token_name) token quantities (source:46-52): no locked relation exposes output token quantities; pre-lock tx_output/2 is pkh-payee+lovelace only (FC05 dispatch.clog:22; CU-205 disclosed semantics) - gapped, fail-closed.
- Per-output inline empty-bytes datum assert (source:54-56): output datums unexposed - gapped, fail-closed.
- all_unlocked inputs walk (source:11-21): inputs unexposed - gapped, fail-closed.
- Mint-field read of b"w"+token_name under own_pid (source:92): tx mint field unexposed (CU-084/CU-050) and byte concatenation has no surface construct (CU-108 name-derivation gap) - gapped, fail-closed.
- Wrapping equation (all_locked-all_unlocked)*wrapping_factor == all_minted (source:96-98): operands are the gapped aggregates and subtraction/multiplication arithmetic construction is unattested (CU-025/CU-026/CU-205 wave census) - gapped, fail-closed.
- Whole-policy posture CLG-17(b) reject-all: export_validator with no clause; net acceptance relation strictly stronger than the source - nothing accepted where the source conditionally accepts either purpose (including its degenerate all-zero accept).
- Compile-time parameters token_policy_id/token_name/wrapping_factor (source:60-67) relocate to deployment configuration; no hex literals fabricated (CLG-19.3; CU-019/CU-095/CU-104 disposition).
- Trace prints (source:93-95) dropped - instrumentation with no acceptance effect (CU-204/CU-205 treatment).
- Unused Empty datum class (source:5-8) not carried; no datum module imported - the entry reads no spent datum (the inline-datum assert lives on outputs).
- Spending-vs-Minting own_addr staking-credential asymmetry (real spent-utxo address vs derived NoStakingCredential address) recorded, not translated - both derivations gapped; no effect under reject-all.
- No check/compile was run from this lane (prohibited by the ask); locked-form artifact accepted-pending-route per A6 - the controller verifies the route.

Lane uncertainties for the reviewer: Two judgment calls for the senior review: (1) posture - whole-policy reject-all (CU-104/CU-108/CU-026 style) over CU-084's fail-open spending shell, because the only expressible conjunct (the spending purpose gate alone) accepts exactly the unverified unlocks and unbacked mints the wrapping equation prevents, which CLG-17(b) reserves accept-nothing for; the minting leg additionally has no head form at all. (2) purpose header value minting+spending per the CU-084/CU-050 convention, though a clause-less exported entry cannot itself distinguish purposes. Also: under Spending the source's own_addr carries the spent utxo's real staking credential while under Minting it is derived with NoStakingCredential - both derivations are gapped, so the distinction has no translation effect under reject-all. No check/compile route was run from this lane (prohibited by the ask); A6 accepted-pending-route applies.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (unchanged): dual-purpose (minting+spending) endpoint logic — purpose discrimination beyond spending, own-policy-hash and own-address derivation, input/output traversal by out_ref and address, the tx mint view, inline-datum inspection, byte concatenation, and datum-less spending (unattested, KRD-15(3)) are all unsanctioned; a spendingValidator composition would swap the purpose (KRD-03). Unblocks at R3 purposes + the R4 traversal/mint/bytes classes. R4-P2 parameterization finding (this row is the karda exemplar of 'channel landed, consuming body still owed'): the three source compile-time parameters are opshin apply_parameters currying — exactly the instantiation home KRD-29 serves; wrapping_factor IS integer-valued and declarable (`params:` + deployment sidecar), but no expressible body consumes it — the MINT-INVARIANT equation (all_locked - all_unlocked) * wrapping_factor == all_minted needs the mint view, byte concatenation and the two traversal counts; token_policy_id (PolicyId) is identity (KRD-12/SUB-PARAM-1: unsanctioned in source AND sidecar) and token_name (ByteArray) is non-integer Data (unconsumable through the unIData channel). Declaring the parameter block without a consuming body would be documentation-only surface — the KRD-19(3) gap class this wave exists to close — so none was written.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

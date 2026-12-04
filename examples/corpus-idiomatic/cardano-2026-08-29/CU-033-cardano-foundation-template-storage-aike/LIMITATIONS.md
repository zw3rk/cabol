# LIMITATIONS — CU-033-cardano-foundation-template-storage-aike

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source else(_) arm ("Invalid purpose for storage validator", storage.ak:15-17) is not expressible as a separate branch: the locked surface has no multi-purpose dispatch (ABA-20 row 1); behavior is preserved — non-spend invocations reject at the SPENDING CONTEXT boundary (ABA-07) — but the distinct else-arm message is dropped.
- Source datum type Option<RegistryDatum> and `use storage/types.{RegistryDatum}` are not rendered: no USES schema module for RegistryDatum exists and the locked surface has no Option spelling (ABA-20); since the source discards the datum (_datum), no decode is emitted — no behavioral effect.
- Net acceptance relation vs the source (ABA-22 statement): identical — the acceptance set is empty for spending on both sides, and no non-spend invocation can accept on either side.
- Parse route not run by this lane (work order forbids parsers/builds; controller verifies) — reported as not run, not passed.

Lane uncertainties for the reviewer: Names `FamilyStorageRegistry`/`Storage` are this lane's PascalCase renderings per ABA-17; LD-A3 says the validator name has no ABI effect, but the reviewer may prefer other phrasing. The parse route (`dune exec adabasic -- parse`) was NOT run by this lane — the work order forbids parsers/builds and the controller verifies; the artifact uses only fixture/authority forms, but since the campaign-base route rejects even the locked fixture (style guide, Parse route note), acceptance should follow the A5/A6 accepted-pending-route protocol. Reviewer left `queued` — never self-accepted.

## cabol

- else(_) reason literal 'Invalid purpose for storage validator' has no cabol carrier: non-spending purposes reject via the LINKAGE TAG 1 decode (compiler diagnostic); rejection behavior preserved, distinct message not.
- Datum envelope Option<RegistryDatum> is not decoded (opaque USAGE DATA slot); source never reads it and every path fails, so the net acceptance relation is neither weaker nor stronger - both source and artifact reject every invocation.
- RegistryDatum fields (snapshot_id, snapshot_type, commitment_hash, published_at; storage/types.ak:21-26) are banner-documented only; no locked cabol form exists for variable-length ByteArray or the Daily|Monthly enum without fabricating constraints.
- No ACCEPT path exists - faithful to the source's unconditional fail (reject-all by design), not a posture compromise.
- TxInfo kept opaque because the source types _tx: Data; no FC01-style deep decode of validity/signatories - mirrors source opacity rather than the FC01 profile.
- Reason literal wrapped across two lines to keep the sentence within Area B (cols 12-72, LD-C1); the literal token itself is verbatim and unsplit.

Lane uncertainties for the reviewer: The wrapped reason literal (REJECT BECAUSE on one line, the whole literal token on the next) uses the locked surface's precedented statement-wrapping (LOCK:48-51), but no canonical example places the literal itself on its own continuation line; the grammar rule `REJECT [BECAUSE <literal>]` (grammar spec :155) reads as allowing it. Opaque named children under a TAG 1 group are precedented by LOCK's opaque REDEEMER but not at level 03 under SPENDING-INFO. Parse was NOT run (lane forbidden; controller verifies); locked forms are expected to be rejected by the pre-lock route per A6. The unit directory already holds .abas/.clog/.karda/.pascard siblings from parallel lanes - untouched.

## cardalog

- Aiken fail diagnostics ('Storage UTxOs are immutable and cannot be spent' storage.ak:12, 'Invalid purpose for storage validator' storage.ak:16) have no representation on the locked surface; rejection is message-less clause failure - presentation-only deviation, policy unchanged.
- Zero-clause exported entry (storage/1): the locked surface has no fail/false goal, so the designed always-reject policy is spelled as an exported entry with no clause (CU-025 precedent); net acceptance identical to source - neither weaker nor stronger.
- storage_datum_v1 is a named locked-surface import, not a resolvable product at the base commit - artifact is accepted-pending-route (A6); today's dune check route speaks the pre-lock surface and was not run (lane-forbidden, controller verifies).
- Paired minting policy mint.ak referenced by the source header comment (storage.ak:1-3) is outside this unit's pinned path and is not translated here.
- RegistryDatum's concrete shape lives in storage/types.ak, not pinned for this unit; no datum schema fields are fabricated - the datum module import carries no head pattern.
- No traversal_bound/2 declared: tx_signer/2 is never called in the source; an unused bound would be a located error (LD-D2).

Lane uncertainties for the reviewer: Datum module name storage_datum_v1 follows the <contract>_datum_v1 convention of accepted siblings (CU-017 escrow_datum_v1, CU-025 payment_splitter_datum_v1); no product registry exists to confirm it. Whether an unused use_module/1 is flagged by the future checker is unresolved - LD-D2 names only unused bounds as located errors; CU-025 (W1 accepted) kept the import under identical conditions. The zero-clause exported entry is precedented by CU-025 but no such artifact has yet passed senior review (reviewer tokens still queued); here net acceptance is identical to the source, not merely stronger, so CLG-17 is cited as fidelity, not fallback. Route check not run: dune builds are forbidden for this lane; the controller verifies (A6 accepted-pending-route applies).

## karda

- else-arm `fail @"Invalid purpose for storage validator"` (every non-spending purpose fails) has no counterpart: no non-spending combinator is sanctioned (KRD-15(2)); the artifact registers only the spending entry, so non-spending behavior is unstated rather than an explicit failure.
- Required-Just datum boundary (KRD-15(3)): source takes Option<RegistryDatum> so a datum-less spend reaches its handler and fails with the storage message; here a datum-less spend aborts at the combinator boundary ('Expected Just') — a rejection either way, message differs.
- Source fail messages are not spellable as rejection text on the locked surface (bare-0b posture carries no message); preserved verbatim in header comments only.
- RegistryDatum's field shape (snapshot_id: ByteArray, snapshot_type: Daily|Monthly, commitment_hash: ByteArray, published_at: Int; lib/storage/types.ak:21-26) is not restated in-artifact; datum-module contents are library-side per locked-fixture/sibling convention.
- Net acceptance relation vs source: on spending neither weaker nor stronger (both accept nothing); on non-spending purposes the source fails explicitly while this artifact states no entry.
- Syntax route not run (forbidden for this lane; base-commit route also rejects the locked surface per the style-guide verification note) — accepted-pending-route per A6; hash and text checks were run this session.

Lane uncertainties for the reviewer: 1) Constant-Boolean policy: the bare-`0b` fail-closed lambda is the wave's reviewed idiom (CU-017/CU-019/CU-025/CU-026/CU-030) but appears in no locked fixture (KRD-15(8) asks review to confirm constant-result policies); reviewer should confirm the spelling. 2) Datum-module name `RegistryDatumV1` follows the sibling convention (EscrowDatumV1, FactoryDatumV1) though the source module is `storage/types`; module contents are library-side, not restated in-artifact (fixture/sibling practice) — a reviewer may prefer `StorageTypesV1` to mirror the source path. 3) Rejection-message fidelity: the fail-closed posture cannot carry the source's fail strings on-chain; they live in comments only. 4) How the integration route treats a policy ignoring both parameters is unverified until the controller's gate.

## pascard

- Spend arm's hard-coded fail (storage.ak:11-12) has no direct spelling — no reject/fail statement on this surface (PAS-15(4)); rendered as PAS-19(b) fail-closed via an unsatisfiable SignedBy guard.
- The 56-zero PaymentKeyHash const is a fail-closed device, not a source value (PAS-21.3 disclosure); its unsatisfiability rests on the ledger fact that the all-zero key can never hold a verified witness — recorded for senior-review posture confirmation. R4-P2 sharpening (2026-10-13): the PAS-26 channel (typed PaymentKeyHash parameter through the SignedBy leg, SUB-PARAM-1 sidecar value) now spells deployment substitution for exactly this shape (battery rows reject-spend-owner-signed, reject-spend-unsigned, reject-spend-attacker-signed all reject) — but here the placeholder's unsatisfiability IS the rendered policy (the source's spend arm is a hard fail; bullet above), so a substituted value would change the acceptance relation the row records, and the accept-nothing relation is preservable only by the sidecar carrying a never-witnessed key (the all-zero value itself). The frozen artifact keeps the fail-closed const; the posture stands as history.
- Source else(_) fail for non-spend purposes (storage.ak:15-17) unmapped: a single-purpose spending program never runs at other purposes on this surface; the header purpose token is the purpose pinning.
- Datum parameter _datum: Option<RegistryDatum> binds no schema — the source discards it and RegistryDatum lives outside this unit (storage/types); no datum record declared.
- Redeemer, output-ref and tx parameters (_redeemer, _output_ref, _tx: Data) are discarded by the source with no policy reading them; unmapped here.
- Source design comments (storage.ak:1-4, 9-10) carried as header narrative, not executable policy.
- Net acceptance relation: on the spending purpose identical to the source (both accept nothing; battery rows reject-spend-owner-signed, reject-spend-unsigned, reject-spend-attacker-signed);
- Parse gate not run (lane law L-4; the ask forbids running parsers/builds) — controller verifies; artifact is shell-2 route-register form expected to parse.

Lane uncertainties for the reviewer: The fail-closed device is judgment, not evidence-copied: no locked artifact has spelled an unsatisfiable guard before, so I built it from sanctioned forms (PAS-21.3 56-zero placeholder + evidenced SignedBy) plus the ledger fact that no valid transaction can carry a verified witness for the all-zero key (ed25519 verification against the zero point fails, so phase-1 rejects any tx carrying such a witness). PAS-19 gives review the posture; it may prefer a different spelling or the CU-005 WITHDRAW-style posture — I did not take that rung because (c) is restricted to no-op-ish-accept sources. Parse gate not run (L-4; ask forbids parsers); shell 2 is the accepted CU-019 shape, expected to parse. purpose: spending matches the sibling abas artifact. Const name 'unspendable' is my PAS-14 lowercase choice; controller may rename for cross-language consistency.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(unspendable zero-key const). Verdict battery pairs-2.json CU-033-cardano-foundation-template-storage-aike agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=3 accepts=0/0 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-033-cardano-foundation-template-storage-aike_battery.py.
- Disclosure: import-drop rewrite; source accepts nothing on any purpose; artifact matches exactly; no honored accept exists by source semantics

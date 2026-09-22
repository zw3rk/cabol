# LIMITATIONS — CU-201-nft-mint

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Minting purpose unexpressible: only SPENDING CONTEXT is sanctioned (ABA-20/LD-A3); artifact carries one fail-closed spending-boundary validator as a record - it is not a deployable mint policy and MINTING CONTEXT was deliberately not invented
- Minted-value check (tx.minted == exactly 1 of asset class (current policy hash, empty token name), nft.hl:17-23) unenforceable: no minted-value access, no current-policy-hash projection, no Value/AssetClass construction or equality
- Authority-UTxO check (some input.output_id == TxOutputId::new(TxId::new(#abc123), 0), nft.hl:7-10,24-27) unenforceable: no transaction-input access or iteration (ABA-08/ABA-13), no TxId/TxOutputId spelling
- ByteArray literal #abc123 (nft.hl:7) has no locked-surface spelling; constant/key-hash literal spellings are an open decision (FAM-2/ABA-16)
- Boolean && of the two conditions (nft.hl:23-27) unattested on locked surface (ABA-20); ABA-10 two-REQUIRE idiom moot because each condition is separately inexpressible
- Redeemer enum {Init} (nft.hl:3-5) ignored by main: in-file type declarations are pre-lock only and the policy has no redeemer branch to translate, so no SELECT CASE was written
- Trace labels "NFT1: "/"NFT2: " (nft.hl:23,25) are diagnostics with no policy effect and have no locked-surface spelling; dropped without semantic change
- Parse not run (lane law L-4: lanes run no builds); controller must run `dune exec adabasic -- parse` and record A5/A6 accepted-pending-route evidence

Lane uncertainties for the reviewer: Reviewer should confirm one decision: for a pure minting source the artifact necessarily declares the sanctioned SPENDING CONTEXT boundary the source does not have. I treated that as the ABA-20-recorded purpose gap (a validator-less record is ungrammatical per validator_decl+, dossier 08:124) and marked the validator in-source as a fail-closed record, not a rewrite or deployable policy. Header keys follow the ask's exact lowercase tokens (consistent with CU-019/CU-084) rather than ABA-02 display case. Parse route NOT run (L-4 forbids lane builds; controller owns A5/A6); every form used is fixture/authority-sanctioned, so the expected route outcome is the standard accepted-pending-route diagnostic at campaign base 2c2700dcc. Source sha256 verified by my own shasum run: match.

## cabol

- Locked-surface artifact (tagged LINKAGE, MAP-OF in LINKAGE, CALL probe, x""): expected to be rejected by today's pre-lock route per style-guide A6 (LOCK itself fails parse, Unknown keyword '0' at 10:36) — record accepted-pending-route; parser not run by this lane (L-4).
- Current-route purpose wiring: identification.script_purpose comes only from SCRIPT-PURPOSE (parser.mly:164-166, default Spending; MINTING-POLICY-OF does not set it), so until the locked route derives purpose from MINTING-INFO TAG 0 the pre-lock route would treat this artifact as Spending — recorded per A6, not appeased by adding SCRIPT-PURPOSE (LD-C3 forbids it on tagged linkage).
- INSPECT TX-INPUT target resolution is pending-route: with_iter_list resolves only FIELD-INDEX subordinates and otherwise falls back to lookup_var (transform_v3_helpers.ml:492-500); LD-C3 bans FIELD-INDEX inside ordered tagged groups, so no locked-surface workaround exists.
- Helios .trace("NFT1: ") / .trace("NFT2: ") diagnostics intentionally dropped — they annotate the two comparisons and have no policy effect; both comparisons are preserved as REJECT-guarded checks with distinct reasons.
- TN = "" is written as the x"" zero-length bytestring literal operand rather than a PIC X item, which would space-pad to a single 0x20 byte and compare unequal to the empty token name.
- Redeemer kept opaque (02 REDEEMER USAGE DATA): the source's main ignores the redeemer (`_`), so no Init-tag check exists in the source to translate — faithful, not a simplification.
- value-of-mint-asset spelling is substrate-documented but unexercised by the FC canonical set and prior campaign artifacts — flagged for the senior reviewer per the CBL-14 flag-before-use convention.

Lane uncertainties for the reviewer: Five points merit senior-review attention. (1) CALL "value-of-mint-asset" is in the substrate's documented spelling table (transform.ml:3568) and FC05 uses the sibling tx-valid-from probe (FC05:70), but no FC canonical example or prior campaign artifact exercises this exact spelling. (2) USAGE DATA OCCURS DYNAMIC on TX-INPUT combines LOCK's sanctioned opaque-USAGE and OCCURS-DYNAMIC forms (LOCK:20-22); the combination itself is unexercised. (3) PERFORM-VARYING-IN-MAP loop variables are left undeclared, exactly as in the reviewed-accepted CU-084:92. (4) MINTING-INFO TAG 0 with one USAGE DATA child mirrors LOCK's SPENDING-INFO arity pattern applied to MintingScript = Constr 0 [CurrencySymbol] (Phase 8 line 72; transform.ml:4810-4830). (5) I ran no parser or build (lane law L-4: controller verifies), so no parse diagnostic was reproduced by this lane; the artifact is expected to follow the accepted-pending-route convention.

## cardalog

- Minting-purpose head narrowing unexpressible: locked schema attests only spending_script/2 (family_vesting_claim.clog:14); a would-be minting_script/1 is CLG-15 gap — ScriptInfo left as checked named ignore _ScriptInfo, so the head matches any purpose (strictly wider than source's minting-only gate); purpose never swapped to spending (A2).
- Minted-value equality tx.minted == Value((own policy hash, ""), 1) unexpressible: no locked relation exposes TxInfo field 4 or Value/AssetClass construction and equality (CLG-15); constants (empty token name, quantity 1, own policy hash) preserved in header documentation only.
- Input-membership check tx.inputs.any(i => i.output_id == TX_ID#0) unexpressible: no locked relation exposes TxInfo field 0 or TxOutputId equality; pre-lock FC04 residual fact authority_spent/2 (FC04 port.clog:3) has no locked counterpart; no dead fact fabricated (CLG-10/CLG-15); constants TX_ID=#abc123 (3-byte literal), TX_IDX=0 preserved in header.
- Artifact is accepted-pending-route per A6: the locked surface itself fails today's pre-lock check route (HARNESS.md:74 baseline, exit 1 CLOG-LC2-E-PARSE); per lane law L-4 and the ask, no compiler/parser/build was run by this lane — verification is controller-owned.
- No traversal_bound declared: the clause enumerates no signatories, and unused bounds are located errors (LD-D2, CLG-13) — matches the source, which reads no signers.

Lane uncertainties for the reviewer: Three points for the senior reviewer: (1) `_ScriptInfo` as a named ignore at the purpose position is grounded in CU-084's `_Datum` option-position ignore and LD-D1's named-ignore rule, but no locked fixture demonstrates an ignore at the ScriptInfo position itself — if the reviewer rejects it, the only fallback is a bare `_`. (2) If a future locked schema adds `minting_script/1`, the head should pin minting purpose; flagged for the controller. (3) Helios Value `==` is exact equality (nothing else minted/burned); the gap record holds under either reading since no relation exists either way. Module/entry names (`cu201_nft_mint`, `nft_mint/1`) are free per CLG-03/CLG-14. No compile/check was run by lane law L-4; the controller verifies.

## karda

- No minting combinator exists on the locked Karda surface (KRD-15 item 2; frozen extension list, PHASE8 authority lines 1267-1269) — the source's minting policy cannot be stated as an entry; nothing is compiled or exported.
- spendingValidator/exportValidator deliberately not fabricated: that would swap the source's purpose from minting to spending (ask's purpose-preservation law; CU-084 precedent, CU-084-transaction-level-minting.karda:26-31).
- NFT1 conjunct (nft.hl:17-23: minted value equals exactly one (own policy, "") token) kept as contract comment — tx.minted, the current-policy hash, and Value/AssetClass construction+equality are all unsanctioned (KRD-15 items 5-6).
- NFT2 conjunct (nft.hl:24-27: some input's output_id equals the fixed TxOutputId) kept as contract comment — no tx.inputs view or per-input output-id access is sanctioned, and the `any` reduction is unattested on the locked surface; no weaker membership surrogate was written (CU-019 law: a surrogate states a rule the source does not make).
- Byte-array literal #abc123 and empty token name "" have no frozen locked spelling (KRD-15 item 1; PHASE8 authority lines 190-192, 1280-1281) — the one-shot authority reference cannot be named in code; TX_IDX=0 is the only constant with an attested literal form and is stated in the contract prose rather than as a dangling binding.
- Redeemer enum Init (nft.hl:3-5) has no locked-surface counterpart for minting purposes; it is omitted faithfully because the source discards it — recorded for completeness, not a behavior deviation.
- .trace("NFT1: ")/.trace("NFT2: ") diagnostics have no locked-surface facility; the two-require-guard mapping with distinct messages (KRD-07) is recorded in the contract but unreachable while the conjuncts themselves are inexpressible.
- Route check not run: `dune exec karda -- check` was not executed (ask forbids running parsers/compilers; the controller verifies) — artifact is accepted-pending-route per A6, to be re-verified at the integration gate.

Lane uncertainties for the reviewer: Three readings I could not machine-verify (executing corpus or Helios is prohibited): (1) helios `value_minted == Value::new(ac,1)` (nft.hl:23) is read as whole-Value equality — nothing else minted under any policy; if helios Value equality were per-asset-class only, the stated NFT1 contract would be slightly stronger than the source. (2) `tx.inputs.any` (nft.hl:24) is read as at-least-one; note the family's FC04 canonical one-shot mint instead requires the authority ref exactly once — I followed the source, not FC04. (3) Disposition: CU-084 precedent (minting-endpoint logic kept unexported) governs here; a reviewer could prefer the CU-019 fail-closed spending-entry shape, but that would swap purpose, which the ask forbids. The route check was not run: the ask forbids parsers/compilers, and the style guide records the base-commit route rejects locked forms anyway (accepted-pending-route, A6).

## pascard

- Token name: source pins the minted token name to the empty string (TN const in AssetClass(mph, TN.encode_utf8())); MintsExactlyOne pins the current policy id, exactly one name, and quantity 1 but accepts any name - the empty-name identity is inexpressible (PAS-15(12) forbids Value construction/comparison; PAS-11 forbids invented mint accessors).
- TxId literal: source pins a 3-byte placeholder TxId #abc123; the route's authority decoder requires exactly 64-hex/32-byte (PASC-P5-E010 path, surface_resolve.ml:673-677), so the verbatim "abc123" literal is expected to raise a check-time length diagnostic - accepted-pending-route material; bytes preserved, not padded or fabricated.
- Redeemer: source declares enum Redeemer { Init } but main binds it to _ and never inspects it; no minting-purpose redeemer access exists in either register (FC04 reads none), so no redeemer type or dispatch is emitted - acceptance is identical for all redeemer values.
- Occurrence semantics: AuthoritySpent requires the pinned TxOutRef among inputs exactly once (residual_sc_fragment.ml:1912) while the source uses .any (>=1) - equivalent on-chain since a valid tx cannot spend one TxOutRef twice; recorded as a benign strengthening.
- Trace diagnostics ("NFT1: ", "NFT2: ") dropped - no pascard trace surface; no acceptance-behavior effect.
- Helios plumbing consts (TX_ID/txId/TX_IDX/outputId and ByteArray/TxId/TxOutputId/AssetClass/Value types) have no separate pascard surface; their values are carried as the two canonical legs' operands.
- Parse gate not run (lane law): parse/check verification is controller-owned; the expected-diagnostic claim is from code reading only.

Lane uncertainties for the reviewer: Program name NftMint derived from the unit slug's semantic part per PAS-14 and reviewed sibling CU-084 precedent (TransactionLevelMinting); the ask pinned no name. `plutus v3` era line included per CU-084 and PAS-03/locked-fixture direction; the Helios source states no era and FC04 omits the line. I did not run the parse/check gate (forbidden for this lane): the expected PASC-P5-E010 diagnostic for the 6-hex TxId is derived from reading surface_resolve.ml:673-677 and 1413-1424 (decode_quoted_txid ~hex_len:64), not from a run; the controller's verification may differ. Helios `#abc123` is read as a hex ByteArray (bytes AB C1 23); a raw-ASCII reading would render differently. The .abas file in the unit directory is the parallel adabasic lane's artifact, not mine.

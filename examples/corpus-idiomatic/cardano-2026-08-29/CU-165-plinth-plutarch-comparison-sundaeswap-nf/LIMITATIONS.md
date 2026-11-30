# LIMITATIONS — CU-165-plinth-plutarch-comparison-sundaeswap-nf

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Cross-policy mint entries unconstrained: the source's outer pelimList (Settings.hs 333-357) rejects any second mint entry; the census counts only under CURRENT-POLICY-ID (no whole-map census on this surface) — net weaker on that half.
- Spending arm dropped (LD-C3 dual-purpose rule): psettingsValidator (294-323) rejects at the boundary decode, realizing the source's else perror (422); its legs are unrendered.
- pmultisigSatisfied (80-129) unrenderable: pfix recursion, no list-length intrinsic (CBL-25), raw interval-bound/inclusive-flag access and withdrawals-map probing are all absent (CBL-16/CBL-25).
- pcheckSettingsAdminUpdate/pcheckTreasuryAdminUpdate (198-225, 231-288) unrendered with the spending side: 9-12-field whole-record equality legs have no surface spelling (CBL-25).
- pvalueWithoutLovelace/pvalueIsZero/own-input lookup (135-184) unrendered: no Value map-entry algebra on this surface.
- Settings output located by address-key probes keyed by WS-OWN-HASH placeholder (CU-007/CU-064 convention): same predicate once filled (script hash = policy id per the source's own coercion, 369); fail-closed while unfilled.
- Inline-datum probe reads field 0: an inline datum with zero fields passes the source's punsafeCoerce (372) but rejects here — the one stronger corner.
- bootUtxo parameter resolves in the SELECT literal, which pins the disclosed all-zero txid + index 0 instantiation stand-in (compile-examples 2026-10-15; the source carries no fixed value — a pure PTxOutRef parameter, Settings.hs 382, 409 — and the TO_BE_FILLED_BY_COMPILER spelling is refused: the slot needs hash#index; same stand-in value as the unit's pascard artifact; deployment re-pins, unfilled it matches no spent input); as shipped every arm rejects (fail-closed).
- Minting arm ignores the redeemer (source 419-421): the REDEEMER linkage position is declared opaque for the encoding only.

- SELECT UTXO-REFERENCE literal line runs past column 72 (64-hex txid on one line; no literal-splitting spelling exists) — recorded against the fixed-column law (CBL-02/LD-C1), CU-129 precedent.
Lane uncertainties for the reviewer: License: BSD-3-Clause is recorded verbatim from the work order per the W7 caveat; I did not read the corpus license registry, so if this row is a user-ruling promotion that fact lives in the controller's records — disclosed here as instructed. The 'SundaeSwap' attribution comes from the corpus row title; the pinned source file names no protocol, so the artifact describes it as the repo's settings validator. Datum/redeemer constructor tags are cross-file pins from sibling SettingsState.hs (same commit; sha256 cfe2642d… verified this session), not from the pinned file. The cabol parser was NOT run (forbidden for this lane; controller verifies; locked forms are expected to reject on the pre-lock route per style-guide A6 — reported as not run, not passed). CU-161's walk cites an apparently undeclared name (TX-REF-INPUTS against a FILLER position); I declared named positions instead and did not inherit that pattern.

## pascard
- Lane l88 r27 (batch E3, verified centrally):
- RECORDED GAP: Fail-open on the mint arm (wrong token name and missing settings-script output become accepts); located refusal, no artifact ships
- Honest guard MintedTokenNameIsSettingsAndPaysSettingsScript (exactly-one 'settings' token under the own policy + paysToSettingsScript, Settings.hs:345-400); no token-name pin or output-scan conjunct exists on the surface. [CAP:MINT] [CAP:OUTPUT-SCAN]
- Battery refs: r27 battery CU-165.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: wrong-token-name and missing-settings-output mints) and CU-165.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Spending entry psettingsValidator (:294-323) not rendered — one program per file (PAS-01) plus the row subject pin the minting entry; whole-validator scope disclosure, not a leg-level silence.
- Continuing-output-at-own-address guard (:299-313) inexpressible — no own-address/first-output accessor [CAP:OUTPUT-SCAN] (gaps 6/8).
- Value-unchanged-except-lovelace guard (:308 via pvalueWithoutLovelace :160-171) inexpressible — Value comparison is gap 12. [CAP:VALUE-SUM]
- noMint guard (:309-310) inexpressible — no mint accessor in a spending validator on this surface [CAP:MINT].
- Datum-held recursive MultisigScript interpreter (Signature/AllOf/AnyOf/AtLeast, SettingsState.hs:27-46) inexpressible — recursive data, list walks, functions are gaps 3/6/7/9; CU-144 analysis bars a datum-held signer set; no key hash fabricated (A7/PAS-21(3)).
- Multisig pmatch validRange Before/After arms (Settings.hs:107-126, validity comparisons against tree-held times) and ScriptWit withdrawal arm (:127-129) stay unmapped — gaps 10/11 and 6.
- Datum-freeze conjuncts (:218-221, :269-278) inexpressible — no output-datum read [CAP:OUTPUT-SCAN] (gap 8).
- Spending redeemer ABI (SettingsAdminUpdate=Constr 0 / TreasuryAdminUpdate=Constr 1, SettingsState.hs:75-84) undeclared — nothing renders it, so no wire-position shift exists; disclosed in header.
- Token name "settings" (:387) not pinnable — no TokenName vocabulary; MintsExactlyOne() is weaker than pmintsExactlyOneToken only in the token-name pin and whole-mint exclusivity — the form pins the own policy (projected from ScriptInfo, src/backend/residual_sc_fragment.ml:1680-1688 at the base pin; CU-201 LIMITATIONS.md:58) and quantity 1; an asset minted under another policy passes the artifact and fails the source (Settings.hs:333-337), and any single token name other than 'settings' at quantity 1 passes the artifact and fails the source (:387). [CAP:MINT]
- paysToSettingsScript conjunct (:397-398, pfindSettingsOutput :360-380) unrenderable — no output-scan/script-credential forms (gaps 6/8); dropped fail-open on that class. [CAP:OUTPUT-SCAN]
- bootUtxo :: PTxOutRef parameter rides the surface params channel (PAS-26) — AuthoritySpent spelled over the CU-137 all-zero 64-hex placeholder + index 0; instantiation template; fail-closed on the placeholder instance (every mint rejects until a deployment substitutes the real reference).
- Net acceptance relation (rendered mint family): neither weaker nor stronger — unpinned token name and missing conjunct 3 weaken; placeholder-pinned boot-reference leg strengthens (rejects all on the placeholder instance).
- Parse gate not run — the work order bars running the parser; controller verifies (PAS-17(2) route-register shell, expected parseable per CU-137/CU-144 precedent).

Lane uncertainties for the reviewer: Row provenance: CC-0165 is a user-promoted row (2026-09-23 'all' promotion; the T-27 fragment-only reviewer's ESCALATE forced the W7 pin of Settings.hs) — license recorded exactly as the ask gives it (BSD-3-Clause); the pinned snapshot carries no LICENSE file (T-27 license-review evidence for this repo), so the value is the catalogue record, not verified against license text. Leg choice: the dual-purpose entry carries authored policy on BOTH legs; the row subject (README 'SundaeSwap NFT — Minting of authorizing NFT', read directly at README.md:15), the ask's category, and the fact that only the mint leg is partially expressible pinned the mint; a reviewer could prefer the spending leg (the module's larger policy) — disclosed in the header, never swapped. Checks run: shasum -a 256 matched the pinned sha; header-token, literal-length and comment-form greps. Parse gate NOT run — the work order bars running the parser; controller verifies (shell 2 is route-parseable per CU-137/CU-144 precedent).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: none (accept-all). Verdict battery pairs-5.json CU-165 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-165-plinth-plutarch-comparison-sundaeswap-nf.abas` with [ABAS-E2279] at line 160 (the `DIM SettingsInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the settings/treasury multisig plus the continuation-output/datum/value envelope per the line-1 header guard, which the DIM line itself names.
- MINTING purpose gap: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm; the whole mint arm — exactly-one 'settings' token mint under the own policy (:329-358, :387), bootUtxo consumption (:389-396), settings-script output with inline datum (:360-380) — is documented, not rendered (intended record, unshipped).
- Spending envelope inexpressible: own-input lookup by reference (:135-150), outputs-head continuation (:174-179, :304), output inline datum (:152-158), address equality, value equality modulo lovelace (:160-171, :308) and empty-mint (:181-184, :309-310) have no context projections or value predicates (ABA-08, ABA-20).
- Both update legs are unshipped REJECT records (ABA-22 rung b record; nothing ships): their unchanged-field conjuncts need the unreachable output datum (ABA-08), and rendering only a signer conjunct would authorize unverified admin rewrites.
- Multisig satisfaction (:80-129) unrenderable: recursion over the datum's MultisigScript sum needs iteration (ABA-13), datum-constructor dispatch beyond bare SELECT CASE REDEEMER (ABA-20), withdrawal access (ABA-08) and the validity upper bound / full interval (ABA-20); only the Signature leg maps to the ABA-15 idiom and its key hash is unobservable inside the sum.
- Script parameter bootUtxo recorded, not relocated (ABA-24(3)): no datum position, no constant-literal spelling (ABA-16, FAM-2); its only consumer sits in the mint-arm gap.
- No USES/DIM: the real PSettingsDatum schema lives in the same-commit sibling module and no schema module resolves at this base (USES decodes spell only for known schemas per probe ABA-03-zero-field-datum.abas); the source's PDNothing error (:418) has no checker to reach it (the file is refused at the DIM, E2279 per ABA-03-bare-datum.abas).
- Net acceptance relation (intended record, unshipped): the minting half is unexercised on this surface (different purpose).

Lane uncertainties for the reviewer: License: BSD-3-Clause is recorded exactly as the ask directs; the pinned Haskell file carries no license header, and this W7 row is a user-ruling promotion whose corpus license record I could not independently verify — disclosed per the ask's caveat. Date pinned to 2026-09-30 per the ask (today is 2026-10-02), matching W7 siblings CU-062/CU-161. Posture: followed the W4-W7 unshipped-record convention (CU-142/CU-150/CU-062/CU-161 — with USES/DIM omitted since every leg is an intended unshipped REJECT record (USES decodes attest for known schemas per ABA-03-zero-field-datum.abas)) over CU-017's DIM-keeping variant; recorded source acceptance is identical either way. Parse route not run — the ask forbids running parsers; verification is controller-owned (A5/A6 accepted-pending-route). Row slug says 'sundaeswap-nf(t)' while the pinned path is the Settings contract; its mint arm mints the one-off 'settings' bootstrap token, which is the row's NFT/minting subject — no source discrepancy found.

## karda

- Minting endpoint registers no entry: a minting combinator is sanctioned in the locked list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); its three conjuncts survive only as kernels/contract records (recorded gap stands) — net relation neither weaker nor stronger (no entry, nothing accepted or rejected); re-derivation against the landed boundary is open, not pursued in this lane.
- Spending policy fails closed (0b, KRD-17(b)): every acceptance leg needs unsanctioned TxInfo views or constructor dispatch — net relation strictly stronger (rejects every spend, accepts nothing).
- Redeemer dispatch (SettingsAdminUpdate/TreasuryAdminUpdate, Settings.hs:316-323) has no carrier (KRD-15(4)).
- MultisigScript tree evaluation (pmultisigSatisfied :80-129, tags 0-6) needs pfix recursion + constructor dispatch — unspellable; only its decision cores are rendered as kernels.
- Before/After arms read RAW validity bounds; only the effective lower-bound view is documented — kernels take resolved operands (raw-bound deviation, CU-164 note; no KRD-16 helper pins arise).
- ScriptWit withdrawals view unsanctioned (KRD-15(6)); credInWithdrawals operands relocated by parameter.
- bootUtxo TxOutRef parameter has no locked destination: datum relocation would be circular (the datum is created by the bootstrap tx) and identity literals are unfrozen (KRD-12/KRD-15(1)) — named parameter only. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- TokenName "settings" byte literal has no frozen spelling (KRD-12); arrives by kernel parameter.
- Exactly-one-entry structure of the mint walk (single currency/token entry, length counting) has no sanctioned intrinsic — recorded, not coded.
- &/ empty-vector behavior unattested while the source's empty AllOf base is True (:49) — recorded, not claimed.
- Output-datum punsafeCoerce casts and POutputDatum constructor inspection are boundary/inspection machinery — not stated on this surface.
- Syntax check not run (prohibited by the ask; base-commit route rejects the locked surface — A6 accepted-pending-route, controller re-verifies at the wave gate).
- SettingsDatumV1 module stand-in: field types beyond fixture-attested PubKeyHash/POSIXTime are the product datum library's implementation contract (CU-164 note).

Lane uncertainties for the reviewer: License recorded exactly as the ask gave it (BSD-3-Clause), never upgraded or invented; W7 user-ruling promotion caveat disclosed — independently corroborated by the pinned repo's plinth-plutarch-paper-code.cabal 'license: BSD-3-Clause' field (same commit e21532661107), though the ask flags several W7 rows' corpus license records as empty/copyleft. The kernel-block-plus-exported-entry arrangement composes the CU-161 kernel convention with the CU-164 export posture; no accepted artifact combines them, so this is disclosed in-artifact for the reviewer to judge. Syntax route not run — prohibited by the ask ('do NOT run builds, parsers, or any compiler — the controller verifies'); per the style-guide verification note the base-commit route rejects the locked surface anyway, so the artifact is accepted-pending-route (A6). SettingsDatumV1 is a datum-module stand-in resolved from the installed module set; non-fixture field types are the implementation contract (CU-164 note). Source sha256 verified by my own shasum run; sibling hashes (SettingsState.hs cfe2642d…, SettingsPlinth.hs 51ddf814…) computed this session.

## cardalog

- Whole-policy CLG-17(b) fail-closed: settings_policy/1 carries no clause; the acceptance set is empty and the net acceptance relation is strictly STRONGER than the source (every source-accepted context rejects; artifact must not be deployed in the source's place).
- Minting purpose head is unattested (would-be minting_script/1: 0 code-position occurrences across 137 campaign .clog artifacts; sweep re-run this session), so minting-purpose contexts take rung (b) like the CU-061 mint legs.
- Own-input outRef scan (Settings.hs:135-150) and first-output selection (174-179) are positional walks with no attested relation — recorded gap, no surrogate substituted.
- Address/credential equality reads (299-305, 363-377) have no attested relation.
- Value-minus-lovelace comparison (160-171, 308) has no asset-level value-content relation (CU-161 value-accounting record).
- Mint-field reads — no-mint zero test (181-184, 309-310) and exactly-one-token shape (329-358) — have no mint relation (CU-084/CU-108 record).
- PMultisigScript tree interpretation (80-129) inexpressible: self-defined recursion over a datum-carried list is a recorded gap (CU-061 signed_within_threshold ruling); AtLeast's count is pre-lock-only (CLG-11).
- PBefore/PAfter interval-bound legs (107-126): no upper-bound relation exists; tx_validity_start/2 yields only the closed lower bound (sweep: 0 validity-end/upper relations).
- PScriptWit withdrawals leg (127-129 over ppairsHasKey 70-78): no withdrawals-field relation (sweep: 0; CU-161 record).
- Unchanged-field equality across input/output datums (219-221, 270-278) needs the output-datum read over the first output (152-158, 307), itself gapped and unattested as a relation.
- Boot-UTxO consumption (389-396) has no input-field relation (CU-108 leg-5 record; pre-lock FC04 authority_spent/2 has no locked counterpart).
- Inline-datum script-output scan (360-380) unattested (gapped by the positional/address/datum gaps).
- bootUtxo parameter and TokenName "settings" not relocated to a datum and no literal fabricated (CLG-19.3/CLG-10) — their consuming checks are recorded gaps, so no consuming call site exists.
- settings_datum_v1 is a stand-in import; datum schema modules are named locked-surface imports but not yet resolvable products at the base commit (CLG-15 last row); no head pattern uses it.
- Only the redeemer tag ladder is retained; no clause selects either tag — a tag-only clause would accept unsigned updates and unverified mints, so it is deliberately omitted.
- Locked-form artifact accepted-pending-route per A6: per the work order this lane ran no builds, parsers, or compilers (route verification is controller-owned).
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:175-180) for the two tag relations are authority-sanctioned supplemental forms no canonical `.clog` uses yet (CLG-12); the `integer` type atom follows the CU-037/CU-061 spelling (pre-lock FC05 dispatch.clog:7 vocabulary) — pending-route with the whole artifact.

Lane uncertainties for the reviewer: License: BSD-3-Clause recorded verbatim as the controller's row pins it; the pinned snapshot carries no LICENSE file (find -maxdepth 2 -iname '*license*': no match), and this is a W7 user-ruling promotion row, so the license rests on the controller's 2026-09-30 ruling, not a repo file — disclosed per the license caveat. The sibling types file SettingsState.hs (same commit, read-only, off-surface citation per CU-055/CU-161 practice) supplied the declaration orders the pinned source file does not define. The dual-purpose token order 'spending+minting' follows this source's dispatch order (CU-061 wrote its own source's order). Census numbers (137 artifacts; 197 spending_script(/0 minting_script( code-position hits) are this lane's greps run 2026-10-02. Reviewer is queued; no senior review has run — never self-accepted.


- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The admin-multisig, unchanged-field, value, no-mint and redeemer legs (Settings.hs:294-323). Value-proven by r31
  battery CU-165-plinth-plutarch-comparison-sundaeswap-nf.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-settings-admin
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Output/ledger traversal and redeemer dispatch cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard SettingsAdminUpdateHolds[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.karda line 334); no artifact
  ships. Battery CU-165-plinth-plutarch-comparison-sundaeswap-nf.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.

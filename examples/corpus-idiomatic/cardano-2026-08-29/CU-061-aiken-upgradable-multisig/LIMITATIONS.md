# LIMITATIONS — CU-061-aiken-upgradable-multisig

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Mint purpose unrendered: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so validate_init (token bootstrap, inline-datum validation, unique blake2b_256(cbor) token name) and validate_end (burn all at -1) have no on-chain rendering here — recorded purpose gap, not a posture choice.
- m-of-n threshold signature rule (signed_within_threshold, utils.ak:56-81) inexpressible: no list count or element access (counting refuses per probe ABA-13-foreach-count.abas); boolean AND/OR spell (probe ABA-20-or-and.abas) but thresholds need counts the surface cannot produce; even a 1-of-m weakening cannot be spelled (datum.signers is a list) — all three spend legs fail closed (CU-144 precedent).
- Continuation-output access (same-credential check, inline-datum equality/datum rewrite) unexposed (outputs refuse per probe ABA-08-ctx-outputs.abas): Ctx.Signers, Ctx.ValidityStart and Ctx.ValidityEnd spell — Sign/Update legs cannot verify state continuity.
- Value/mint/token-quantity inspection (quantity_of, tokens, spending_limit headroom, burn -1) unexposed on the locked surface — Sign's limit, Update's value continuity, Remove's burn unverifiable.
- The script's own policy id (own_policy) has no spelling on this surface (CU-084 precedent). (probe ABA-20-keyhash-eq.abas)
- USES MultisigDatumV1 is a campaign datum-module stand-in (fixture VestingDatumV1 pattern); no schema product resolves at this base — disclosed in artifact schema note.
- Required typed decode mirrors `expect Some(d) = datum_option` but is a moot tightening under reject-all — disclosed in artifact.
- Net acceptance relation (ABA-22): strictly stronger than the source — the artifact rejects every spend; the source accepts qualifying init/end mints and sign/update/remove spends.
- Parse route (dune exec adabasic -- parse) NOT run per the ask's no-parser rule; artifact is accepted-pending-route subject to controller verification.
- Header uses the ask's exact token set (unit-id..reviewer, lowercase) rather than ABA-02's key spellings, per the ask's explicit override; reviewer left `queued` per ABA-24(1).

Lane uncertainties for the reviewer: Parse route not run: the ask forbids running parsers/compilers ('the controller verifies'), so A5/A6 accepted-pending-route confirmation is the controller's. The unit directory already held the sibling PasCard lane's .pascard artifact when I wrote mine; untouched, not mine to reconcile. Fidelity nuances recorded here: (1) Sign leg's in/out token check is 'input holds 1 of the output-derived token name' (validation.ak:91-100), summarized as state-token continuity; (2) Update's ada check assumes the first asset entry is ada (validation.ak:162-170); artifact prose says 'first (assumed ada)'; (3) CASE ELSE arm is unreachable in the source (exhaustive match) and exists for surface totality only — net behavior unchanged.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-061-aiken-upgradable-multisig.abas:82:26 (ledger diagnostic; r29 B4 record).

## cabol

- Mint purpose unrendered: one LINKAGE boundary = one ScriptInfo constructor (LD-C3 TAG 1); minting invocations reject at boundary decode where the source validates Init/End.
- Init token-name derivation blake2b_256(cbor(inputs[input_index].output_reference)) inexpressible: input indexing + computed token name (utils.ak:90-98).
- Init minted-map exactness (exactly [(tkn,1)] under own policy) inexpressible: no mint-value introspection (validation.ak:36-37).
- Init output leg (output at output_index at the script credential, inline datum, token qty 1) inexpressible: no output introspection (validation.ak:25-39).
- validate_multisig_datum (every signer signed, threshold > 0, signers_nr >= threshold) inexpressible: needs list length and a computed membership scan (utils.ak:23-54; CBL-25); applies to Init and Update.
- End burn-all leg (every policy token at amount -1) inexpressible: mint-value introspection (validation.ak:52-57).
- Sign continuation-output credential check not restated (validation.ak:87).
- Sign output-datum == spent-datum immutability not restated: whole-record equality + output datum access are CBL-25 gaps (validation.ak:88-89).
- Sign singleton-token quantity 1 on both sides not restated (validation.ak:91-95).
- Sign spending-limit leg (in_funds - out_funds <= spending_limit on datum-carried policy/asset) not restated (validation.ak:96-100).
- Update fund_policy_id/fund_asset_name immutability and full validation of the new datum not restated (validation.ak:149-154).
- Update value-unchanged-except-ada legs (out_value_unchanged, out_ada_correct) not restated (validation.ak:162-170).
- Remove reference_correct (input at input_index == own ref) not restated: input introspection (validation.ak:197-206).
- Remove one-token-held and burn -1 legs not restated (validation.ak:209-215).
- singular_utxo_indexer input/output selection envelope not restated; redeemer index binds are shape documentation only (CU-019 pattern).
- Datum signer table OCCURS 5 TIMES (FC03 bound; no list-length intrinsic, CBL-25): source allows any n; under-counting is fail-closed on this axis.
- FUND-ASSET-NAME declared opaque USAGE DATA: variable-length bytes, no variable-length PIC (CU-005 precedent).
- Net acceptance relation (CBL-28): neither weaker nor stronger — weaker on the dropped legs (accepts threshold-only spends the source rejects), stronger on the signatory cap, and the mint purpose accepts nothing.
- Not parsed: the ask forbids running parsers/builds; parse evidence and the A6 accepted-pending-route diagnostic are controller-owned.

Lane uncertainties for the reviewer: Lane token follows the ask verbatim (w1-cc-0061-cabol) though CBL-30(2) prefers wave-prefixed ids — flag for controller reconciliation. Posture (a) chosen over (b): the signer threshold is kept as a live policy (CU-005/CU-144 precedent) rather than reject-all, even though the continuity legs are load-bearing; a senior reviewer may prefer fail-closed. Whether an over-length datum signer list (>5) still decodes past the OCCURS 5 boundary is unverified — the ask forbids running the parser, so no parse or decode evidence exists; A5/A6 evidence is controller-owned. The combination EVALUATE MATCHING on a REDEEMER (CU-005-attested) with per-arm bind targets for gap-consumed fields (CU-019-attested) is individually attested but new in combination.

## cardalog

- Mint legs InitMultiSig/EndMultiSig untranslated: no attested minting-purpose constructor in the locked head schema (would-be minting_script/1); fail-closed per CLG-17(b) (CU-005/CU-037 precedent).
- validate_init (validation.ak:14-50) gapped: index-based input/output lookup, output payment-credential == own policy, inline-datum decode, mint of exactly one token named blake2b_256(cbor(input output_reference)) (utils.ak:90-98), output holds quantity 1 — no attested relations.
- validate_multisig_datum (utils.ak:23-54) unexpressible: length(signers) >= threshold, threshold > 0, all-signers-signed over a datum-carried list; reached from init and from update's new output datum.
- validate_end (validation.ak:52-57) gapped: tx mint field unexposed; all-under-policy mint amounts == -1 unexpressible.
- Sign leg (validation.ak:59-116) gapped: singular-utxo own-input/own-output lookup by redeemer indices, credential equality, byte-identical datum, governance-token quantities, spending_limit fund-asset delta; tag fact sign_tag(0) kept, no clause selects it.
- Update leg (validation.ak:118-187) gapped: own-input/output lookup, credential equality, output-datum fund-class preservation + re-validation, token quantity, non-ada assets unchanged, ada non-decreasing; tag fact update_tag(1) kept, no clause selects it.
- Remove leg (validation.ak:189-223) gapped: spent-input == own ref, input holds exactly one governance token, burn amount == -1; tag fact remove_tag(2) kept, no clause selects it.
- Threshold authorization signed_within_threshold (utils.ak:56-81) inexpressible: datum-carried list membership has no locked construct (member/2 pre-lock FC01/FC07 spelling replaced by CLG-06; recursion excluded CLG-15; no list type in LD-D3 vocabulary) — the reason all spend legs are fail-closed rather than wide.
- Redeemer payload (input_index, output_index) unbound: feeds only gapped index lookups (CLG-15 redeemer-payload head gap; CU-019 precedent).
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:108-116) used for the three tag relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (`dispatch.clog:7`) — pending-route with the whole artifact.
- Net acceptance relation (CLG-17): strictly STRONGER than the source — every context the source conditionally accepts (either mint leg; each Sign/Update/Remove spend meeting its guards) is rejected here; nothing the source rejects is accepted.
- Accepted-pending-route (A6): the locked surface is rejected by today's check route (HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE); multisig_datum_v1 is a named but not-yet-resolvable schema product (CLG-15 last row).
- Not run: cardalog check/parse route — controller-owned verification; artifact bytes self-checked only (sha256 2c8eacaa8e4535131e573c2b601dc10edb96f783ce71eb05ca7cd5ab02c64fa0; header token order; banned-form sweep clean; ASCII-only, no tabs, trailing newline).

Lane uncertainties for the reviewer: Posture ruling: chose CLG-17(b) fail-closed reject-all over rung-(a) clauses carrying member/2+count. Grounds: the CU-032 pilot review's C-6 sweep treats member( as pre-lock residue; CLG-06 replaces member-based signer membership with tx_signer/2; self-defined recursive membership is unrestricted recursion (CLG-15); and the LD-D3 argument vocabulary attests no list type, so even declaring a list-carrying helper requires an unattested form. A senior reviewer could instead prescribe rung-(a) Sign/Update/Remove clauses with member/2+count disclosed pending-route (tx_redeemer_constr precedent) — that judgment is queued for review, recorded in the artifact header. License: no LICENSE file at the pin (.corpus-provenance.json license_files is empty); Apache-2.0 taken from the ask and the W1-selection.md:74 promotion record. Not run: cardalog check/parse route — controller-owned verification (ask forbids running builds/parsers; locked surface is accepted-pending-route per A6 regardless).

## karda

- Minting purpose: a locked minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no mint entry compiled (recorded gap stands) — InitMultiSig and EndMultiSig reject at the script-info boundary; strictly stronger than the source on the minting half; re-derivation against the landed boundary is open, not pursued in this lane.
- Redeemer dispatch unavailable (KRD-15(4)): Sign/Update/Remove arms cannot be dispatched; the policy states only their shared conjunct, so an acceptance does not identify which source arm it corresponds to.
- Spending half strictly weaker: token-presence legs (validation.ak:91-95,156-160), continuation-datum identity (validation.ak:87-89), spending-limit arithmetic (validation.ak:96-100), update datum/value preservation (validation.ak:149-170), and remove token/burn checks (validation.ak:209-215) are inexpressible (KRD-15(5)/(6)) and dropped.
- Singular-utxo indexer addressing (input_index/output_index, own_ref match; validation.ak:66-70,197-206) has no representation; only 'the validated input is this script's own UTxO' survives, pinned by the combinator boundary.
- blake2b_256(cbor(out_ref)) token-name derivation (utils.ak:90-98) has no hash primitive on this surface (sha256' is pre-lock route only, KRD-15(5)).
- Threshold edge divergence: hand-crafted threshold<=0 datums (unreachable via the source's own init/update discipline, utils.ak:53) make source has_enough_signers (utils.ak:56-74) demand >=1 signer present where the count idiom accepts zero.
- constrType field spellings for signers (list of PubKeyHash), threshold/spending_limit (bare integers), fund_policy_id (ScriptHash), fund_asset_name (byte array) are unattested on the locked contract (only PubKeyHash/POSIXTime attested); declared per the CU-144/CU-211/CU-037/CU-207 records, gaps recorded.
- fund_policy_id, fund_asset_name, spending_limit are declared but unread; no surrogate guard fabricated (CU-025 posture).
- require message 'not enough signatures' is an artifact-added diagnostic; the source's legs fail without labels.
- Net acceptance relation: neither weaker nor stronger — minting half strictly stronger, spending half strictly weaker (every source SIGN/UPDATE/REMOVE acceptance satisfies this artifact's guards).
- Verification posture: locked-form artifact per A6 accepted-pending-route; no syntax check run (lanes may not build/parse); controller verifies at the integration gate.

Lane uncertainties for the reviewer: singular_utxo_indexer (aiken_design_patterns) is not vendored in the pinned snapshot; its contract — the input at input_index resolves own_ref and the output at output_index is the continuation — was read from call sites validation.ak:66-115 and 126-186 only. Count-idiom equivalence to has_enough_signers is argued here only for threshold > 0 datums; the threshold <= 0 divergence is recorded, its reachability depending on datum provenance I could not execute. The constrType spellings for the four unattested field types assume the product datum library continues the CU-144/CU-211/CU-037/CU-207 records; the installed module set was not inspected (no builds or parsers for this lane). No syntax-route check was run: per the style guide's verification note the campaign-base route rejects locked forms, so the artifact takes the A6 accepted-pending-route posture; the controller verifies at the integration gate.

## pascard
- Lane l88 r27 (batch C4, verified centrally):
- RECORDED GAP: this unit ships no artifact. All three multisig arms demand an unsatisfiable zero-key signature: the unit rejects every source-shaped input (CU-061.prefail.json logs the two accept-mismatches). Threshold counting over extra_signatories is inexpressible.
- Honest guard: per-arm require(MultisigSignThresholdMet / MultisigUpdateThresholdMet / MultisigRemoveThresholdMet (ctx.TxInfo, D.min_signatures)), naming validate_sign/validate_update/validate_remove (multisig.ak spend + validation lib). Expressible prefix kept: datum read + constructor dispatch.
- Measured refusal: proposed-CU-061.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 131:15; no artifact is written. See CU-061.verification.md for commands, exits and the runner logs.
- Batteries: CU-061.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-061.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- Minting leg InitMultiSig bootstrap and EndMultiSig burn: validate_init multisig_token_name validate_multisig_datum (validation.ak:14-57) not rendered — single-artifact law I-6; spend leg selected per the CU-005 dual-purpose precedent (pilot-r2 ACCEPT; CU-001/CU-037 same-wave siblings of like shape, unreviewed)
- Datum-carried signer set / m-of-n threshold discipline (signed_within_threshold, utils.ak:76-81) inexpressible — no set-typed record field (PAS-15(10)) and no CountUnique over datum operands (the evidenced FC03 idiom takes a const configured set + integer literal only); Phase 8 LD-P2 confines Pascal sets to ordinal element types — the source's load-bearing signer set does not render at all [CAP:LOOPS]
- All three spend branches fail closed (PAS-19(b), per round-1 review): each requires the 56-zero const nobody to have signed (PAS-21(3) instantiation placeholder, not a source value); no real key satisfies it. Documented fail-open (rung (c)) barred: an unthresholded Sign would authorize unverified fund extraction (the spending limit is also unenforceable) [CAP:LOOPS]
- Source datum field threshold renamed min_signatures — threshold is a reserved word on this surface. the round-1 artifact's SignatorySet type and signers field were removed as unsanctioned forms as unsanctioned forms
- Datum record types the four expressible scalar fields in source order (types.ak:7-13 minus signers); all four retained fields (min_signatures, fund_policy_id, fund_asset_name, spending_limit) are declared but not dereferenced on this surface (CU-037 script_pointer pattern)
- Source signer list unbounded and duplicate-sensitive (has_enough_signers decrements per matched position, utils.ak:56-74); with no datum-carried set and no count over datum operands, none of that discipline renders [CAP:DATUM-LIST] [CAP:LOOPS]
- Redeemer payloads input_index/output_index: fields bind via constr (CU-022 precedent); the index operands stay unread because their uses need input enumeration [CAP:INPUT-ENUM] (PAS-13). Only the constructor tag dispatches
- singular_utxo_indexer own-input/own-output anchoring (validation.ak:66-115,126-180) inexpressible — no input/output indexing or scan on this surface [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN]
- Script(own_policy) credential equality on own input and continuing output inexpressible — no output access (PAS-12 DON'T) [CAP:OUTPUT-SCAN]
- Multisig state-token continuity (quantity 1 under own policy in input and output) inexpressible — no value/token inspection (PAS-15(12)) [CAP:MINT]
- Sign's spending limit in_funds - out_funds <= spending_limit (validation.ak:96-100) inexpressible — no arithmetic operators (PAS-15(11)) [CAP:ARITH]
- Sign's continuing-output datum == input datum immutability inexpressible — no continuing-output datum read [CAP:DATUM-NESTED]
- Update's controlled-mutation checks inexpressible: frozen fund id, fully-resigned new signer set, signers_nr >= threshold, threshold > 0 on the output datum (validation.ak:149-154) [CAP:OUTPUT-SCAN]
- Update's value checks inexpressible: unchanged non-ADA assets, non-decreasing ADA (validation.ak:162-170) [CAP:VALUE-SUM]
- Remove's own-ref identity (own_ref == inputs[input_index]), in-token quantity 1, and burn amount -1 inexpressible (validation.ak:206-215) [CAP:INPUT-ENUM] [CAP:MINT]
- fund_policy_id/fund_asset_name typed PaymentKeyHash — recorded nominal coarsening (PAS-15(10))
- State-token name derivation blake2b_256(cbor(out_ref)) (utils.ak:90-98) unrenderable — blake2b/CBOR not evidenced (PAS-13); affects the dropped mint leg
- Source else(_) { fail } default (multisig.ak:38-40) implicit — single-purpose spending program never runs at other purposes
- Net relation: strictly stronger than the source in every rendered branch — every gate rejects (liveness loss, disclosed); the minting leg is unrendered

Lane uncertainties for the reviewer: Judgment call retained for round 2 — leg selection: rendered spending, dropped minting; a reviewer could prefer the mint leg, since Init carries validate_multisig_datum's full all-signers-signed discipline (utils.ak:23-54); choice follows the CU-005 dual-purpose precedent (pilot-r2 ACCEPT) and I-6. Posture revised from round-1's PAS-19(a) spelling to PAS-19(b) fail-closed per round-1 review: the threshold leg's only attempted spelling (CountUnique over Datum operands) is unsanctioned, so no expressible gate remains to carry rung (a). Precedent status: only CU-005 (pilot r2) is review-accepted; CU-001/CU-037/CU-144 are unreviewed W1 siblings — round-1's "accepted CU-037 precedent" attribution and the "CU-144-exact punctuation expected to parse" claim were citation errors and are withdrawn; no parse expectation is repeated. MultisigRedeemer->MultisigAction rename and snake_case datum field names follow the CU-005 accepted pattern (highest_bidder, highest_bid); CU-037's ProxySpendAction is a same-wave sibling of like shape. Parse gate not run by this lane (interdicted; controller verifies at the integration gate).

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(nobody); 3-arm constr dispatch. Verdict battery pairs-3.json CU-061 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 16 contexts.


## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-061-aiken-upgradable-multisig.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form ACCEPTED threshold-only spends the source SIGN REJECTS (no token/data continuity)).
- Converted form refuses: r34 battery r34-batteries/CU-061-aiken-upgradable-multisig.log (expect_compiles false, refusal KARD-E2905 unknown function `MultisigSignContinuity`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: output/value traversal (continuation output identity, token quantities, spending limit).

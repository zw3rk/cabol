# LIMITATIONS — CU-134-plutus-scaffold

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Dropped sibling alwaysSucceeds (ExampleContracts.hs 17-18), the FC00 always-accept spending validator — one-contract-per-artifact (CBL-01/LD-C3) forces a single entry; it carries no policy beyond the boundary.
- Dropped sibling mkSimpleMP/pmkSimpleMP (41-59): redeemer-dispatched mint/burn policy (PMintTokens Constr 0 => mint[own][tn] > 0; PBurnTokens Constr 1 => < 0; ptryFrom wrapper 57-59) — expressible here (EVALUATE MATCHING + value-of-mint-asset) but dropped as the alternative subject; disclosed, not silenced.
- Dropped sibling mkPasswordValidator/pmkPasswordValidator (66-85): spending validator checking psha3_256(redeemer pw) == parameter pwHash — renderable via CALL "sha3_256" (CU-044 spelling) but dropped as subject; the source itself flags it 61-65 as never deploy-safe.
- Parameter ref (PTxOutRef, 20) relocated to SELECT UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER" deployment literal — CBL-30(3) analogue in a literal position (CU-092/CU-165 review-flagged spelling); instance/trust-model change disclosed in banner.
- Parameter tn (PTokenName, 20) relocated to WS-TOKEN-NAME PIC X(32) VALUE SPACES — no variable-length PIC (CBL-25); unresolved placeholder => probe reads 0, every arm rejects (fail-closed, CU-023/CU-040 posture).
- Source's leading PScriptHash parameter is dead (bound _, 21) and never checked; artifact likewise does not check it — policy identity comes from the MintingScript payload (CURRENT-POLICY-ID); no strengthening (A2).
- Net acceptance relation (CBL-28): placeholders resolved => neither weaker nor stronger than the source; placeholder unresolved => stronger (reject-all, fail-closed).
- Parse check NOT run (lane barred from parsers/builds): locked-surface forms expect rejection by the pre-lock route — accepted-pending-route per style guide A6.
- Header purpose token records the module's span (minting+spending: two minting policies, two spending validators); the rendered entry is minting-only by the one-subject rule — non-minting invocations reject at the boundary decode, matching the source's incomplete PMinting match (24).

Lane uncertainties for the reviewer: License: row record empty, user ruling 2026-09-30 promoted it into W7; header records license: unknown exactly as given — never upgraded. Subject: the row names no contract ("empty record — promoted"; T-27 secondary ground "engineering scaffold"), so I applied the CBL-29 strength ladder and rendered nftMp; the three dropped siblings are disclosed in the banner. If the CU-134 lanes in other languages picked different subjects, the controller must reconcile per unit (CBL-29 keep-consistent rule). The SELECT UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER" literal spelling follows CU-092 (flagged there as unattested verbatim) and CU-165; it carries the same review flag. Locked-surface conformance is by construction from LOCK/CU precedents; the A6 parse diagnostic was NOT reproduced because the lane is barred from running the parser — expect accepted-pending-route.

## pascard

- Rendered subject is nftMp only; alwaysSucceeds, mkSimpleMP and mkPasswordValidator are not rendered — the one-artifact-per-lane constraint (I-6) rules out the PAS-01 role-named sibling split (CU-001 pattern).
- nftMp's ref-consumption leg ('UTxO not consumed', source :27-29) dropped: Context.Tx.AuthoritySpent accepts only a frozen compile-time (txid,index) literal (src/backend/residual_sc_fragment.ml:1936-1944); pinning one would fabricate an anchor the source never pins (CU-104/CU-108 objection).
- nftMp's parameter-named TokenName tn is not pinned: MintsExactlyOne constrains 'exactly one own-policy name at quantity 1' without naming it; the name parameter has no surface form (PAS-21(3)).
- MintsExactlyOne is stricter than the source on name cardinality (source permits co-minting other own-policy names beside tn at 1; a second own-policy entry is rejected here, residual_sc_fragment.ml:1706-1708); net acceptance relation vs the source nftMp is neither weaker nor stronger — stated in the header per PAS-19.
- nftMp's three parameters (ignored script hash, ref, tn) are unrepresentable: no parameter form exists and a minting endpoint has no datum for PAS-21(3) relocation; nothing fabricated.
- mkSimpleMP not rendered: its PMintRedeemer enum is declarable in wire order (PAS-18) but both branch guards are mint-quantity sign checks (pvalueOf > 0 / < 0, source :50-54), inexpressible — no mint-value accessor (PAS-11), no evidenced comparison beyond >= (PAS-15(11)), no Value form (PAS-15(12)); the only available posture would be documented fail-open bare accepts (PAS-19(c)).
- mkPasswordValidator not rendered: sha3_256 is a non-evidenced hash family (PAS-13); the parameterized pwHash and the redeemer-carried plaintext password have no surface forms (source :61-85, with the source's own never-use-in-real-contracts warning :61-65).
- alwaysSucceeds not rendered separately: its exact behavior is the bare accept; a separate spending shell would tell a second policy story for a scaffold smoke-test export (PAS-20 / CU-032 lesson).
- The source's pguardC failure messages ('UTxO not consumed', 'Wrong NFT mint amount', 'Incorrect password', and mkSimpleMP's two messages) are dropped: no reject channel exists (PAS-15(4)).

Lane uncertainties for the reviewer: License recorded exactly as the controller gave ('unknown'); this W7 row is a user-ruling promotion whose corpus license record is empty — the controller should confirm the ruling covers CU-134. The parse gate (dune exec pascard -- parse) was NOT run: the ask forbids running parsers/compilers; the artifact uses only route-register forms (PAS-17 shell 2; the FC04/CU-108 mint leg), so it is expected to parse, but that is expectation, not an executed check. Subject selection among the file's four exports (nftMp, strongest on-chain policy, PAS-20 discipline) needs reconciliation against sibling-language lanes for this unit (controller-owned). Header date is pinned to 2026-09-30 by the ask although the session date is 2026-10-02.

## adabasic

- Only SPENDING CONTEXT is sanctioned: both minting policies (nftMp, mkSimpleMP) are purpose-gap companions mapped in comments, never rendered or purpose-swapped (ABA-20; CU-108/CU-159 precedent).
- No SHA3-256 or any crypto predicate on the locked surface: the password guard is fail-closed REJECT; the rendered validator accepts nothing, strictly stronger than the source (ABA-20; ABA-22 rung b).
- No validator-parameter construct and no constant-literal spelling: the password/hash parameter is recorded, not relocated — the source datum is PUnit and relocation would change the trust model (ABA-16/FAM-2, ABA-24).
- Raw bytestring redeemer: no SELECT CASE labels written — they would fabricate a redeemer ABI the source lacks (CU-133/CU-081 posture).
- nftMp/mkSimpleMP policy legs (input scan, TxOutRef equality, mint valueOf, quantity comparison) are unspellable — recorded gaps (ABA-08, ABA-13, ABA-20).
- alwaysSucceeds (accept-all) is expressible as a bare ACCEPT but not rendered: subject selection rendered the file's policy-bearing spending entry, disclosed in the artifact (CU-159 precedent).
- Source's own security warning (:61-65, brute-forceable password) recorded; the artifact must not be deployed in the source's place.
- Parse route not run (ask forbids parsers/builds; controller owns verification per the style-guide protocol).
- No USES/DIM: the source datum is PUnit with no schema to stand in (ABA-03; CU-108/CU-159 no-USES posture).

Lane uncertainties for the reviewer: License recorded verbatim as 'unknown' per the row's empty record; this W7 makeup row is a user-ruling promotion (post-acceptance follow-up, license rulings of 2026-09-30), disclosed here as instructed, never upgraded. Reviewer is 'queued'; a senior review is pending and I never self-accept. Subject selection (password validator over the trivially-expressible alwaysSucceeds) follows the CU-159 disclosed-selection precedent but is a judgment for the controller to reconcile when sibling-language CU-134 lanes run (none existed at write time). The parse route (dune exec adabasic -- parse) was NOT run — the ask forbids builds/parsers; the controller verifies per the A5/A6 accepted-pending-route protocol. Source file hash verified this session: shasum -a 256 returned exactly 82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b (match).

## karda

- No minting combinator on the locked surface (KRD-15(2)): nftMp and mkSimpleMP register no entry; stated as kernels + contract records only.
- mkSimpleMP redeemer-enum dispatch inexpressible (KRD-15(4)); rendered as two per-path kernels, one per arm (family idiom).
- nftMp/mkSimpleMP operands (inputs list, mint value, TxOutRef, TokenName) have no sanctioned views or literal spellings (KRD-15(1),(5),(6)); kernels take them by parameter — contract records, not entries.
- Password gate inexpressible: no redeemer reaches a locked policy (KRD-15(4), authority line 922) and no SHA3-256 intrinsic is sanctioned; exported entry fails closed (0b) — strictly stronger than the source entry.
- Datum module PasswordDatumV1 is a fabricated stand-in: the source decodes no datum (KRD-15(3)); spends here require a Just PasswordDatum — acceptance-moot since the entry rejects all.
- pwHash parameter relocated into the datum record (KRD-19(3) default, CU-081 disposition): instance/trust-model change; field unread; byte-string constrType field-type spelling unattested (module owns it; gap recorded).
- Plaintext pwstr parameter not relocated: would embed the secret in spender-visible output data, worsening the exposure the source's own :61-65 note flags; recorded, not carried. — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's value is non-integer Data (TxOutRef/ByteArray/Value/list), and the landed channel consumes declared parameters as integer bounds (unIData) — a parameter-consuming form for non-integer Data is the named unblocking stage. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- alwaysSucceeds not rendered as an entry: single explicit entry (KRD-05); datum-less spending unattested (KRD-15(3)); constant-Boolean entry combination unattested (KRD-15(8)); its accept-all contract recorded in prose only.
- Four source pguardC trace messages preserved in comments only — no trace facility on this surface.
- No route check run (work order forbids compiler/parser execution; controller verifies at the integration gate) — accepted-pending-route per A6.

Lane uncertainties for the reviewer: License: corpus record empty — snapshot verified to ship no licence file (.corpus-provenance.json license_files: []) and no cabal licence field (grep exit 1); row is a user-ruling W7 promotion (2026-09-30), recorded as license: unknown exactly as given, never invented or upgraded. Reviewer: queued, never self-accepted. Subject split across the unit's languages: pascard/cabol rendered nftMp (minting-capable surfaces); karda follows the adabasic sibling's spending-only disposition (mkPasswordValidator) because the locked surface has no minting combinator — disclosed in-artifact for controller reconciliation. Kernel operands arrive by parameter (CU-043 device); net acceptance relations stated per entry. No syntax-route check run: the work order forbids running builds/parsers/compilers; artifact is accepted-pending-route per A6, route verification owned by the controller at the integration gate. Source hash verified this session (shasum -a 256, match).

## cardalog

- Minting-purpose clause head has no attested constructor (would-be minting_script/1; CU-084/CU-226 record): subject nftMp has no spellable head and ownSym (source :25) is unreachable — recorded gap, nothing invented.
- Ref-consumption guard 'UTxO not consumed' (source :27-29, pany over txInfo.inputs with outRef equality) has no locked relation (CU-152 zero-match input-reading record) — recorded gap.
- Mint-quantity guard 'Wrong NFT mint amount' (source :30-31, pvalueOf == 1) sits on the unexposed tx mint field (CU-084/CU-104/CU-108/CU-113 recorded disposition) — recorded gap.
- nftMp parameters (ignored PScriptHash :21, ref, tn; source :20-21) have no locked construct and no spent datum to relocate into (CLG-19.3 default move unavailable); no hex or token-name literal fabricated (CLG-10).
- mkSimpleMP (source :41-59) unrendered: PMintTokens/PBurnTokens Constr 0/1 tags header-recorded only (tx_redeemer_constr/1 is pre-lock surface, unattested on the locked fixture; no tag facts kept for a dropped alternative per the CU-201 no-dead-fact rule); both sign guards (> 0 :50-51, < 0 :53-54) gapped with the mint field.
- mkPasswordValidator (source :66-85) unrendered: psha3_256 (:76-77, :82) has no locked relation — the pre-lock sha256_eq/2 (FC06 dispatch.clog:12,23) hashes sha2_256, a different family (CU-022 record); the plaintext-password datum is a raw bytestring (:83), not a product datum.
- alwaysSucceeds (source :17-18) is expressible in isolation (the CU-084 accept-all spending shell) but intentionally not rendered: the entry stands for the family and an accept-all clause would fail-open the password leg and split the unit's policy story (CLG-18; the pascard sibling's identical refusal) — disclosed deviation.
- Subject selection: artifact renders nftMp (source :20-32) as the row subject; alwaysSucceeds, mkSimpleMP and mkPasswordValidator are disclosed dropped alternatives (sibling-consistent: pascard and cabol also render nftMp).
- Net acceptance relation (CLG-17): empty acceptance set — strictly stronger than all four source exports; nothing is accepted where any source export accepts or rejects; the artifact must not be deployed in the source's place.
- pguardC trace diagnostics (source :27, :30, :50, :53, :76) dropped: no message channel on the locked surface; rejection is message-less ordinary clause failure (CU-033 recorded reading).
- mkSimpleMP/mkPasswordValidator wrappers (:57-59, :80-85) and the Haskell helper section (:87-103, incl. the strict #> definition :101-103) are application/library plumbing around disclosed policies, not separate gates — untranslated (CU-226 plumbing note).
- Accepted-pending-route per A6: locked-form artifact; today's check route rejects the locked fixture itself (style guide read-first 1; HARNESS.md baseline 2026-09-22); route not exercised in-lane — per the work order no builds, parsers, or compilers were run; the controller verifies.

Lane uncertainties for the reviewer: license 'unknown' recorded exactly as the campaign row gives it; verified empty this session (no LICENSE file at the snapshot root; the onchain cabal declares no license field, only 'copyright: MLabs' at mlabs-plutus-template-onchain.cabal:6). The row is a W7 user-ruling promotion (2026-09-30) — disclosed per the license caveat, never upgraded. alwaysSucceeds is read as a spending validator (PValidator datum/redeemer/context shape), matching both siblings. PMintRedeemer tag numbers (Constr 0/1) follow Plutarch PlutusTypeData declaration order per the CU-089/CU-226 precedent — header-recorded only, not verified by execution (prohibited in-lane). The check route was not exercised (A6 accepted-pending-route; controller verifies). No karda sibling existed at write time; per-unit reconciliation is controller business.

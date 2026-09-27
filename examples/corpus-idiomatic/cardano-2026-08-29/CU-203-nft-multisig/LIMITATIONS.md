# LIMITATIONS — CU-203-nft-multisig

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Off-chain driver not translated (wallet connect 86-128, tx assembly 162-256, CIP-721 metadata 241-251, buyer/seller/back-end signing flow 262-307): host/off-chain code, not on-chain policy (A7); the embedded mintScript (168-196) is the row's only on-chain policy (CBL-29 subject note in banner).
- Source compile-time parameters BUYER/SELLER PKHs (index.tsx:173-174) have no locked parameterization construct -> WS PIC X(28) VALUE SPACES deployment placeholders (CBL-30(3), CU-147:113 spelling); trust-model change: values move from per-mint policy compilation to deployment-time constants.
- Token-name parameter (183) -> WS-NFT-NAME PIC X(32) VALUE SPACES (CU-092:132); source name is arbitrary-length UTF-8 while PIC X(32) is fixed-width — deployment must fill exact bytes; a padded shorter name rejects valid mints (fail-closed, CU-092 caveat).
- Authorising UTxO TX_ID/utxoIdx (170-172, wallet-picked at runtime) -> SELECT UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER" literal (CU-092:121 idiom); deployment fills the real ref#idx.
- Source .trace labels NFT1:..NFT5: (188-194) dropped as non-policy diagnostics (CU-205 DN1..DN5 precedent).
- Net acceptance relation (CBL-28): exact on all five legs with placeholders resolved at deployment; stronger/fail-closed while unresolved — a different minted name reads 0 at the mint-asset probe, an unfilled signer key matches no real signatory, a placeholder UTxO ref matches no spent input.
- Parse/compile not executed by this lane (ask forbids builds/parsers); locked-surface forms (USAGE DATA TAG, OCCURS DYNAMIC, MAP-OF, UTXO-REFERENCE, VALIDATE SIGNATURE USING) expected to be A6 pending-route — controller verifies.

Lane uncertainties for the reviewer: 1) VALIDATE SIGNATURE OF <WS-item> USING TX-INFO on a MINTING (non-spending) tagged LINKAGE: the qualified spelling is LOCK:48-51-anchored and attested at CU-205:169-170 on a spending LINKAGE; the unqualified WS-subject form at CU-147:171 is also spending. The minting-LINKAGE checker route for this shape is unexercised by any artifact I read — flagged for the senior review. 2) VALUE x"<56 hex>" into PIC X(28) in WORKING-STORAGE: attested verbatim at CU-205:96-103 (the same admin hash), low risk. 3) value-of-mint-asset lifts its name operand to Data and does an exact map lookup (src/cps/transform.ml:2676-2688); padding behavior for names shorter than 32 bytes is disclosed as fail-closed but not executed. 4) INSPECT TALLYING of a SELECT UTXO-REFERENCE-bound ref over OCCURS DYNAMIC inputs rests on CU-201:137-141; DEPLOYMENT.md GAP-H8 recorded a pre-locked tally mismatch (taken as attested per CU-092's banner). Parse/compile NOT run by this lane (interlock: controller verifies).

## pascard

- Minted asset identity unpinned: source demands exactly 1 unit of AssetClass(own policy, utf8(name)) (index.tsx:181-188); MintsExactlyOne() is the expressible subset (PAS-15(12) Value ops; PAS-11 forbids invented mint accessors) — the artifact is strictly weaker on this leg at matched instantiation.
- TX_ID/utxoIdx are runtime-injected with no literal in the source (index.tsx:170-172); translated as disclosed instantiation placeholders: inline 64-zero txid and index 0 (PAS-21(3)); as written the artifact accepts nothing (vacuously stronger subset).
- BUYER/SELLER are bech32-derived runtime pkhs (index.tsx:142-143); 56-zero placeholder consts, not source values (PAS-21(3)); datum relocation is unavailable under the minting purpose.
- Off-chain driver layers (wallet connect/signing UI, min-Ada 2000000 output construction, CIP-721 label-721 metadata, collateral picking, buyer/seller/back-end signing flow) have no on-chain content and no PasCard form; untranslated, unfabricated.
- Source trace labels "NFT1:"-"NFT5:" have no trace form on the locked surface; dropped as cosmetic.
- 3-of-3 signer conjunction spelled as three separate SignedBy requires; FC03 CountUnique threshold idiom intentionally not used (source is && of exactly three signers, not m-of-n).
- Shell: PAS-17 form 2 (params-before-purpose, no era clause, CU-019 spelling) chosen because the artifact carries consts; CU-201's shell 4 was the consts-free alternative.
- Parse gate not run (lane forbids parsers/compilers); controller owns the A5/A6 verification.

Lane uncertainties for the reviewer: 1) Parse gate (dune exec pascard -- parse) NOT run — lane law forbids parsers/compilers; shell 2 is route-register and expected to parse, controller owns A5/A6. 2) Source TX_ID/utxoIdx are per-mint runtime picks with no literal; I pinned a 64-zero txid and index 0 as disclosed placeholders. CU-201 kept a source literal; none exists here, so the placeholder convention is the CU-019/PAS-21(3) route — controller may prefer a different instantiation story. 3) MintsExactlyOne()'s exact semantics (one token total vs one of own policy) is taken from FC04/CU-201 usage, not from a route read; the header's net-relation statement assumes the CU-201 reading. 4) I treated the min-Ada 2000000 output and CIP-721 metadata as driver-only, not policy; a reviewer could weigh whether the 2_000_000 minimum deserves a guard (no expressible form exists on this surface).

## adabasic

- Purpose gap: source is a Helios `minting nft` policy; locked surface sanctions only SPENDING CONTEXT (ABA-20), so the artifact is a fail-closed spending-boundary record, header preserves purpose: minting, and it must not be deployed as a spending validator.
- NFT1 leg inexpressible: no minted-value access, no current-policy-hash projection, no asset-class/value construction or equality on the locked surface.
- NFT2 leg inexpressible: no transaction-input access, no TxId/TxOutputId spelling or equality, no iteration (ABA-13); the one-shot UTxO binding is unverifiable here.
- NFT3-5 signer legs (3-of-3 BUYER/SELLER/ADMIN) not rendered: no locked payment-key-hash constant spelling (FAM-2 open decision) for fixed ADMIN and no validator-parameter spelling for interpolated BUYER/SELLER; datum relocation declined because the source policy has no datum and relocating fixed ADMIN would change the trust model (backend signer becomes mint-time configuration).
- Off-chain remainder dropped per ABA-23 subject choice with disclosure: CIP-30 wallet selection, buyer-then-seller signing order, backend /api/getSignature admin signature, submission, 2000000-lovelace min-ADA output, 500000 max-fee and 1000000 change constants, collateral, CIP-721 label-721 metadata.
- Source trace labels "NFT1: ".."NFT5: " dropped as diagnostics with no policy effect.
- Net acceptance relation: artifact accepts nothing; source accepts a mint only when all five legs hold - strictly stronger (fail-closed), per ABA-22.
- Parse route NOT run (lane law forbids builds/parsers/compilers; controller verifies): artifact follows locked-surface forms only and is accepted-pending-route under checklist A5/A6.

Lane uncertainties for the reviewer: Posture choice: I rendered REJECT-all with the owed policy in comments rather than partially rendering the BUYER/SELLER legs via datum relocation, following the pinned siblings CU-201 (same repo/commit), CU-108, and CU-144 (which rejected a partial signer spelling that changes nothing about acceptance); the net relation is accept-nothing either way, but a reviewer could prefer rung (a) partial rendering. ABA-23 cross-language consistency: no sibling CU-203 artifacts existed at write time (only my .abas; a .pascard appeared from a parallel lane, untouched), so the subject choice (embedded minting policy over the off-chain signing orchestration) must be reconciled across the unit. The ADMIN key hash appears inside an apostrophe comment as provenance description (CU-201 precedent), never as a language literal.

## karda

- Minting purpose unexpressible: no minting combinator in the frozen extension list (KRD-15(2); PHASE8 authority lines 1267-1269) — no entry stated, nothing exported (CU-084/CU-201/CU-108 disposition); purpose never swapped to spending
- NFT1/MINT-SHAPE (index.tsx:181-188) kept as contract: tx.minted view, current-policy hash, Value/AssetClass construction+equality and utf8 token-name bytes are all unsanctioned locked-surface forms (KRD-15(5)(6))
- NFT2/FUNDING-UTXO (index.tsx:170-172,189-191) kept as contract: no tx.inputs view or per-input output-id access is sanctioned and the 32-byte TX_ID literal has no frozen spelling (KRD-15(1)); the source's `any` (at-least-one) is preserved, not FC04's exactly-once
- NFT3-5/TRI-SIGNATURE (index.tsx:192-194) kept as contract despite sanctioned tx`signatories membership (KRD-10): required identities are build-time-injected 28-byte hashes — no literal spelling (KRD-15(1)), datum-module relocation (KRD-19(3)) unavailable for a datum-less minting policy, and unresolved-symbol or caller-parameterized helper forms refused as rules the source does not make
- Policy parameters (TX_ID, output index, BUYER, SELLER, ADMIN hash b9abcf68..c27682, token name) are instance data injected off-chain via string interpolation in the source; carried as contract prose constants — the only locked-surface option (no fabricated key-hash literals per KRD-19(3))
- Trace labels "NFT1: ".."NFT5: " (index.tsx:188-194) are policy-neutral diagnostics; recorded as the intended five distinct require messages, unreachable while the conjuncts themselves are inexpressible
- Empty never-read redeemer ConstrData(0,[]) (index.tsx:212) omitted faithfully — the policy has no redeemer branch to translate
- Off-chain page decisions (2,000,000-lovelace NFT output floor :146,:222-225; 3,500,000 wallet pick floor :147-150; CIP-721 metadata under label 721 :241-251; buyer/seller/back-end signing flow :231-233,:262-307) are transaction construction, not script policy — carried as context prose only
- Net acceptance relation: no entry registered admits no transaction at all — strictly stronger than the source, which admits exactly the instance's tri-signature one-shot mint shape
- Route check not run: `dune exec karda -- check` was not executed (ask forbids running parsers/compilers; controller verifies per lane law L-4) — accepted-pending-route per A6 and the style guide's verification note (base-commit route rejects locked forms)

Lane uncertainties for the reviewer: (1) Reviewer decision to confirm: I kept TRI-SIGNATURE as contract-in-comments (CU-084/CU-201/CU-108 minting-endpoint law) even though `(pkh) in tx`signatories` is sanctioned (KRD-10), because BUYER/SELLER/ADMIN are build-time-injected 28-byte hashes with no frozen literal spelling (KRD-15(1)) and no sanctioned parameter mechanism (datum-module relocation, KRD-19(3), is unavailable for a datum-less minting purpose). A reviewer could prefer a CU-084-style parameterized signer helper; I refused it because it states 'every member of a caller-chosen set signed', a rule the source does not make. (2) FUNDING-UTXO preserves the source's `any` (at-least-one), not FC04's exactly-once reading. (3) Route check not run (ask forbids parsers/compilers; controller owns `dune exec karda -- check`) — accepted-pending-route per A6; hash and header/comment-only checks were run by me and passed.

## cardalog

- Purpose: minting-purpose narrowing (would-be minting_script/1) unattested on the locked surface -> _ScriptInfo named ignore matches every well-formed V3 purpose, strictly wider than the source's minting-only gate; purpose preserved, never swapped.
- NFT1 unexpressible: no locked relation exposes the tx mint field (TxInfo field 4) or Value/AssetClass construction/equality, so the exact-one (own mph, "name", qty 1) check is a capability gap.
- NFT2 unexpressible: no locked relation exposes the tx inputs field (field 0) or TxOutputId equality, so the TX_ID#idx provenance-consumption check is a capability gap (pre-lock FC04 authority_spent/2 residual has no locked counterpart; no dead fact fabricated).
- BUYER/SELLER are mint-time parameters with no locked construct -> clauseless deployment relations buyer/1, seller/1 (CLG-19.3, CU-019 precedent); as written the entry has no solution (fail-closed) until deployment keys are supplied - an instance/trust-model deviation from the source's baked-in constants.
- Token name parameter has no cardalog call site (it feeds only the gapped NFT1 leg).
- Off-chain remainder (UTXO pick, min-Ada 2000000 output, collateral, CIP-721 metadata label 721, buyer/seller/back-end signing, submission, index.tsx:130-307) is not translated - it is tx construction, not on-chain policy.
- Net acceptance relation: weaker than the source - signer-satisfied contexts are accepted without the mint-shape, provenance, and purpose gates; no source-accepted mint is rejected.
- Locked-form artifact: accepted-pending-route per A6 - the route check was NOT run (compilers forbidden for this lane); the locked fixture itself fails today's check route per HARNESS.md baseline 2026-09-22.

Lane uncertainties for the reviewer: Two judgment calls for the senior reviewer: (1) posture - unlike CU-108 (no expressible legs, reject-all), this row HAS expressible legs (the 3-of-3 signer tests), so I took CLG-17 rung (a) guarded clauses rather than reject-all; combined with clauseless buyer/1/seller/1 the entry as written rejects every context until deployment keys are supplied - I stated the net acceptance relation (weaker than source) both for the as-written and instantiated states. (2) I treated the embedded Helios string, not the wallet flow, as the row subject (the row does contain an on-chain policy, so CLG-18 row-subject selection was not needed). Checks run: shasum -a 256 (match), token-order/comment-form/paren-balance greps. No parser/compiler run - forbidden for this lane; locked-form status accepted-pending-route (A6) is asserted, not executed.

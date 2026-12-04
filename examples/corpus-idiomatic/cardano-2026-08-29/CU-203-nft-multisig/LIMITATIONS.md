# LIMITATIONS — CU-203-nft-multisig

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Off-chain driver not translated (wallet connect 86-128, tx assembly 162-256, CIP-721 metadata 241-251, buyer/seller/back-end signing flow 262-307): host/off-chain code, not on-chain policy (A7); the embedded mintScript (168-196) is the row's only on-chain policy (CBL-29 subject note in banner).
- Source compile-time parameters BUYER/SELLER PKHs (index.tsx:173-174) have no locked parameterization construct -> WS PIC X(28) VALUE SPACES deployment placeholders (CBL-30(3), CU-147:113 spelling); trust-model change: values move from per-mint policy compilation to deployment-time constants. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — BUYER-PKH/SELLER-PKH as declared leading Data binders with the two key hashes applied from the sidecar; the recorded trust-model note stands (values are deployment-time configuration either way, now spelled by the sidecar rather than WS constants); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Token-name parameter (183) -> WS-NFT-NAME PIC X(32) VALUE SPACES (CU-092:132); source name is arbitrary-length UTF-8 while PIC X(32) is fixed-width — deployment must fill exact bytes; a padded shorter name rejects valid mints (fail-closed, CU-092 caveat).
- Authorising UTxO TX_ID/utxoIdx (170-172, wallet-picked at runtime) -> SELECT UTXO-REFERENCE literal (CU-092:121 idiom), which pins the disclosed all-zero txid + index 0 instantiation stand-in (compile-examples 2026-10-15; the TO_BE_FILLED_BY_COMPILER spelling is refused: the slot needs hash#index; same stand-in value as the unit's pascard artifact); deployment fills the real ref#idx, unfilled it matches no spent input (fail-closed).
- Source .trace labels NFT1:..NFT5: (188-194) dropped as non-policy diagnostics (CU-205 DN1..DN5 precedent).
- Net acceptance relation (CBL-28): exact on all five legs with placeholders resolved at deployment; stronger/fail-closed while unresolved — a different minted name reads 0 at the mint-asset probe, an unfilled signer key matches no real signatory, a placeholder UTxO ref matches no spent input.
- Parse/compile not executed by this lane (ask forbids builds/parsers); locked-surface forms (USAGE DATA TAG, OCCURS DYNAMIC, MAP-OF, UTXO-REFERENCE, VALIDATE SIGNATURE USING) expected to be A6 pending-route — controller verifies.

- SELECT UTXO-REFERENCE literal line runs past column 72 (64-hex txid on one line; no literal-splitting spelling exists) — recorded against the fixed-column law (CBL-02/LD-C1), CU-129 precedent.
Lane uncertainties for the reviewer: 1) VALIDATE SIGNATURE OF <WS-item> USING TX-INFO on a MINTING (non-spending) tagged LINKAGE: the qualified spelling is LOCK:48-51-anchored and attested at CU-205:169-170 on a spending LINKAGE; the unqualified WS-subject form at CU-147:171 is also spending. The minting-LINKAGE checker route for this shape is unexercised by any artifact I read — flagged for the senior review. 2) VALUE x"<56 hex>" into PIC X(28) in WORKING-STORAGE: attested verbatim at CU-205:96-103 (the same admin hash), low risk. 3) value-of-mint-asset lifts its name operand to Data and does an exact map lookup (src/cps/transform.ml:2676-2688); padding behavior for names shorter than 32 bytes is disclosed as fail-closed but not executed. 4) INSPECT TALLYING of a SELECT UTXO-REFERENCE-bound ref over OCCURS DYNAMIC inputs rests on CU-201:137-141; DEPLOYMENT.md GAP-H8 recorded a pre-locked tally mismatch (taken as attested per CU-092's banner). Parse/compile NOT run by this lane (interlock: controller verifies).

## pascard
- Lane l88 r27 (batch E4, verified centrally):
- RECORDED GAP: Fail-open (single-token mint of another name passes NFT1); located refusal, no artifact ships
- Honest guard MintedEqualsExactlyOneUnitOfPolicyNameAsset: NFT1 demands minted == AssetClass(mph,name),1; MintsExactlyOne does not pin the name and policy identity is inexpressible (PAS-15(12)). [CAP:MINT]
- Admin signature leg (NFT5 index.tsx:194) stays expressible; the name/policy legs trip the refusal.
- Battery refs: CU-203.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-203.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Minted asset identity unpinned: source demands exactly 1 unit of AssetClass(own policy, utf8(name)) (index.tsx:181-188); MintsExactlyOne() is the expressible subset (PAS-15(12) Value ops; PAS-11 forbids invented mint accessors) — the artifact is strictly weaker on this leg at matched instantiation.
- TX_ID/utxoIdx are runtime-injected with no literal in the source (index.tsx:170-172); translated as disclosed instantiation placeholders: inline 64-zero txid and index 0 (PAS-21(3)); as written the artifact accepts nothing (vacuously stronger subset).
- BUYER/SELLER are bech32-derived runtime pkhs (index.tsx:142-143); 56-zero placeholder consts, not source values (PAS-21(3)); datum relocation is unavailable under the minting purpose.
- Off-chain driver layers (wallet connect/signing UI, min-Ada 2000000 output construction, CIP-721 label-721 metadata, collateral picking, buyer/seller/back-end signing flow) have no on-chain content and no PasCard form; untranslated, unfabricated.
- Source trace labels "NFT1:"-"NFT5:" have no trace form on the locked surface; dropped as cosmetic.
- 3-of-3 signer conjunction spelled as three separate SignedBy requires; FC03 CountUnique threshold idiom intentionally not used (source is && of exactly three signers, not m-of-n).
- Shell: PAS-17 form 2 (params-before-purpose, no era clause, CU-019 spelling) chosen because the artifact carries consts; CU-201's shell 4 was the consts-free alternative.
- Parse gate not run (lane forbids parsers/compilers); controller owns the A5/A6 verification.

Lane uncertainties for the reviewer: 1) Parse gate (dune exec pascard -- parse) NOT run — lane law forbids parsers/compilers; shell 2 is route-register and expected to parse, controller owns A5/A6. 2) Source TX_ID/utxoIdx are per-mint runtime picks with no literal; I pinned a 64-zero txid and index 0 as disclosed placeholders. CU-201 kept a source literal; none exists here, so the placeholder convention is the CU-019/PAS-21(3) route — controller may prefer a different instantiation story. 3) MintsExactlyOne()'s exact semantics (one token total vs one of own policy) is taken from FC04/CU-201 usage, not from a route read; the header's net-relation statement assumes the CU-201 reading. 4) I treated the min-Ada 2000000 output and CIP-721 metadata as driver-only, not policy; a reviewer could weigh whether the 2_000_000 minimum deserves a guard (no expressible form exists on this surface).
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(buyer), SignedBy(seller), SignedBy(admin). Verdict battery pairs-5.json CU-203 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 20 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Mint projection the policy needs (DIM MultisigMint AS Integer = Ctx.Mint); the gap is legs NFT1-NFT5 (mint-value projection) per the line-1 header guard.
- Purpose gap: source is a Helios `minting nft` policy; MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so the file is an all-REJECT spending-boundary record with header purpose: minting (this unit ships no artifact; see RECORDED GAP above).
- NFT1 leg inexpressible on the SPENDING shell: no minted-value access there (MINTING CONTEXT + MINTS_OWN_* inspection spells only on the minting shell per ABA-20-minting-own.abas), no current-policy-hash projection, no asset-class/value construction or equality on the locked surface.
- NFT2 leg inexpressible: no transaction-input access, no TxId/TxOutputId spelling or equality, no iteration (ABA-13); the one-shot UTxO binding is unverifiable here.
- NFT3-5 signer legs (3-of-3 BUYER/SELLER/ADMIN) not rendered: fixed-ADMIN pinning withheld under open decision FAM-2 (scalar PaymentKeyHash CONSTs attest per ABA-20-keyhash-eq.abas) and no validator-parameter spelling for interpolated BUYER/SELLER beyond bounded scans (ABA-13-foreach-ok.abas); datum relocation declined because the source policy carries no datum and relocating fixed ADMIN would change the trust model (backend signer becomes mint-time configuration).
- Off-chain remainder dropped per ABA-23 subject choice with disclosure: CIP-30 wallet selection, buyer-then-seller signing order, backend /api/getSignature admin signature, submission, 2000000-lovelace min-ADA output, 500000 max-fee and 1000000 change constants, collateral, CIP-721 label-721 metadata.
- Source trace labels "NFT1: ".."NFT5: " dropped as diagnostics with no policy effect.
- Source acceptance (record, not a claim): source accepts a mint only when all five legs hold. This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 20; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Posture choice: I rendered REJECT-all with the owed policy in comments rather than partially rendering the BUYER/SELLER legs via datum relocation, following the pinned siblings CU-201 (same repo/commit), CU-108, and CU-144 (which rejected a partial signer spelling that changes nothing about acceptance); no acceptance is claimed either way (this unit ships no artifact), but a reviewer could prefer rung (a) partial rendering. ABA-23 cross-language consistency: no sibling CU-203 artifacts existed at write time (only my .abas; a .pascard appeared from a parallel lane, untouched), so the subject choice (embedded minting policy over the off-chain signing orchestration) must be reconciled across the unit. The ADMIN key hash appears inside an apostrophe comment as provenance description (CU-201 precedent), never as a language literal.

## karda

- Minting purpose unexpressed: a minting combinator is sanctioned in the locked extension list (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired) — no entry stated, nothing exported (recorded gap stands, CU-084/CU-201/CU-108 disposition); purpose never swapped to spending; re-derivation against the landed boundary is open, not pursued in this lane.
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

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-203-karda)

- Locked rewrite landed: anyValidator with the Minting purpose cast (own policy id from the ScriptInfo; R3 purpose blocker retired). The module is refused at the MINT-SHAPE name leg: a non-literal name slot is a parse-level refusal, so `karda check` exits 1 with the located `KARD-E2801 line 104 ... expected the token name string in the mint view` (the instance token name is user-supplied per mint; no literal can be pinned). The recorded gap stays a gap; nothing is fabricated.
- Census halves are stated as code and pass the parser (single_name count_at, whole_singleton count); the FUNDING-UTXO per-input output-reference projection (ctx`tx[`inputs;`out_ref]) rides unchecked behind the refusal and would surface KARD-E2827 (the recorded-gap note's output-id unblocker; the funding pair is wallet-picked per mint).
- TRI-SIGNATURE: the ADMIN subject is the source's one true constant (b9abcf68..c27682) and is now spellable as a FAM-2 0x key-hash literal in the membership slot (stated as code; unchecked behind the refusal). BUYER/SELLER are per-mint runtime values with no spelling (KRD-12/SUB-PARAM-1; would refuse KARD-E2821 once reached). No caller-parameterized helper (CU-084 law).
- Net acceptance: the checker refuses the module, so it admits nothing; the source rule is contract prose. No weaker surrogate.

## cardalog

- Purpose: minting-purpose narrowing (would-be minting_script/1) unattested on the locked surface -> _ScriptInfo named ignore matches every well-formed V3 purpose, strictly wider than the source's minting-only gate; purpose preserved, never swapped.
- NFT1 unexpressible: no locked relation exposes the tx mint field (TxInfo field 4) or Value/AssetClass construction/equality, so the exact-one (own mph, "name", qty 1) check is a capability gap.
- NFT2 unexpressible: no locked relation exposes the tx inputs field (field 0) or TxOutputId equality, so the TX_ID#idx provenance-consumption check is a capability gap (pre-lock FC04 authority_spent/2 residual has no locked counterpart; no dead fact fabricated).
- BUYER/SELLER are mint-time parameters with no locked construct -> clauseless deployment relations buyer/1, seller/1 (CLG-19.3, CU-019 precedent); as written the entry has no solution (fail-closed) until deployment keys are supplied - an instance/trust-model deviation from the source's baked-in constants. R4-P2 sharpening (CLG-28/SUB-PARAM-1 landed, 2026-10-13): both relations' values are key hashes — SUB-PARAM-1 forbids identity literals in source AND sidecars — so no provisioned values exist in this artifact; r7 (lane 91, B4/CLOG-E3013): clauseless-called now refuses at check time, and :- param refuses at lowering (CLOG-LOCKED-ROUTE), so buyer/1 and seller/1 keep their documented declarations with explicitly empty clauses — the gated legs reject loudly with unchanged verdicts; the byte-freeze is superseded for these relations.
- Token name parameter has no cardalog call site (it feeds only the gapped NFT1 leg).
- Off-chain remainder (UTXO pick, min-Ada 2000000 output, collateral, CIP-721 metadata label 721, buyer/seller/back-end signing, submission, index.tsx:130-307) is not translated - it is tx construction, not on-chain policy.
- Net acceptance relation: weaker than the source - signer-satisfied contexts are accepted without the mint-shape, provenance, and purpose gates; no source-accepted mint is rejected.
- Locked-form artifact: accepted-pending-route per A6 - the route check was NOT run (compilers forbidden for this lane); the locked fixture itself fails today's check route per HARNESS.md baseline 2026-09-22.

Lane uncertainties for the reviewer: Two judgment calls for the senior reviewer: (1) posture - unlike CU-108 (no expressible legs, reject-all), this row HAS expressible legs (the 3-of-3 signer tests), so I took CLG-17 rung (a) guarded clauses rather than reject-all; combined with clauseless buyer/1/seller/1 the entry as written rejects every context until deployment keys are supplied - I stated the net acceptance relation (weaker than source) both for the as-written and instantiated states. (2) I treated the embedded Helios string, not the wallet flow, as the row subject (the row does contain an on-chain policy, so CLG-18 row-subject selection was not needed). Checks run: shasum -a 256 (match), token-order/comment-form/paren-balance greps. No parser/compiler run - forbidden for this lane; locked-form status accepted-pending-route (A6) is asserted, not executed.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (updated): the minting purpose has its combinator (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); the TRI-SIGNATURE leg is the sanctioned membership conjunction but its three subjects are build-time-injected 28-byte key hashes with no literal spelling (KRD-12/KRD-15(1)) and no datum relocation target on a minting policy; MINT-SHAPE's mint-view half has landed (KRD-27 scalar view; census KRD-30) while FUNDING-UTXO's per-input output-id access stays unsanctioned. Unblocks at the output-id leg; the census half has landed (KRD-30) with translation open (the R3-purposes half retired with KRD-27). R4-P2 parameterization finding: of the policy parameters (TX_ID, output index, BUYER, SELLER, ADMIN hash, token name — instance data injected off-chain via string interpolation in the source), only the output index is integer Data; TX_ID/token name are byte strings (unconsumable through the unIData channel) and BUYER/SELLER/ADMIN are key hashes — identity values are unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), so the KRD-29 channel cannot carry the load-bearing legs.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/1 rejects=1/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-203-nft-multisig_battery.py.
- Disclosure: Sidecar buyer/seller + enrolled admin fact disclosed; signature-only mint gate discloses value/outputId/purpose looseness (4 rows), 1 reject matched.

## r32 (lane 94, review r31 B2/ADDENDUM 16)
- Class: FAITHFUL, rows=6 accepts=1/1 rejects=5/5 dflt_o1_agree=True.
- Rewrite: the r29 purpose/value/input-identity gaps are closed — the head is the
  minting head minting_script/1, tx_info_mint/2 + mints_exactly_one/2 +
  tx_mint_asset/3 + the count(tx_mint/3) <= 1 census pin the exact-one
  (own policy, deployed name) NFT1 check, and tx_info_inputs/2 +
  input_authority_spent/3 pin the own-outputId NFT2 check. The token name and
  the own outref ride `:- param` deployment relations bound from the sidecar
  (SUB-PARAM-1). All four r31 over-accept rows (2 NFTs, spending purpose,
  nothing minted, foreign input) now reject on both sides; zero disclosed
  deltas remain. Residual: exactly-one-match builtin semantics (ledger-impossible
  double-spend would under-accept); exact on every reachable context.

# LIMITATIONS — CU-016-cardano-foundation-template-editable-nft

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Minting purpose dropped (LD-C3 one-purpose LINKAGE; mint invocations reject at the boundary decode): the entire mint arm — seed-UTxO one-shot at the redeemer index (MustSpendSeed, :63-67), inline-datum ref output at a script address whose credential hash equals the policy id and holds exactly one ref NFT (:73-88), exactly one ref and one user token minted (:91-100), Burn-redeemer forbids any positive mint (:101-110) — is a capability gap; the mint entry's seed TxOutRef parameter (:59) is not relocated (CBL-30(3)) since its only consumer is the dropped arm.
- User-token presence leg (MustPresentUserToken, :137-141) unexpressed: the CIP-68 name "000de140"++tokenId needs tokenId as raw bytes; FUNCTION APPEND-BYTES consumes only fixed-width PIC bytes and a fixed PIC X(n) would reject every shorter CIP-68-valid tokenId at the boundary decode (worse than the gap), so TOKEN-ID is opaque USAGE DATA (CU-008 PLAYER-2 convention) and no name operand is constructible.
- Ref-token return quantity (correctQuantity, :145-148) unexpressed: same name-construction gap.
- Burn spend arm (:162-170) fail-closed (CBL-28b): both legs — mint quantity -1 for the ref name and the user name (:166-169) — need the unconstructible names; the arm rejects all burns including source-valid ones (liveness loss; stronger than source). The source binds userNftInputIndex there but never consults it (:162); the bind is kept for shape.
- Redeemer-carried indices userNftInputIndex/refNftOutputIndex bind for shape only: every indexed probe (value-of-input/output-asset) takes a compile-time integer literal (src/cps/transform.ml usage guards), so no probe consumes them.
- correctAddress (:144) restated on the payment credential only: no address-equality probe exists, the staking credential is not compared (CU-008 recorded gap).
- Continuation proxy: the == 1 script-output census plus first-output inline read-back replaces the redeemer-named output legs — stronger where several outputs sit at the script address (the source checks only the named one), weaker where the first script-credential output is not the named continuation.
- Continuation-datum shape slack (w3-r1 F-1; same genus as reviews/w3-r1/CU-013-cardano-foundation-template-decentralize-cabol/REVIEW.md F-1): the read probes check only the inline-OutputDatum tag (src/cps/transform_v3_helpers.ml:4644-4657) and project fields without pinning the continuation datum's own Constr tag or arity — no whole-datum read probe exists in the base-pin dispatch table; three-field data-equals is whole-datum equality for the spending datum only (the LINKAGE pins its shape at the boundary decode). Recorded slack: sealed accepts a re-tagged or wider-arity continuation whose three read fields match; unsealed pins field 0 with no shape/arity/type check on the remaining fields; the source rejects all of these at .to[ReferenceNftDatum] (:150-151).
- Net acceptance relation (CBL-28): weaker than the source on the token-quantity legs, index placement, and staking-credential equality — a tx that spends the ref NFT, returns any inline-datum shell to the script address and pockets both tokens is accepted where the source's quantity checks reject; stronger on the == 1 census and the placeholder-unresolved corner (all arms reject), total on the Burn spend arm; exact on datum presence (IS OMITTED ↔ getOrFail), datum payload shape, redeemer arm selection, and the continuation's inline-datum requirement at the matched script output; on the sealed/unsealed immutability predicates exact up to the continuation datum's Constr tag and arity, which the field-read probes do not pin (bullet above); total on the minting purpose.
- Non-{0,1} isSealed tags reject ("IS-SEALED IS NOT A BOOLEAN"), matching the source's Boolean decode; the boundary itself cannot type the Boolean leaf (opaque USAGE DATA).

Lane uncertainties for the reviewer: Purpose token order: minting+spending follows source declaration order (:58 mint before :118 spend); CU-008 wrote spending+minting for its source order — controller may normalize per unit (its own r1 note). Spend-arm posture: I took CBL-28(a) — accept on the expressed core (the edit-until-sealed immutability rule, fully pinned) with the token legs gapped — following the W2-accepted CU-008 cabol form for the same template family; a reviewer preferring rung (b) (the user NFT is the design's only authorization anchor and is unenforceable here, so accepting authorizes unverified spends) can flip the Spend arm to REJECT with CU-037 SPEND wording. Scalus Boolean encoding (true=Constr 1) was verified against library source, not assumed. No parse/check run — the ask forbids running parsers/compilers; the controller verifies (A6: locked tagged-LINKAGE forms are expected to reject on the pre-lock route, accepted-pending-route).


## pascard

- Minting policy wholly unmapped: paired ref+user NFT mint with exact-quantity checks and Burn-side no-positive-mint guard (EditableNftValidator.scala:58-112) - one program per file, purposes cannot be combined (PAS-01/PAS-03)
- One-shot seed TxOutRef parameter (source :59,:67) unmapped - no validator-parameter form on this surface; datum relocation impossible without a declarable datum record
- Spend-leg user-token check inexpressible (input at redeemer index holding quantity 1 of 000de140 ++ tokenId) - Value/mint lookups, ByteString concatenation, positional input access all below the surface (PAS-15(6),(10)-(12)); branch is bare accept
- Spend-leg continuation checks inexpressible (output at redeemer index, same script address, quantityOf ref NFT = 1, inline output datum) - no output indexing, address equality, or output-datum access; branch is bare accept
- Seal policy inexpressible (sealed: whole-datum equality newDatum.toData === d; unsealed: tokenId equality) - no equality operator (only >= evidenced, PAS-15(11)) and no output-datum accessor
- Spend-validator Burn leg inexpressible (mint quantityOf = -1 for both token names) - no mint accessor; invented accessors forbidden (PAS-11)
- ReferenceNftDatum record not declared - fields tokenId: ByteString, data: ByteString, isSealed: Boolean; none declarable (evidenced field types: PaymentKeyHash, Integer only, PAS-15(10)); datum ABI (Constr 0, 3 fields) uncarried
- Redeemer constructor payloads (the index operands) dropped - no constructor-payload form (PAS-15(3)); only constructor order Spend=0/Burn=1 is preserved (PAS-18)
- CIP-67/68 label constants (hex 000643b0/000de140), token-name derivation helpers, and the 15 source error-message strings are not carried - no exercised literal form; omitted rather than fabricated (A7)
- Net acceptance relation: artifact is strictly WEAKER than the source - both branches bare accept (no reject statement on this surface, PAS-15(4)); it accepts every spending execution including all the source rejects; documented fail-open posture per PAS-19 with CU-006 Start/Bid precedent
- Parse gate NOT run by this lane (lane law L-4 - controller verifies); body forms are verbatim copies of accepted route-register forms (FC05 vault.pascard:5-27, CU-006 .pascard:37-61, CU-017 .pascard:33-59)

Lane uncertainties for the reviewer: Purpose 'spending' (over the source's mint policy) follows the accepted CU-006 precedent for the identical dual-purpose DataParameterizedValidator shape (same repo, same commit); a reviewer could argue minting is the subject since it carries the one-shot uniqueness - the choice is disclosed in the header, not silent; controller reconciles per unit. No datum record was declared because zero of three field types are declarable; a reviewer could prefer an Integer-encoded is_sealed placeholder - I rejected it as a dead field no require can read. Shell 1 (clauseless, purpose only in header) mirrors CU-006/CU-017; FC04's params-before-purpose shell 2 would be equally sanctioned. Parse gate not run by this lane (L-4); all body forms are verbatim accepted route-register forms (FC05 vault, CU-006, CU-017), so the route is expected to parse.

## adabasic

- Mint endpoint (:58-112) unrenderable: only SPENDING CONTEXT is sanctioned (ABA-20) — one-shot seed guard (:67), paired CIP-68 mint checks (:91-100), burn-may-not-mint arm (:101-110) all dropped as a purpose gap; spend rendered alone, no swap.
- Own policy id derivation from the spent output's script credential (:126-130) inexpressible: no spelling for the script's own address/policy id (ABA-08).
- Spend-arm user-token presence check (:137-141) inexpressible: no tx-input, value or quantityOf access (ABA-08, ABA-20).
- Continuation-output address/quantity checks (:143-148) and continuation inline-datum decode (:150-152) inexpressible: no output access or foreign-datum decode.
- Sealed whole-datum immutability (:155-157) and unsealed tokenId immutability (:158-160) inexpressible: the continuation datum is unreachable; net acceptance relation is strictly stronger than the source (artifact accepts nothing, stated in-artifact per ABA-22).
- CIP-68 token names (:175-180) inexpressible: no bytestring literal or concatenation spelling exists (FAM-2 open decision, ABA-16/ABA-20).
- Redeemer payload binding (userNftInputIndex, refNftOutputIndex) beyond bare constructor selection is unattested (ABA-20); the indices are dropped, constructor selection kept.
- Burn-arm mint -1 checks (:166-169) inexpressible: no mint-field access (ABA-20).
- USES ReferenceNftDatumV1 is a datum-module stand-in (fixture VestingDatumV1 pattern); no schema products resolve at this base.
- DIM local RefNftState unused after declaration — deliberate, carries the datum-required leg (:125); disclosed in the artifact comments.
- Parse route (dune exec adabasic -- parse) NOT run: forbidden by this lane's work order; A5/A6 route verification is the controller's.

Lane uncertainties for the reviewer: Three convention choices a reviewer may re-spell, all following accepted W2 precedent: (1) purpose token says 'spending' (CU-012 pattern for dual spend+mint Scalus files) — a one-token edit if the controller prefers a dual value; (2) USES ReferenceNftDatumV1 is a campaign datum-module stand-in naming the source's own datum type, since no schema products resolve at base 2c2700dc; (3) the DIM local RefNftState is deliberately never referenced afterward — it carries the source's datum-required leg (:125), the only expressible policy leg, and this is disclosed in-artifact. Parse route not run: the work order forbids running parsers; locked-surface conformance is argued from the fixture, the Phase 8 authority (LD-A3/LD-A4/FAM-2 quoted verbatim, read this session), and the style guide only.

## karda

- Minting endpoint has no locked statement: no minting combinator in the frozen extension list (KRD-15(2)); no minting entry stated or exported (CU-084/CU-201 disposition); obligations kept as header contract, not code.
- SpendRedeemer dispatch (Spend/Burn) inexpressible: the combinator passes no redeemer (KRD-15(4)); a redeemer-blind body is unsound, so no spend leg is enforced.
- Indexed input/output traversal and per-token value quantityOf views unsanctioned (KRD-15(5)/(6)): user-token presence and continuation-output checks kept as contract.
- tx.mint view unsanctioned (KRD-15(6)): burn legs (mint exactly -1 per token name) kept as contract.
- Branch on datum.isSealed (SealedNftImmutable vs TokenIdImmutable) has no locked form (KRD-07); whole-datum equality needs the unreachable continuation datum.
- CIP-68 token-name construction (label ++ tokenId over hex 000643b0/000de140) inexpressible: no byte-string concat operation and no frozen byte-literal spelling (KRD-12 class).
- Seed TxOutRef validator parameter (DataParameterizedValidator) recorded as a gap, not relocated to the datum record (KRD-19: relocation would reshape the datum; its only consumer sits in the inexpressible minting half; the spend endpoint's param copy is unused).
- isSealed Boolean field has no single-tag constrType spelling; the datum module owns that field's spelling (CU-006 highestBidger precedent).
- Net acceptance relation vs source: strictly stronger - this artifact rejects every transaction (KRD-17(b) fail-closed); the source's owner-proof by user-NFT possession has no signature-check surrogate.
- Syntax route not run per the ask (no builds/parsers); artifact is accepted-pending-route (A6), controller re-verifies at the wave integration gate.

Lane uncertainties for the reviewer: ReferenceNftDatumV1 follows the accepted CU-042/CU-006 convention: the module is the product datum library's implementation contract and does not exist as a file in this repo; the header describes its shape per the EscrowDatumV1 pattern. Boolean datum-field encoding (true = Constr 1, false = Constr 0), per Scalus `ToData[Boolean]` and the Plutus `Bool` encoding; no accepted karda artifact attests a Boolean datum field, but that spelling is verified against library source, not assumed. The syntax route was not run: the ask forbids builds/parsers, and the style guide's verification note records the base-commit route rejects the locked surface anyway - A6 accepted-pending-route applies, controller re-verifies at the wave gate. The unit directory also contains CU-016-...abas, written by the parallel adabasic lane at 15:24; I did not create or touch it.


## cardalog

- Minting endpoint (scala:58-112) unstatable: locked head schema attests only spending_script (family_vesting_claim.clog:14); no minting-purpose clause exists — fail-closed where the source conditionally accepts (CLG-17(b)).
- Spend leg fail-closed: indexed user-token input presence (137-141), continuation ref-NFT return to script address (143-148), inline continuation datum (150-152), and sealed-immutable/tokenId-immutable comparisons (154-160) have no attested relations (CLG-15).
- Spend-side Burn leg fail-closed: tx mint field unexposed; required quantityOf == -1 for both token names (162-169) inexpressible.
- CIP-68 token-name derivation (labels 000643b0 reference / 000de140 user ++ tokenId, scala:176-180) unexpressible: no byte-string concatenation; labels documented in header only.
- Seed TxOutRef validator parameter has no locked construct; not relocated into the datum (would reshape ReferenceNftDatum and change policy) and no deployment fact fabricated (CLG-19.3) — recorded gap.
- Redeemer payloads (seedIndex, refNftOutIndex, userNftInputIndex, refNftOutputIndex) bind in no head pattern: they feed only gapped indexed lookups (CU-019 redeemer-payload precedent).
- Net acceptance relation: strictly stronger than the source — exported editable_nft_spend/1 has no clause, accepts nothing; every source-accepted transition (one-shot mint, owner edit before sealing, paired burn) is rejected.
- Source fail-message diagnostics (scala:183-197) have no surface representation; rejection is message-less ordinary failure — presentation-only deviation.
- Accepted-pending-route (A6): locked forms and datum schema modules are not resolvable by today's dune check route (HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE); no parse/build run per lane law — controller verifies.
- No traversal_bound declared: source has no signer/deadline/time-fence and tx_signer/2 is never called (unused bound is a located error, LD-D2).

Lane uncertainties for the reviewer: Dual-endpoint posture resolved by cardalog precedent (CU-037/CU-084/CU-201: one export, spending half stated, mint fail-closed); the karda sibling of this unit independently reached the same story (spending half, reject-all body), so the unit tells one policy story. purpose token spelled minting+spending per cardalog precedent while the sibling wrote spending/minting — controller may reconcile token order unit-wide. Datum module name reference_nft_datum_v1 / constructor reference_nft_datum/3 follows the *_datum_v1 family convention (escrow_datum_v1, proxy_datum_v1, factory_datum_v1); the product library does not exist at base commit, so its exact spelling is the controller's to confirm. Tag-fact-without-consumer form follows CU-017 deposit_tag.

# LIMITATIONS — CU-203-nft-multisig

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the Helios mintScript policy (index.tsx:177-196) is restated on the original wire shape. The source's per-mint template parameters are CBL-41 SCRIPT-PARAMETERS in a fixed order (OUT-REF, BUYER, SELLER, NFT-NAME), supplied at compile time from the deployment sidecar `CU-203-nft-multisig.params.json` (Plutus Data CBOR per entry); ADMIN is the source's own hardcoded constant. The Wave 3a placeholders (VALUE SPACES buyer/seller/name and the all-zero SELECT UTXO-REFERENCE stand-in) are retired.
- NFT1 (index.tsx:188, whole-Value equality) is a census over the mint Value: exactly one top-level policy entry and it is the current policy, exactly one token name under it, that name is whole-Data equal to NFT-NAME (so names of any length compare exactly, no PIC X(32) padding), and its quantity is 1. Extra names, a co-minted foreign policy, an empty mint, a burn and a wrong or prefix/extended name all reject.
- NFT2 (189-191, `tx.inputs.any(output_id == outputId)`) scans the spent inputs and compares each out-ref with OUT-REF by whole-Data equality (txid and index); at least one hit is required, extra unrelated inputs and a funding input in any position are accepted.
- NFT3-5 (192-194): VALIDATE SIGNATURE for BUYER, SELLER (bytes decoded from the parameters) and the ADMIN constant; extra signers are accepted, each missing one rejects.
- The redeemer (empty ConstrData(0, []), index.tsx:206-209) is never read, so any redeemer is accepted as in the source; non-minting purposes reject at the tagged LINKAGE boundary (MINTING-INFO TAG MINTING). The source's NFT1:..NFT5: `.trace` labels are dropped (no acceptance effect); the off-chain driver (wallet, tx assembly, metadata, signing) is not on-chain policy and is not translated.
- Net acceptance relation: FAITHFUL. 21-row wire battery (4 accepts, 17 rejects, approved pluc, default and -O1) matches the original verdict on every row, no gap rows. Sidecar instance: one-shot out-ref aa*32#0, BUYER 0x11*28, SELLER 0x22*28, name `nft1`.

## pascard

- Lane w3d2 (FAITHFUL, Wave 3d-2): the retired refusal is replaced by the Helios minting policy itself (index.tsx:168-196). The five per-mint values the dApp splices into the script text ride as typed script parameters valued from the deployment sidecar r37-batteries/CU-203.params.json (RefTxId and RefIdx name the consumed output, Buyer and Seller are the two key hashes, TokName is the utf8 token name; index.tsx:142-143,170-175,183); ADMIN is the source literal (index.tsx:144). NFT1 (index.tsx:188) is exact: one flattened mint entry in total and that entry is one unit of TokName under the own policy. NFT2 (index.tsx:189-191) is AuthoritySpent over (RefTxId, RefIdx); NFT3 to NFT5 (index.tsx:192-194) are the three SignedBy conjuncts; the redeemer is never read (index.tsx:212). Battery r37-batteries/CU-203.json value-proves 19/19 rows at default and -O1 with the pinned pluc (4 accepts, 15 rejects, zero disclosed divergences). The retired placeholder values, the zero-txid literal and the MintsExactlyOne approximation are gone. The dApp wallet/UI/metadata/collateral layers and the NFT1-NFT5 trace labels have no on-chain content and are not translated. Disclosed out-of-battery corner: Helios Value equality would treat a zero-quantity mint entry as equal to an absent one; the ledger never carries zero-quantity mint entries.
- (retired form, superseded w3d2) Lane l88 r27 (batch E4, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP: Fail-open (single-token mint of another name passes NFT1); located refusal, no artifact ships
- (retired form, superseded w3d2) Honest guard MintedEqualsExactlyOneUnitOfPolicyNameAsset: NFT1 demands minted == AssetClass(mph,name),1; MintsExactlyOne does not pin the name and policy identity is inexpressible (PAS-15(12)). [CAP:MINT]
- (retired form, superseded w3d2) Admin signature leg (NFT5 index.tsx:194) stays expressible; the name/policy legs trip the refusal.
- (retired form, superseded w3d2) Battery refs: CU-203.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-203.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3d2) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3d2) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3d2) Minted asset identity unpinned: source demands exactly 1 unit of AssetClass(own policy, utf8(name)) (index.tsx:181-188); MintsExactlyOne() is the expressible subset (PAS-15(12) Value ops; PAS-11 forbids invented mint accessors) — the artifact is strictly weaker on this leg at matched instantiation.
- (retired form, superseded w3d2) TX_ID/utxoIdx are runtime-injected with no literal in the source (index.tsx:170-172); translated as disclosed instantiation placeholders: inline 64-zero txid and index 0 (PAS-21(3)); as written the artifact accepts nothing (vacuously stronger subset).
- (retired form, superseded w3d2) BUYER/SELLER are bech32-derived runtime pkhs (index.tsx:142-143); 56-zero placeholder consts, not source values (PAS-21(3)); datum relocation is unavailable under the minting purpose.
- (retired form, superseded w3d2) Off-chain driver layers (wallet connect/signing UI, min-Ada 2000000 output construction, CIP-721 label-721 metadata, collateral picking, buyer/seller/back-end signing flow) have no on-chain content and no PasCard form; untranslated, unfabricated.
- (retired form, superseded w3d2) Source trace labels "NFT1:"-"NFT5:" have no trace form on the locked surface; dropped as cosmetic.
- (retired form, superseded w3d2) 3-of-3 signer conjunction spelled as three separate SignedBy requires; FC03 CountUnique threshold idiom intentionally not used (source is && of exactly three signers, not m-of-n).
- (retired form, superseded w3d2) Shell: PAS-17 form 2 (params-before-purpose, no era clause, CU-019 spelling) chosen because the artifact carries consts; CU-201's shell 4 was the consts-free alternative.
- (retired form, superseded w3d2) Parse gate not run (lane forbids parsers/compilers); controller owns the A5/A6 verification.

Lane uncertainties for the reviewer: 1) Parse gate (dune exec pascard -- parse) NOT run — lane law forbids parsers/compilers; shell 2 is route-register and expected to parse, controller owns A5/A6. 2) Source TX_ID/utxoIdx are per-mint runtime picks with no literal; I pinned a 64-zero txid and index 0 as disclosed placeholders. CU-201 kept a source literal; none exists here, so the placeholder convention is the CU-019/PAS-21(3) route — controller may prefer a different instantiation story. 3) MintsExactlyOne()'s exact semantics (one token total vs one of own policy) is taken from FC04/CU-201 usage, not from a route read; the header's net-relation statement assumes the CU-201 reading. 4) I treated the min-Ada 2000000 output and CIP-721 metadata as driver-only, not policy; a reviewer could weigh whether the 2_000_000 minimum deserves a guard (no expressible form exists on this surface).
- (retired form, superseded w3d2) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(buyer), SignedBy(seller), SignedBy(admin). Verdict battery pairs-5.json CU-203 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.

## adabasic

- FAITHFUL (Wave 3d-2 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Nft MINTING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2107]) is replaced. The Wave 3d-2 battery has 13 original-shaped rows: 2 accept/accept, 11 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- NFT1 (index.tsx:188) is whole-Value equality: the artifact counts every mint entry and requires exactly one entry that is (own policy from `Ctx.Subject`, `NftName`, 1) — co-minted extras, foreign policies, wrong names, wrong quantities and burns reject exactly as the source's `==` rejects them. NFT2 (:189-191) is a funding-input scan (`IN_TXID`/`IN_INDEX` against the `OwnTxId`/`OwnIdx` deployment params, SUB-PARAM-1 sidecar); extra unrelated inputs are accepted, as the source `any` also accepts them. NFT3-5 (:192-194) are the `Buyer`/`Seller` signer gates plus the source `ADMIN` constant (`CONST Admin`, index.tsx:144), which stays a typed constant. The redeemer (empty `Constr 0 []`, :206-209) is never read and there is no datum; any other purpose fails the MINTING dispatch.
- The off-chain flow (wallet UTXO picking, collateral, tx assembly and submission, :130-167, :210-352) is host/wallet code with no on-chain counterpart and is not translated.

## karda

- Wave 3d (open-world re-expression): `PlutusV3.minting[Unit; nft]` with the exact-one-mint leg over the flattened mint (`tx.mint.qty` under `tx.mint.pol`/`tx.mint.tok`), the anchor-output fold over the flattened inputs (`tx.in.txid`/`tx.in.ix`) and the three signature membership folds over `tx.sigs`. The rendered subject is the helios `minting nft` template (index.tsx:168-194).
- Leg NFT1 (index.tsx:188): the flattened-mint point query `+/ tx.mint.qty * (tx.mint.pol = own) * (tx.mint.tok = tokName)` equals 1, with the same missing-pair-is-zero reading, for the instance token name "TKN" (0x544b4e), one artifact per deployment, the same per-instance property the source gets from its `name` variable (index.tsx:181-184).
- Leg NFT2 (index.tsx:189-191): at least one spent input has the anchor output id (the source's `any`). The anchor is the instance pair (anchorTx 32-byte 0xaa literal, anchorIx 0), one artifact per deployment, the same per-instance property the source gets from its outputId variable (index.tsx:172).
- Legs NFT3-NFT5 (index.tsx:192-194): the buyer, the seller and the admin all sign. Here those are the instance literals buyer/seller/admin (28-byte key-hash literals), one artifact per deployment, the same per-instance property the source gets from its buyerPkh/sellerPkh/adminPkh variables (index.tsx:175-177).
- Redeemer: the template attaches the unit redeemer (new ConstrData(0, []), index.tsx:212), so the Unit redeemer codec decodes Constr 0 [] and any other redeemer shape rejects on both sides.
- Non-minting purposes: the minting combinator refuses Spending ScriptInfo, as the template is a minting script only (index.tsx:168).
- Off-chain page decisions (lovelace floors, CIP-721 metadata, signing flow) are transaction construction, not script policy, and are not translated; the trace labels are dropped: no reject channel exists on this surface.
- Net acceptance relation: FAITHFUL. 9-row constructed original-shaped battery, 1 original accept, 8 original rejects, 9 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree under the pinned pluc.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

Lane uncertainties for the reviewer: License: MIT (pinned snapshot). Reviewer: queued, never self-accept. Source hash verified this session (fetch-manifest sha256 verified). The battery args are constructed in the original V3 ScriptContext encoding (from the sibling CU-134 template shape) with instance values fixed per the template's parameters; the row verdicts are read from the template legs (index.tsx:188-194).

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

## karda-r36 battery (Wave 3d, 2026-12-08)

- Re-expression battery: 9-row constructed original-shaped, 1 original accept, 8 original rejects, 9 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-203-nft-multisig.log). Claim: FAITHFUL.
- The locked-surface gap records above (minting unexpressed, per-input output-id access unsanctioned, key-hash literals unsanctioned) are superseded: the open-world surface lands the minting combinator, the input txid/ix columns, the signatories column and byte-literal instance parameters. The v0.1.0 route no longer exists.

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

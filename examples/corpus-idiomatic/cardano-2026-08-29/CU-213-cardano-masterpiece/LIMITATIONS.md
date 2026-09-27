# LIMITATIONS — CU-213-cardano-masterpiece

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Mint entry (init) unrenderable at the LD-C3 purpose boundary — all genesis legs (exact-mint equality 111-117, nursery/root output shapes 124-140, genesis CID honesty 146-152, ver/metadata pins 154-158) dropped; every mint rejects at boundary decode.
- State-token custody legs (genuine root/leaf/nursery marker amountOf checks, source 186/218/274/356/373/383) have no probe — per-asset amounts at a script address are unreadable; continuity is structural only, so a forged state chain deposited at the address without script involvement is editable/committable (deepest weakening).
- commit's leaf-sync legs (source 204-235): redeemer-carried ref indices vs compile-time-literal probe indices, missing reference-input value probe for the leaf marker (218), and the strict-ascending position discipline are not restated; WS-COMMIT-REFS kept for shape (CU-024 convention).
- edit's stewardship legs (source 294-307): rectName canonical-decimal asset-name formatting (rect.pebble 51-90, CBL-25 encoder family), the reference-input NFT lookup, and the holder-signer requirement (305) are not restated; compensated by disclosed strengthening — isValidRect bounds and the sorted/disjoint cursor rule (327).
- CIP-68 image CONTENT leg (157/248): the base32 URI body (ipfs.pebble 89-122) is inexpressible (CBL-25 encoder family); only key presence and the 7-byte ipfs:// prefix are checked; the CID guarantee is carried by the datum rawCid leg (238).
- hatch: marker conservation (352-390) and the continuation-nursery nextIdx datum (384-386) are unverifiable (no per-asset value probe, no second-output read probe); compensated by the explicit nextIdx 0..83 bound.
- Rect-list walk bounded by the declared WS-MAX-RECTS=32 policy limit (source walk is unbounded); a 33rd rect rejects fail-closed, never truncates.
- bmpHeader param relocated to PIC X(1078) VALUE SPACES placeholder (CBL-30(3)); header length pinned to 1078 where the source allows a dynamic ~1078-byte header, and all dag-pb framing constants assume 1078 — other lengths reject; an unresolved placeholder fails every commit (fail-closed).
- stewardshipContractHash and genesisUtxo params are not relocated — their only consumers are themselves-gapped legs (CU-016 convention).
- Census counts and the one-script-input requirement strengthen the source: they count all outputs at the address rather than token-filtered lists, and enforce the one-leaf-per-tx design comment (25-27) as a hard check.
- commit pins metadata name/mediaType to constants instead of equality with the old datum's values — equivalent on all source-valid histories (every commit preserves them), stricter only on an invalid-genesis history.
- leafsCids length==84 IS enforced (fixed-bound walk with short/long rejects, restating source 197); dynamic list traversal in general remains the CBL-25 gap this contract mostly circumvents via its fixed geometry.

Lane uncertainties for the reviewer: Redeemer/state tag numbering beyond RootNft=0 (pinned by the source at masterpiece.pebble 18-19/163-165) is inferred from Pebble declaration order: commit=0/edit=1/hatch=2, LeafNode=1, Nursery=2; the source never prints those tags. The read probes key on the first script input/output at WS-OWN-HASH; I verified their walk semantics in src/cps/transform_v3_helpers.ml (read_input_datum_field_lookup 2421, count_outputs_at_script_lookup 2891) but exactness rests on the artifact's census==1 requirements. MOVE FUNCTION raw-bytestring binds follow test_call_cps.ml:965-985 and FC05; the serialise-emptiness probe (first CBOR byte 0x80) is reasoned from SERIALISE-DATA, not executed. No parse or build was run — the lane forbids it; the controller verifies.

## pascard

- commit/edit/hatch spending entries are untranslated: no artifact text accepts in their place, and every spending invocation of this script rejects structurally via the minting purpose clause (fail-closed for the three state-machine legs).
- Param genesisUtxo: TxOutRef has no surface form on a minting endpoint (no datum to relocate to): rendered as the disclosed 64-zero-TxId / index-0 placeholder inside AuthoritySpent; deployment must substitute the real genesis reference (PAS-21(3) analog).
- Exact mint map (84 unnamed leaf markers + (100)masterpiece + (222)masterpiece under the own policy) is inexpressible: Value construction/comparison is PAS-15(12), PAS-11 forbids an expected-mint comparison.
- MintsExactlyOne() deliberately not reused: the source mints 86 units under the policy, so the guard would reject the source's own genesis transaction (CU-104 precedent).
- Genesis output-datum honesty checks (nursery Nursery{nextIdx:0} with all 84 markers; root RootNft datum = CIP-68 Constr 0 [metadata, version, extra]; 3-key metadata name/image/mediaType; version=1; leafsCids = 84 x all-white-chunk CID; rawCid = whole-image CID) are inexpressible: no output scan (PAS-12), no Option/map lookup (PAS-15(8)), no byte hashing/concat.
- CID arithmetic (cidV1Raw, wholeImageCid, cidToIpfsUri, replicateByte two-half chunk build, wholeImageCidOf sizes list) is inexpressible: no functions (PAS-15(7)), loops (PAS-15(6)), or byte primitives; helper modules outside the pinned path.
- commit's leaf sync (reference-input reads, ascending leaf-index cursor, strict-ascending/no-duplicate rule, per-position CID replacement, metadata carry-over equality) is inexpressible: no reference-input, list, or loop forms; the entry is permissionless so no signer evidence exists to render.
- edit's stewardship guard (each named rect's Stewardship NFT under parameter stewardshipContractHash in a reference input whose pub-key holder signed; script-held stewardship cannot edit) is inexpressible: no ref-input/credential/signer-membership forms; the parameter is unconsumed, nothing fabricated.
- edit's byte-level rect walk (half-open [x0,x1)x[y0,y1) rects over 12 rows of 1008 px, bytes outside owned rects byte-equal) is inexpressible: no byte slicing, lists, or loops (PAS-15(6),(11)).
- hatch's marker conservation and index-ordered one-leaf-per-tx peel (1 + (remaining-1) accounting, last-hatch single-output branch) is inexpressible: no output-scan or list forms.
- Redeemer payloads (genesisUtxoIdx: int; commitRefIdxs: List<int>; stewardRects: List<Coordinates>) have no binding form on this surface: the redeemer stays unconstrained (PAS-13 method-predicate surface only).
- Token-name and metadata byte-string literals (CIP-67 labeled (100)/(222) masterpiece names, empty leaf marker name, metadata keys, display name, media type) have no byte-string const form on this surface.
- AuthoritySpent pins the genesis reference by membership among spent inputs, not by input position: the source's positional pairing inputs[genesisUtxoIdx] is dropped with the unrelocatable index pairing (the pinned TxOutRef itself is preserved).
- Source header comments are stale (1024x1024, 128 leaves, 8 rows/leaf, 8192 B chunks) against the code constants (84 leaves, 12 rows/leaf, 1008 px, 12096 B chunks): the artifact follows the code constants.
- Net acceptance relation vs the source: neither weaker nor stronger - the minting leg is weaker (genesis txs with wrong mint shape or datums are accepted here), the spending legs are stronger (all commit/edit/hatch invocations reject; the source accepts its valid ones).
- bmpHeader parameter (~1078-byte immutable BMP header) is unconsumed: its only source use is the inexpressible CID computation.

Lane uncertainties for the reviewer: Stale source comments (1024x1024 canvas, 128 leaves, 8 rows/leaf, 8192 B) contradict the code constants (84 leaves, 12 rows/leaf, 1008 px, 12096 B); I followed the code constants - the true geometry is the author's to confirm. Pebble entry-dispatch semantics (how four entries share one script address; how redeemers select them) are not derivable from the pinned file; treated as four independent entries. Imported helpers lib/ipfs.pebble and lib/rect.pebble are outside the pinned path; cidV1Raw/cidToIpfsUri/wholeImageCid/rectName behavior inferred from usage and comments only. AuthoritySpent pins the genesis reference by membership, not input position; placeholder index 0 assumes the deployer's genesisUtxo carries output index 0. Parse gate NOT run - the ask forbids running parsers; the controller verifies. Hash check WAS run and matched.

## adabasic

- Minting entry mint init (103-161) has no sanctioned boundary — only SPENDING CONTEXT is locked (LD-A3, ABA-20); the leg is carried by the header record, never re-headed as spending (purpose preserved).
- Per-leg redeemer payloads (commit's List<int> ref indices, edit's List<Coordinates> rects, hatch's unit) cannot be bound — only the bare LD-A4 SELECT CASE REDEEMER selection is sanctioned (ABA-20).
- The three state datums RootNft/LeafNode/Nursery (165-168, 253-256, 342-343) have in-file struct shapes; in-file type declarations are pre-lock-only and no single datum module stands for all three — no USES/DIM declared, datum decode recorded as a gap.
- Contract parameters stewardshipContractHash, genesisUtxo, bmpHeader (93-95) have no parameter construct, no decoded datum to relocate into (ABA-24(3)), and no constant-literal spelling (ABA-16/FAM-2) — recorded, not instantiated, nothing fabricated.
- All context reads the policy needs — tx inputs/outputs/refInputs, mint value, output datums, resolved addresses/values, requiredSigners — are unexposed (ABA-08: only Ctx.Signers/Ctx.ValidityStart); the edit signer check derives the key from a reference-input address credential, also unexposed.
- Iteration gapped (ABA-13): commit CID cursor walk (204-235), stewardship rect walk (294-307), per-row pixel gap walk (314-335), 84-element CID list construction (78-82).
- No list/map/bytes operations or bytestring literals (ABA-16): cidV1Raw/cidToIpfsUri/wholeImageCid, bytes slice/concat/length, replicateByte, LinearMap.lookup, CIP-67/68 name literals — whole-image CID accounting and exact-mint/value checks untranslatable.
- Posture: every leg fails closed (ABA-22 rung b); net acceptance relation strictly stronger — the artifact accepts nothing the source conditionally accepts.
- Observation, no deviation: the source's prose header (lines 1-38: 128 leaves, 8192-byte chunks, 1024x1024) contradicts its pinned constants (43-46: 84 leaves, 12096-byte chunks, 1008x1008); the constants govern all code and the artifact records the constants.
- Source helpers lib/ipfs.pebble and lib/rect.pebble (imports at 40-41) sit outside the pinned path; recorded from main-file usage, not translated.
- Parse check not run: the ask forbids running parsers/builds/compilers; route verification (dune exec adabasic -- parse) is controller-owned.

Lane uncertainties for the reviewer: Three judgment calls for the reviewer: (1) No USES/DIM declared — the pebble predecessor CU-212 used a single stand-in datum module, but this source has THREE distinct state datum shapes and no single module can stand for all three, so I followed the CU-095/CU-051 no-schema precedent and recorded the decode as a gap; a reviewer could prefer a stand-in for one shape. (2) Header `purpose: minting+spending` follows CU-051's exact precedent for dual-purpose contracts. (3) The source's prose header (lines 1-38: 128 leaves, 8192-byte chunks, 1024x1024) contradicts its own pinned constants (43-46: 84 leaves, 12096-byte chunks, 1008x1008); I treated the constants as the policy (they govern every check) and recorded the discrepancy as an observation, not a deviation. Parse was not run — the ask forbids running parsers/compilers; the style-guide verification protocol (parse command + diagnostic log) is controller-owned.

## karda

- MINTING endpoint init (masterpiece.pebble:103-161) has no render: no minting combinator exists on the locked surface (KRD-15(2)); its exact-mint (:113-117), nursery/root output (:119-158), and genesis-CID (:146-152) checks additionally need unsanctioned mint/value/output/byte views — no minting entry registered (CU-084/CU-201 posture).
- LeafNode.edit (:264-336) dropped: stewardship-holder signature checks need reference-input traversal (:301-305), pixel-gap enforcement needs std.bytes.slice byte equality (:328-334), CID integrity needs cidV1Raw (:289) — all unsanctioned; no render under the one-file interlock.
- Nursery.hatch (:345-391) dropped: marker-count and continuing-nursery checks need value/inline-datum output views (:356-386); the 12096-byte all-white chunk has no literal spelling (:69-72, KRD-15(1)).
- Subject choice: RootNft.commit rendered as the artifact's spending policy (the CIP-68 anchor); edit/hatch/init are disclosed dropped paths — sibling languages should reconcile the subject (KRD-18 discipline).
- Transposition: the source pins version==1 on the genesis (:154) and CONTINUING (:244) root datum; the artifact asserts it on the SPENT datum (implied by the source's chain of custody) — recorded deviation.
- Fail-closed posture (KRD-17(b)): the policy ends 0b and rejects every commit; net acceptance relation against the source strictly stronger — accepts nothing the source accepts and nothing it rejects.
- Datum module MasterpieceDatumV1 is documented in the header, not emitted (one-file interlock): RootNft field spellings beyond the attested PubKeyHash/POSIXTime family (bytes->bytes map, bare int, bytes, List<bytes>, nested RootState record) are module-record gaps.
- Parameters stewardshipContractHash/bmpHeader/genesisUtxo (:93-95) have no locked construct; datum relocation would change the policy and no identity/bytes literal spelling exists (KRD-19(3), KRD-15(1)) — recorded gap, nothing embedded.
- Redeemers (commitRefIdxs for commit, stewardRects for edit) never reach the locked policy (KRD-15(4)/(6)); the commit index walk (:204-235) and rect walk (:299-332) are unstatable.
- Source's own header comments (:1-38: 128 leaves, 1024x1024, 8 rows/leaf, 8192-byte chunks) contradict its code constants (:43-46: 84 leaves, 1008 wide, 12 rows/leaf, 12096-byte chunks); the artifact follows the code constants — moot for the rendered leg but recorded.
- No foreign imports: lib/ipfs.pebble helpers (cidV1Raw, cidToIpfsUri, wholeImageCid, :40) and lib/rect.pebble rectName have no locked counterpart (A3); whole-image CID recomputation and rect-name formatting are unstatable.
- Token-name constants — CIP-67 labeled (100)/(222) names and the empty leaf-marker name (:48-59) — are bytes literals with no locked spelling (KRD-15(1)); their on-chain presence checks (:186,:218,:274,:356) are additionally unsanctioned value views.

Lane uncertainties for the reviewer: Route check NOT run: the ask forbids running the parser/compiler; per the style guide's verification note the campaign-base route rejects locked forms anyway, so the artifact stands accepted-pending-route (A6) and the controller re-verifies at the wave integration gate. datum`version is read as an arbitrary-precision integer (POSIXTime family); its concrete bare-integer module spelling is an implementation-contract gap (CU-211/CU-144 precedent) — if the product datum library spells int fields differently, the guard needs re-spelling. Subject choice (RootNft.commit over edit/hatch/init) should be reconciled with sibling languages per KRD-18 discipline; sibling CU-213 lanes were not found in examples/corpus-idiomatic at write time. License recorded unknown per the ask. Artifact sha256 b733238beef2086612ec866de42f9984486052ed2ad6807721b9ff7ea6b9e928.

## cardalog

- Whole-policy reject-all posture (CLG-17b): the artifact accepts nothing; net acceptance is strictly stronger than the source — every honest genesis/commit/edit/hatch rejects here.
- Minting-purpose head constructor (would-be minting_script/1) is unattested on the locked surface — the init leg's purpose gate is unmappable (CU-005/CU-084/CU-201/CU-050/CU-052 recorded disposition).
- Exact mint-value equality (tx.mint toData over 3 token quantities, source lines 113-117) — no tx-mint/value relation exists.
- Genesis-utxo consumption by input index (source line 108) — no tx-input relation or positional indexing.
- Own-address output scans with exactly-one filters (source lines 125-140, 189-193, 278-285, 365-368) — no tx-output relation.
- Inline-datum decode of continuing outputs (source lines 139, 194, 283, 374, 384) — no output-datum access.
- CID/IPFS byte algebra (cidV1Raw, cidToIpfsUri, wholeImageCid, replicateByte, bytes.concat/slice/length; source lines 40-41, 69-89, 146-152, 237, 289, 328-334) — no byte/hash builtins.
- CIP-68 metadata map pin (3 keys, pinned name/image/mediaType bytes, version==1, unchanged name/mediaType on commit; source lines 55-59, 154-158, 244-248) — no map relation.
- Stewardship chain: rectName asset-name formatting, reference-input token lookup, address PubKey decode, requiredSigners membership (source lines 294-307) — no ref-input/credential/signer-set relations; tx_signer/2 has no ground key call site.
- Per-row byte-slice equality walk over half-open rects (source lines 314-335) — no byte-slice, arithmetic, or list-cursor forms.
- Hatch marker conservation and arithmetic (remaining-1, nextIdx+1; source lines 355-390) — no value or arithmetic relations.
- Redeemer payloads (int, List<int>, List<Coordinates>) — redeemer-pattern clause heads unattested (CLG-15); the tags are kept as facts only.
- Parameters stewardshipContractHash/genesisUtxo/bmpHeader are deployment-fixed with no cardalog call site; no hex literals fabricated (CLG-19.3).
- State datum schemas are recorded in the header only; no datum module is imported because no clause consumes one (CU-084/CU-052 precedent).
- Source-internal drift: stale file-top comment (1024x1024/128 leaves/8KB chunks) vs governing constants (1008/84/12096, source lines 43-46; MAINNET.md:18) — the constants were followed.
- Locked-form artifact accepted-pending-route (A6): today's check route rejects the locked surface (HARNESS baseline 2026-09-22); this lane ran no compiler per the work order — the check named for the route was therefore not run, not passed.
- License unknown — no LICENSE file or license declaration anywhere in the pinned repo tree (checked by find/grep this session).

Lane uncertainties for the reviewer: Redeemer/datum numbering is pinned by the repo's own offchain ABI module (offchain/contracts.ts:176-229) and its website duplicates (website/app/lib/chain.ts:177-195, masterpieceRoot.ts:112-128), not by a pebble-compiler spec; all copies agree. The file-top comment (1024x1024, 128 leaves, 8KB chunks) contradicts the code constants (N_LEAFS=84, LINE_LENGTH=1008, CHUNK_SIZE=12096, source lines 43-46); I followed the constants, corroborated by MAINNET.md:18 and offchain/contracts.ts CHUNK_SIZE. License: no LICENSE file, package.json or README license line exists in the pinned tree — 'unknown' as the ask gave. No check/compile route was run by this lane (the ask forbids running parsers/compilers; the controller verifies), so accepted-pending-route status per A6 rests on the style guide's HARNESS.md baseline 2026-09-22 record, not a re-execution.

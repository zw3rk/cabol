# LIMITATIONS — CU-213-cardano-masterpiece

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3f (lane w3f-cu-213-cabol, 2026-12-09): artifact byte-identical (genesis legs at the LD-C3 boundary). Battery extended 2 -> 5 rows, all verified with the approved pluc at default and -O1 (10/10 observed == expect_cabol: 0 accept, 3 reject/reject, 1 gap, 1 purpose). The 3 new wire REJECT rows pin the datum gate and the state/redeemer dispatch. Class stays RECORDED GAP.

- Mint entry (init) unrenderable at the LD-C3 purpose boundary — all genesis legs (exact-mint equality 111-117, nursery/root output shapes 124-140, genesis CID honesty 146-152, ver/metadata pins 154-158) dropped; every mint rejects at boundary decode.
- State-token custody (source 186/191-193/274/278-282/356/365-368/373/383) IS enforced: sum-input-value-at-script / sum-output-value-at-script (registered at the campaign base commit; current tree src/cps/transform.ml 3617/3625; the CU-007/CU-131 idiom) fold the (policy, name) amount across all inputs/outputs at the script address — == 1 for the spent root (186) and leaf (274) markers and their continuing outputs (191-193, 278-282), == remaining for the nursery input (356), and == remaining on hatch outputs (373's ==1 + 383's ==remaining-1 restated only as the conservation sum 1 + (remaining-1), not per output). Remaining custody gap: the reference-input value probe (218) is genuinely absent from the registry, so the leaves commit REFERENCES are not custody-checked.
- commit's leaf-sync legs (source 204-235): redeemer-carried ref indices vs compile-time-literal probe indices, the missing reference-input value probe (218), and the strict-ascending position discipline are not restated; the redeemer payload is bound but feeds no probe (CU-024 convention).
- edit's stewardship legs (source 294-307): rectName canonical-decimal asset-name formatting (rect.pebble 51-90, CBL-25 encoder family), the reference-input NFT lookup, and the holder-signer requirement (305) are not restated; compensated by disclosed strengthening — isValidRect bounds and the sorted/disjoint cursor rule (327).
- CIP-68 image CONTENT leg (157/248): the base32 URI body (ipfs.pebble 89-122) is NOT IMPLEMENTED — a recorded policy gap, not an expressibility claim: INDEX-BYTES, QUOTIENT/REMAINDER/MOD-INTEGER, REPLICATE-BYTE, APPEND-BYTES and bounded PERFORM are all sanctioned and the fixed 36-byte CID maps to 58 output chars, so the comparison leg is buildable on this surface; only key presence and the 7-byte ipfs:// prefix are checked; the CID guarantee is carried by the datum rawCid leg (238).
- hatch: the continuation-nursery nextIdx datum (384-386) has no second-output read probe and is not restated (the census == 2 still demands two outputs at the address); marker conservation itself is enforced in aggregate (see the custody bullet); compensated by the explicit nextIdx 0..83 bound.
- Rect-list walk bounded by the declared WS-MAX-RECTS=32 policy limit (source walk is unbounded); a 33rd rect rejects fail-closed, never truncates.
- bmpHeader param relocated to PIC X(1078) VALUE SPACES placeholder (CBL-30(3)); header length pinned to 1078 where the source allows a dynamic ~1078-byte header, and all dag-pb framing constants assume 1078 — other lengths reject; an unresolved placeholder fails every commit (fail-closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — BMP-HEADER as a declared leading Data binder with the header bytes applied from the sidecar (variable-length); the 1078-byte pin and framing constants are artifact-level deviations that stand; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- stewardshipContractHash and genesisUtxo params are not relocated — their only consumers are themselves-gapped legs (CU-016 convention).
- Census counts and the one-script-input requirement strengthen the source: they count all outputs at the address rather than token-filtered lists; the token filters themselves are restated by the aggregate custody folds.
- commit pins metadata name/mediaType to constants instead of equality with the old datum's values — equivalent on all source-valid histories (the pin is enforced on the CONTINUING root output, read via read-output-datum-field-* keyed by the census == 1), stricter only on an invalid-genesis history.
- leafsCids length==84 IS enforced (fixed-bound walk with short/long rejects, restating source 197); dynamic list traversal in general remains the CBL-25 gap this contract mostly circumvents via its fixed geometry.

Lane uncertainties for the reviewer: Wire tag numbering is pinned by the repo's own offchain ABI, not inferred from Pebble declaration order: all three spend redeemers are Constr 0 (offchain/contracts.ts 217-229 states the law — "mint methods dispatch by declaration order; spend methods per state (single method per state => Constr 0 [ args ])" — and builds mpCommit/mpEdit/mpHatch; website/app/lib/chain.ts 194-195 and masterpieceRoot.ts 127 agree), so the artifact keeps a single WHEN CONSTR 0 redeemer arm and dispatches on the state datum's tag; datum tags LeafNode=1/Nursery=2 are pinned by contracts.ts 197/203. The read probes key on the first script input/output at WS-OWN-HASH; walk semantics verified in src/cps/transform_v3_helpers.ml (read_input_datum_field_lookup 2451, count_outputs_at_script_lookup 2921); exactness rests on the artifact's census==1 requirements. The single redeemer arm binds one payload for all three entries; hatch's redeemer is Constr 0 [] (empty) and the hatch path never references the bind — reasoned from the CPS continuation lowering (bind_primop emits a lazy continuation let; UPLC is call-by-name), not executed, same caveat class as the serialise-emptiness probe (first CBOR byte 0x80). MOVE FUNCTION raw-bytestring binds follow test_call_cps.ml:965-985 and FC05. No parse or build was run — the lane forbids it; the controller verifies.


## pascard
- Lane w3f (FAITHFUL, 2026-12-09): the whole mint entry init (masterpiece.pebble:103-161) is rendered and proven by the 40-row r37 value battery (3 accepts, 37 rejects; pinned pluc, default and -O1; sidecar r37-batteries/CU-213.params.json). The input at the redeemer index must be the genesis UTxO (:108, rows acc-genesis-valid-idx-1, rej-genesis-not-at-index, rej-genesis-missing, rej-genesis-index-out-of-range, rej-genesis-negative-index); the mint must be exactly 84 unnamed leaf markers plus (100)masterpiece and (222)masterpiece under the own policy (:113-117, rows rej-mint-leaf-qty-83, rej-mint-leaf-qty-85, rej-mint-missing-user, rej-mint-missing-ref, rej-mint-user-qty-2, rej-mint-extra-token, rej-mint-extra-policy); the first output holding all 84 markers must sit at the own script address with no stake part and carry the inline Nursery datum with nextIdx 0 (:125-130, rows rej-no-nursery-output, rej-nursery-key-address, rej-nursery-other-script, rej-nursery-stake-credential, rej-nursery-datum-hash, rej-nursery-no-datum, rej-nursery-next-idx-1, rej-nursery-wrong-constructor); the first output holding the (100) reference token must carry the inline RootNft datum (:135-140, rows rej-no-root-output, rej-root-key-address, rej-root-stake-credential, rej-root-no-datum, rej-root-wrong-constructor) with 84 leaf CIDs all equal to the all-white chunk CID (:146-149, rows rej-root-cids-83, rej-root-cids-85, rej-root-one-cid-wrong), the recomputed whole-image CID (:151-152, row rej-root-rawcid-wrong), version 1, exactly three metadata entries, the display name, the ipfs:// base32 URI of the recomputed CID and the image/bmp media type (:154-158, rows rej-root-version-2, rej-root-md-two-keys, rej-root-md-four-keys, rej-root-md-name-wrong, rej-root-md-image-wrong, rej-root-md-media-wrong, rej-root-md-key-missing). A genesis meeting every rule passes wherever the user token goes (rows acc-genesis-valid, acc-genesis-extra-outputs).
- Battery refs: r37-batteries/CU-213.json (40 rows: 3 accepts, 37 rejects; runner reports CLAIM-VERIFIED FAITHFUL).
- On-chain CID computation: the helpers cidV1Raw, wholeImageCid, cidToIpfsUri and replicateByte live in src/lib/ipfs.pebble at the same pinned commit, outside the pinned path. The artifact re-implements them with builtins only (sha2_256, Append, Slice, ByteAt, div/mod, bounded for-to loops); the battery verdicts for those legs come from an independent Python transcription of ipfs.pebble (hashlib sha256, LEB128 varints, RFC 4648 base32), not from the artifact. The redeemer wire shape Constr 0 [genesisUtxoIdx] and the state tags RootNft = 0, Nursery = 2 follow the declaration order in masterpiece.pebble (:103-105, :165, :342); the Pebble entry dispatch itself is not derivable from the pinned file and is the one wire-shape assumption (row rej-redeemer-constr-1).
- Parameters: genesisUtxo (TxOutRef) and bmpHeader ride as typed script parameters from r37-batteries/CU-213.params.json (battery instance: genesis 60*32#2 and a 62-byte stand-in header, fixtures and not source values); stewardshipContractHash is read only by the dropped edit state and is not declared. The file's own header comments (1024x1024, 128 leaves) are stale against the code constants (84 leaves, 12 rows, 1008 px, 12096-byte chunks) and the artifact follows the code constants.
- Disclosed dropped alternative: the spend states RootNft.commit (:176-249), LeafNode.edit (:264-336) and Nursery.hatch (:345-391) are not rendered; every spending context rejects here where the source accepts its valid transactions, and a rewarding context rejects as in the source (row rej-rewarding-purpose). Disclosed narrowings: the mint data equality is checked as one policy entry with exactly the three quantities, which equals the source's data equality on ledger-ordered mint maps; datum decoding is strict where the source reads fields lazily (a malformed unread field rejects here); source error strings are dropped.
- superseded: the r27 refusal battery and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-213.json.

- (retired form, superseded w3f) Lane l88 r27 (batch E5, verified centrally):
- (retired form, superseded w3f) RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- (retired form, superseded w3f) Init honest guard InitMintsEightySixUnitsToRootAndNursery: the exact 86-unit mint under the own policy, the locking genesis-UTxO spend pin, and the nursery/root output datums (masterpiece.pebble:99-161); mint shape and output datums are unread on the surface.
- (retired form, superseded w3f) Battery refs: CU-213.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-213.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded w3f) commit/edit/hatch spending entries are untranslated: no artifact text accepts in their place, and every spending invocation of this script rejects structurally via the minting purpose clause (fail-closed for the three state-machine legs).
- (retired form, superseded w3f) Param genesisUtxo: TxOutRef takes surface form never on a minting endpoint (relocation target absent): rendered as the disclosed 64-zero-TxId / index-0 placeholder inside AuthoritySpent; deployment must substitute the real genesis reference (PAS-21(3) analog).
- (retired form, superseded w3f) Exact mint map (84 unnamed leaf markers + (100)masterpiece + (222)masterpiece under the own policy) is inexpressible: Value construction/comparison is PAS-15(12), PAS-11 forbids an expected-mint comparison. [CAP:MINT] [CAP:VALUE-SUM]
- (retired form, superseded w3f) MintsExactlyOne() deliberately not reused: the source mints 86 units under the policy, so the guard would reject the source's own genesis transaction (CU-104 precedent).
- (retired form, superseded w3f) Genesis output-datum honesty checks (nursery Nursery{nextIdx:0} with all 84 markers; root RootNft datum = CIP-68 Constr 0 [metadata, version, extra]; 3-key metadata name/image/mediaType; version=1; leafsCids = 84 x all-white-chunk CID; rawCid = whole-image CID) are inexpressible: no output scan (PAS-12), no Option/map lookup (PAS-15(8)), no byte hashing/concat [CAP:OUTPUT-SCAN] [CAP:CONCAT].
- (retired form, superseded w3f) CID arithmetic (cidV1Raw, wholeImageCid, cidToIpfsUri, replicateByte two-half chunk build, wholeImageCidOf sizes list) is inexpressible: no functions (PAS-15(7)), loops (PAS-15(6)), or byte primitives; helper modules outside the pinned path [CAP:LOOPS] [CAP:CONCAT].
- (retired form, superseded w3f) commit's leaf sync (reference-input reads, ascending leaf-index cursor, strict-ascending/no-duplicate rule, per-position CID replacement, metadata carry-over equality) is inexpressible: no reference-input, list, or loop forms; the entry is permissionless so no signer evidence exists to render [CAP:REF-INPUT] [CAP:LOOPS].
- (retired form, superseded w3f) edit's stewardship guard (each named rect's Stewardship NFT under parameter stewardshipContractHash in a reference input whose pub-key holder signed; script-held stewardship cannot edit) is inexpressible: no ref-input/credential/signer-membership forms; the parameter is unconsumed, nothing fabricated.
- (retired form, superseded w3f) edit's byte-level rect walk (half-open [x0,x1)x[y0,y1) rects over 12 rows of 1008 px, bytes outside owned rects byte-equal) is inexpressible: no byte slicing, lists, or loops (PAS-15(6),(11)) [CAP:LOOPS].
- (retired form, superseded w3f) hatch's marker conservation and index-ordered one-leaf-per-tx peel (1 + (remaining-1) accounting, last-hatch single-output branch) is inexpressible: no output-scan or list forms [CAP:OUTPUT-SCAN].
- (retired form, superseded w3f) Redeemer payloads (genesisUtxoIdx: int; commitRefIdxs: List<int>; stewardRects: List<Coordinates>) bind via constr (CU-022 precedent); the index/list uses stay unread for lack of input/output indexing [CAP:INPUT-ENUM] [CAP:OUTPUT-SCAN] with list traversal missing [CAP:LOOPS] (PAS-13 noted for the method-predicate ride).
- (retired form, superseded w3f) Token-name and metadata byte-string literals (CIP-67 labeled (100)/(222) masterpiece names, empty leaf marker name, metadata keys, display name, media type) stay without a byte-string const form on this surface.
- (retired form, superseded w3f) AuthoritySpent pins the genesis reference by membership among spent inputs, not by input position: the source's positional pairing inputs[genesisUtxoIdx] is dropped with the unrelocatable index pairing (the pinned TxOutRef itself is preserved).
- (retired form, superseded w3f) Source header comments are stale (1024x1024, 128 leaves, 8 rows/leaf, 8192 B chunks) against the code constants (84 leaves, 12 rows/leaf, 1008 px, 12096 B chunks): the artifact follows the code constants.
- (retired form, superseded w3f) Net acceptance relation vs the source: neither weaker nor stronger - the minting leg is weaker (genesis txs with wrong mint shape or datums are accepted here), the spending legs are stronger (all commit/edit/hatch invocations reject; the source accepts its valid ones).
- (retired form, superseded w3f) bmpHeader parameter (~1078-byte immutable BMP header) stays unconsumed: its only source use is the CID computation needing hashing [CAP:HASH-BLAKE].

(retired form, superseded w3f) Lane uncertainties for the reviewer: Stale source comments (1024x1024 canvas, 128 leaves, 8 rows/leaf, 8192 B) contradict the code constants (84 leaves, 12 rows/leaf, 1008 px, 12096 B); I followed the code constants - the true geometry is the author's to confirm. Pebble entry-dispatch semantics (how four entries share one script address; how redeemers select them) are not derivable from the pinned file; treated as four independent entries. Imported helpers lib/ipfs.pebble and lib/rect.pebble are outside the pinned path; cidV1Raw/cidToIpfsUri/wholeImageCid/rectName behavior inferred from usage and comments only. AuthoritySpent pins the genesis reference by membership, not input position; placeholder index 0 assumes the deployer's genesisUtxo carries output index 0. Parse gate NOT run - the ask forbids running parsers; the controller verifies. Hash check WAS run and matched.
- (retired form, superseded w3f) Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: zero kept (accept-all). Verdict battery pairs-5.json CU-213 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-213-cardano-masterpiece.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2103] at CU-213-cardano-masterpiece.abas:20:13 (expected end of line, found 'AS').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-20-infile-type.abas (ABA-20), ABA-20-minting-own.abas (ABA-20).

## karda

- PARTIAL: the contract Masterpiece is ONE script with four handlers (masterpiece.pebble:91-393). The MINTING entry init (:103-161) is rendered on PlutusV3.minting[Init; nft] and agrees with the original on each of its rows; the spend states RootNft.commit (:176-249), LeafNode.edit (:264-336) and Nursery.hatch (:345-391) are unrendered. Every spending context therefore rejects here while the source accepts some of them, for example a permissionless commit with no committed leaves and the root datum carried verbatim (:186-248). That divergence is not battery-witnessed: the record checker admits datum-carrying rows only for a spending-purpose unit. Battery: 40-row, 3 original accepts, 37 original rejects, 40 MATCH + 0 disclosed DIFF.
- Mint rules stated: the genesis input at the redeemer index (:108), the exact three-token mint (:113-117), the nursery output with 84 markers at the own script address with no stake part and an inline Nursery{nextIdx: 0} (:119-130), the CIP-68 reference output at the same address with an inline RootNft whose 84 leaf CIDs equal the CIDv1 raw of the 12096-byte 0xff chunk, whose rawCid equals the recomputed whole-image dag-pb CID, version 1 and exactly the name, image (ipfs:// base32 URI) and mediaType metadata (:135-158). The user token may go anywhere (:160).
- The CID helpers (cidV1Raw, wholeImageCid, cidToIpfsUri) live in src/lib/ipfs.pebble at the same pinned commit, outside the pinned path; they are re-implemented on chain (sha2_256, LEB128 varints, RFC 4648 base32). The row expectations come from the pinned init text, and the accept rows' CIDs and URI were produced by an independent Python transcription (the PasCard sibling battery), not by this artifact.
- Parameters genesisUtxo (TxOutRef, typed Data) and bmpHeader (bytes) ride the params sidecar; stewardshipContractHash is read only by the dropped edit state and is not declared. The battery sidecar uses a short 62-byte stand-in bmpHeader (a fixture, not a source value).
- Datum decoding is strict where the Pebble source reads fields lazily: a malformed unread field of the nursery or root datum rejects here. Any purpose other than minting is rejected by the single-purpose combinator. Source error strings are dropped.
- The source header comments (1024x1024, 128 leaves) describe a superseded layout; the code constants (84 leaves, 12096-byte chunks, :43-46) are followed.
- Not exercised: the real 1078-byte BMP header (deployment value; the framing is length-generic through uvarint) and the on-chain execution budget of the full program, which was not measured against the Plutus limits.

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
- Tag facts use LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:140-151): authority-sanctioned supplemental forms unattested in canonical .clog (CLG-12); the integer type atom follows the pre-lock FC05 vocabulary (dispatch.clog:6-7) — pending-route with the whole artifact.
- Parameters stewardshipContractHash/genesisUtxo/bmpHeader are deployment-fixed with no cardalog call site; no hex literals fabricated (CLG-19.3).
- State datum schemas are recorded in the header only; no datum module is imported because no clause consumes one (CU-084/CU-052 precedent).
- Source-internal drift: stale file-top comment (1024x1024/128 leaves/8KB chunks) vs governing constants (1008/84/12096, source lines 43-46; MAINNET.md:18) — the constants were followed.
- Locked-form artifact accepted-pending-route (A6): today's check route rejects the locked surface (HARNESS baseline 2026-09-22); this lane ran no compiler per the work order — the check named for the route was therefore not run, not passed.
- License unknown: no license declaration for the repo's own code — the only LICENSE files in the tree are vendored dependencies under aiken-port/build/ (checked by find/grep this session).

Lane uncertainties for the reviewer: Redeemer/datum numbering is pinned by the repo's own offchain ABI module (offchain/contracts.ts:176-229) and its website duplicates (website/app/lib/chain.ts:177-195, masterpieceRoot.ts:112-128), not by a pebble-compiler spec; all copies agree. The file-top comment (1024x1024, 128 leaves, 8KB chunks) contradicts the code constants (N_LEAFS=84, LINE_LENGTH=1008, CHUNK_SIZE=12096, source lines 43-46); I followed the constants, corroborated by MAINNET.md:18 and offchain/contracts.ts CHUNK_SIZE. License: no LICENSE file, package.json or README license line exists in the pinned tree — 'unknown' as the ask gave. No check/compile route was run by this lane (the ask forbids running parsers/compilers; the controller verifies), so accepted-pending-route status per A6 rests on the style guide's HARNESS.md baseline 2026-09-22 record, not a re-execution.


## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #2: - State-token custody (source 186/191-193/274/278-282/356/365-368/373/383) IS enforced: sum-input-value-at-script / sum-output-value-at-script (registered at the campaign base commit; current tree src/cps/transform.ml 3617/3625; the CU-007/CU-131 idiom) fold the (policy, name) amount across all inputs/outputs at the script address — == 1 for the spent root (186) and leaf (274) markers and their continuing outputs (191-193, 278-282), == remaining for the nursery input (356), and == remaining on hatch outputs (373's ==1 + 383's ==remaining-1 restated only as the conservation sum 1 + (remaining-1), not per output). Remaining custody gap: the reference-input value probe (218) is genuinely absent from the registry, so the leaves commit REFERENCES are not custody-checked.
- cabol #3: - commit's leaf-sync legs (source 204-235): redeemer-carried ref indices vs compile-time-literal probe indices, the missing reference-input value probe (218), and the strict-ascending position discipline are not restated; the redeemer payload is bound but feeds no probe (CU-024 convention).
- cabol #4: - edit's stewardship legs (source 294-307): rectName canonical-decimal asset-name formatting (rect.pebble 51-90, CBL-25 encoder family), the reference-input NFT lookup, and the holder-signer requirement (305) are not restated; compensated by disclosed strengthening — isValidRect bounds and the sorted/disjoint cursor rule (327).
- pascard #7: - commit's leaf sync (reference-input reads, ascending leaf-index cursor, strict-ascending/no-duplicate rule, per-position CID replacement, metadata carry-over equality) is inexpressible: no reference-input, list, or loop forms; the entry is permissionless so no signer evidence exists to render.
- pascard #8: - edit's stewardship guard (each named rect's Stewardship NFT under parameter stewardshipContractHash in a reference input whose pub-key holder signed; script-held stewardship cannot edit) is inexpressible: no ref-input/credential/signer-membership forms; the parameter is unconsumed, nothing fabricated.
- adabasic #5: - All context reads the policy needs — tx inputs/outputs/refInputs, mint value, output datums, resolved addresses/values, requiredSigners — are unexposed (ABA-08: only Ctx.Signers/Ctx.ValidityStart); the edit signer check derives the key from a reference-input address credential, also unexposed.
- karda #2: - LeafNode.edit (:264-336) dropped: stewardship-holder signature checks need reference-input traversal (:301-305), pixel-gap enforcement needs std.bytes.slice byte equality (:328-334), CID integrity needs cidV1Raw (:289) — all unsanctioned; no render under the one-file interlock.
- cardalog #9: - Stewardship chain: rectName asset-name formatting, reference-input token lookup, address PubKey decode, requiredSigners membership (source lines 294-307) — no ref-input/credential/signer-set relations; tx_signer/2 has no ground key call site.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=0/2 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-213-cardano-masterpiece_battery.py.
- Disclosure: Tag-facts-only reject-all artifact; 2 source-accepted init/commit flows disclosed, 4 source rejects matched.

## r34 battery appendix (lane 90 r31, recorded gap)

- Value battery r34-batteries/CU-213-cardano-masterpiece.prefail.log run against the pre-gap in-repo form: CLAIM-NOT-VERIFIED at default and -O1 (the gap proof; the pre-gap form rejected every spend (0b), including the verbatim root commit the source accepts).
- Converted form refuses: r34 battery r34-batteries/CU-213-cardano-masterpiece.log (expect_compiles false, refusal KARD-E2905 unknown function `MasterpieceCidSync`) CLAIM-VERIFIED; no artifact ships at check/compile default/-O1.
- Missing surface: output/reference-input/inline-datum traversal (continuation root, leaf CIDs).

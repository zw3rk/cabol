# LIMITATIONS — CU-057-fluidswaps

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- ETH arm of the signature or (swap.ak 83-97) dropped: decimal-ASCII of the preimage length (to_string(length), 86) has no locked spelling (CU-095 gap class); or{btc,eth} collapses to the BTC arm — ETH-framed claims reject, strictly stronger on Claim
- Fixed-width binds: Claim preimage PIC X(32), signature PIC X(72); longer preimages diverge at the bind (no variable-length byte-array leaf, CBL-25; CU-024 convention); DER secp256k1 signatures are <=72 bytes so the practical signature range is covered
- Open-bound one-tick corner: source compares the raw lower bound (ignores the inclusive flag); surface time view honors the closure (CU-089) — at open finite b == deadline source rejects, artifact accepts; relation neither weaker nor stronger (CU-040 corner class)
- Five validator parameters rendered as disclosed placeholders (CBL-30(3)): datum relocation would move trust anchors into attacker-reachable data; VALUE SPACES for byte parameters, VALUE 0 for deadline; as shipped every path rejects fail-closed (spaces password/key legs), and the deadline-0 corner is unreachable behind the owner-signature leg
- _owner_external_chain_pubkey declared for provenance only, never consumed (source underscore-unused, swap.ak 15)
- Aiken test module (swap.ak 103-130) and its pinned constants not translated — test fixtures, not parameters (CU-062/CU-226 convention); sha2_256(preimage)==hashed_password cross-checked with shasum only
- Single-purpose render: non-spending invocations reject at the TAG 1 boundary decode (the source's else(_) fail, swap.ak 52-54; LD-C3)
- cons-bytestring as from_int_big_endian(size,1) is exact on lengths 0..255 and both sides fail above one byte — composition unexercised by prior corpus, flagged for review
- 25/26-byte x-literal magics, 33-byte compressed-pubkey placeholder width, and FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE in a MOVE are attested-form compositions at new scales, flagged in the banner
- WS-MAGIC-ETH declared unconsumed for provenance (CU-226 provenance-constant shape)

Lane uncertainties for the reviewer: Provenance: shasum -a 256 on the pinned swap.ak returned exactly 3cb668dd...3c6f02 (ran this ask). License is the W7 user-ruling promotion: recorded verbatim as "unknown", never invented or upgraded. The compiler CALL/FUNCTION catalogue (src/cps/transform.ml dispatch table; transform_expr.ml FUNCTION aliases) was read at HEAD this session — no git commands allowed, so base-pin 2c2700dcc presence was not re-verified; cons-bytestring/APPEND-BYTES/LENGTH-BYTES carry accepted-corpus precedent (CU-043/CU-228/CU-024), VERIFY-ECDSA-SECP256K1-SIGNATURE is catalogue-documented but first corpus use. Unexercised compositions are flagged in the banner for the senior reviewer. Per the work order I ran no builds, parsers, or compilers — surface conformance rests on form-by-form precedent matching; the controller verifies. Reviewer token stays queued (never self-accept).

## pascard

- Claim's ECDSA secp256k1 signature leg (swap.ak:30-41, validate_signature_key swap.ak:99-101) dropped — no signature-verification verb on this surface (PAS-13; only evidenced crypto predicate is redeemer Sha256); Claim is weaker in predicate content than the source.
- BTC signed-message framing (get_hash_from_bytearray_btc swap.ak:65-81: bytearray.concat, 1-byte big-endian length, #18 prefix, constants.ak magic_btc, double sha2_256) inexpressible — no ByteArray type or byte operations (PAS-15(9)/(10)).
- ETH signed-message framing (get_hash_from_bytearray_eth swap.ak:83-97: ASCII-decimal length, #19 prefix, magic_eth, keccak_256) inexpressible — keccak_256 also not an evidenced hash family (PAS-13).
- btc-or-eth disjunction (swap.ak:30-41) inexpressible — no boolean operators on this surface (PAS-15(11)).
- hashed_password parameter -> 56-zero PaymentKeyHash placeholder const (CU-019/CU-021 device): no digest/ByteArray const type exists, a real 32-byte digest is not instantiable, and as instantiated the Claim leg accepts nothing (fail-closed as instantiated).
- external_user_chain_pubkey parameter not instantiated — its only consumer is the gapped signature verb; a typed placeholder would misstate a 33-byte secp256k1 key as a key hash and feed no check (CU-060 pyth_id device).
- _owner_external_chain_pubkey source parameter is unused in the source and dropped with nothing fabricated (A7).
- deadline and owner_ada_pubkey_hash relocate from validator parameters to datum fields — instance/trust-model change (output-datum configuration instead of script configuration, PAS-21(3)).
- Source's unused _datum: Option<Data> becomes the SwapDatum record's carrier role (CU-021 device) — no Option type on this surface (PAS-15(8)).
- Claim{preimage, signature} constructor payloads carried implicitly: preimage via the Sha256 predicate; the signature payload has no carrier at all (no constructor-payload binding, PAS-13).
- StartsAfter one-tick divergence: surface verb reads the effective lower bound (open t -> t+1ms, Phase 8) while the source tests raw Finite(begin) > deadline — an open finite lower bound exactly at the deadline accepts here and rejects in the source; closed-bound and non-finite arms match.
- sha2_256(preimage) == hashed_password equality is expressed only through the Sha256 predicate verb; no general equality operator exists on this surface (PAS-15(11)).
- Aiken test validation() and its module-level fixture consts (preimage, signature, hashed_password, external_user_chain_pubkey, swap.ak:103-130) are test scaffolding, off-surface, omitted and not used as instantiation values.
- Aiken else(_) { fail } (rejects all non-spend purposes) is pinned by the purpose spending clause; other purposes are unexercised on this surface (PAS-15(13)).

Lane uncertainties for the reviewer: License: the corpus row's license record is empty; `unknown` recorded verbatim per the ask's caveat — CU-057 is a W7 user-ruling promotion, disclosed here as required. StartsAfter mapping: PAS-16 pins strictness by helper, but this source tests the raw Finite(begin) bound (not a vodka valid_after), so the open-bound arm diverges one tick (in limitations; closed/non-finite arms exact). The Sha256 predicate presumes the redeemer's first payload (preimage) is the checked operand per the FC06/CU-021 idiom — the surface has no payload binding to confirm which field is read. The placeholder-const fail-closed claim (no preimage hashes to 28 zero bytes) follows the CU-021 posture; senior review should confirm. Parse gate NOT run — the ask forbids parsers/compilers; artifact is shell 2, expected to parse; verification is controller-owned. Checks run: shasum -a 256 on source (match), token-order/uniqueness grep, comment-terminator and forbidden-forms grep.

## adabasic

- License 'unknown' recorded exactly as given; W7 user-ruling promotion disclosed, never upgraded or omitted.
- No validator-parameter construct (ABA-20): 4 consumed parameters relocate to datum fields HashedPassword/OwnerAdaPubkeyHash/Deadline/ExternalUserChainPubkey (ABA-24(3)); trust-model change — one script address hosts many swaps; digest and external pubkey publish in the datum instead of personalizing the script hash.
- Unused fifth parameter _owner_external_chain_pubkey (swap.ak:15) does not relocate (never read, no policy content); the source bakes it into the script hash, so the stand-in datum drops it (recorded ABI deviation).
- Source ignores its datum (_datum: Option<Data>, swap.ak:20); requiring and decoding a well-formed datum is a recorded fail-closed tightening (LD-A3).
- Claim leg fails closed (REJECT "claim cannot be verified", ABA-22 rung b): needs redeemer-payload binding, sha2_256/keccak_256, byte equality, secp256k1 ECDSA verification, signed-message framing byte algebra, and boolean or — all ABA-20 gaps (crypto predicate pre-lock only, FC06 port.abas:17).
- Open-bound one-tick divergence: source tests the raw Finite lower-bound value ignoring is_inclusive (swap.ak:59-61); LD-A3 open-bound normalization (t -> t+1ms) makes the fence accept the extra tick begin == deadline on the open-bound class; exact on closed bounds (the class ledgers emit); non-finite rejects in both.
- Net acceptance relation: Cancel identical to the source on every closed or non-finite lower bound; Claim always rejects; with the datum tightening added, the artifact accepts strictly fewer spends than the source on the closed-bound class.
- CASE ELSE is defensive totality (LD-A4); the source's when over SwapRedeemer is total (redeemer.ak:16-19); else(_) fail (swap.ak:52-54) is covered by the SPENDING purpose boundary, not by CASE ELSE.
- Off-chain test fixture swap.ak:103-130 (sample constants + test validation) is not translated — no locked test construct and no on-chain policy content.
- Unused spend-arm binding _own_ref: OutputReference (swap.ak:22) has no policy content and is not translated (CU-021 O-2 treatment).
- USES FluidSwapDatumV1 resolves to no product at base — same accepted-pending-route status as the locked fixture's own USES VestingDatumV1; field typings deferred to the future schema.
- Redeemer payloads are unreadable beyond bare CASE labels (ABA-20 redeemer-binding row); Aiken Constr wire positions out of scope for this surface.
- Parse route not run by the lane (builds/parsers prohibited by the ask); mechanical byte checks only — controller owns the A5/A6 parse record.

Lane uncertainties for the reviewer: License is recorded verbatim as 'unknown' — this W7 row is a user-ruling promotion whose corpus license record is empty; never invented or upgraded. The open-bound one-tick fence divergence is a paper derivation from LD-A3's stated Ctx.ValidityStart semantics (open t -> t+1ms) plus swap.ak:59-61 (raw Finite value, is_inclusive ignored); not executed. FluidSwapDatumV1 is a stand-in schema with no product at base (same status as the fixture's own USES VestingDatumV1); exact field typings are deferred to its future author. Parse route not run — the ask prohibits builds/parsers; the controller verifies (expected accepted-pending-route per wave law). Reviewer stays queued; no self-acceptance.

## karda

- Claim arm dropped entirely — no expressible leg: no sha2_256/keccak_256 primitive, no bytearray-construction message framing, no secp256k1-ECDSA verification, no dyadic or (KRD-15(5)-class gaps; KRD-17(a) expressible subset, no surrogate stand-in).
- Redeemer dispatch inexpressible (KRD-15(4),(6)): the Cancel-arm guards apply to every spend; net acceptance relation vs source: neither weaker nor stronger — the artifact admits owner-signed past-deadline Claim spends with invalid password/signature that the source rejects, and the source admits valid Claims without owner signature or past-deadline that reject here.
- deadline and owner_ada_pubkey_hash relocated from validator parameters to datum fields (KRD-19(3)) — instance/trust-model change: parameter selection moves to output-datum configuration, so the source's per-instance compiled script address does not survive.
- hashed_password and external_user_chain_pubkey unrepresented: no ByteArray constrType field type is attested on the locked surface (only PubKeyHash and POSIXTime) and no placeholder literal exists (KRD-12/KRD-19(3)).
- _owner_external_chain_pubkey unrepresented — declared but never read in the source (swap.ak:15).
- Source's ignored _datum: Option<Data> (swap.ak:20) becomes a required-Just SwapDatum at the combinator boundary — a surface-forced datum-presence deviation.
- Open-bound time class one tick fail-open: tx[`validity;`from] normalizes an open lower bound t to t+1 ms while the source compares the raw Finite begin > deadline; non-finite bounds reject on both sides (source _ -> False arm, swap.ak:62; view reject-on-access).
- Host-side Aiken test consts (preimage/signature/hashed_password/external_user_chain_pubkey) and test validation() (swap.ak:103-130) not translated — no locked-surface counterpart.
- No syntax-route check run (the ask forbids running the compiler/parser); the artifact is accepted-pending-route per A6 and the controller verifies the route at the integration gate.
- License value 'unknown' recorded exactly as issued for this promoted row; no license invented, upgraded, or omitted.

Lane uncertainties for the reviewer: License recorded verbatim as 'unknown' — this W7 row is a user-ruling promotion whose corpus license record is empty; the promotion is disclosed here per the ask's license caveat. Source integrity verified: shasum -a 256 on the pinned local file returned exactly 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (ran this session). magic_btc/magic_eth were read from the pinned snapshot's lib/constants.ak (lines 1-2, 4-5); the redeemer module (redeemer.ak) was not read — the variant shapes are cited from their use in swap.ak. Aiken's closed/open attributes of Finite bounds were not inspected beyond the source's own match; the karda-side raw-bound caveat (effective view normalizes open t→t+1 ms) is recorded rather than resolved. No route check was run — the ask forbids running the compiler; the artifact is accepted-pending-route per A6, and the controller verifies at the integration gate. Senior review pending; reviewer field left 'queued'.

## cardalog

- Claim leg fail-closed (CLG-17b): redeemer payload (preimage, signature) has no binding form (CLG-15 redeemer-pattern gap); claim_tag(0) kept, no clause selects it — strictly stronger than source on this leg (every conditional Claim accept rejects).
- sha2_256(preimage) == hashed_password (swap.ak:29): no locked hash-equality relation (sha256_eq/2 is pre-lock FC06 surface only, CLG-15) — recorded gap, not translated.
- get_hash_from_bytearray_btc (swap.ak:65-81): byte concat, 1-byte big-endian length prefix, magic #"18" ++ "Bitcoin Signed Message:\n" (constants.ak:1-2), double sha2_256 — no locked constructs; recorded gap.
- get_hash_from_bytearray_eth (swap.ak:83-97): decimal-string length prefix, magic #"19" ++ "Ethereum Signed Message:\n" (constants.ak:4-5), keccak_256 — no locked constructs; recorded gap.
- secp256k1 ECDSA verification builtin.verify_ecdsa_secp256k1_signature (swap.ak:99-101) and its or-disjunction (swap.ak:30-41): no locked relation and disjunction outside the locked ordinary-Prolog form list (CLG-08/CLG-15) — recorded gap.
- Five validator parameters relocated to the decoded datum swap_datum/5 (CLG-19.3): disclosed instance/trust-model change — the source ignores its _datum (swap.ak:20), so one script address can now host many instances and parameter selection moves to output-datum configuration.
- _owner_external_chain_pubkey (swap.ak:15) is declared-unused in the source; kept as named schema-checked ignore _OwnerExternalChainPubkey in the relocated datum.
- Datum well-formedness is added relative to the source: a Cancel over a non-decodable datum rejects here though the source could accept it — a narrowing inside the net acceptance relation, which is neither weaker nor stronger than the source (CU-040 corner class).
- Aiken unit-test constants and test validation() (swap.ak:103-130) are not translated (off-chain test fixtures); no hex literal fabricated (CLG-10).
- Tag dispatch rides pre-lock tx_redeemer_constr/1 and the imported schema modules are not resolvable products at the base commit — accepted-pending-route (A6, CLG-15); LD-D3 directive forms are authority-sanctioned supplements (CLG-12).
- Open-bound edge: tx_validity_start/2 exposes the effective closed finite lower bound, so a source open lower bound begin == deadline would read one tick differently than the raw swap.ak:60 comparison; non-finite bounds leave the relation without a solution, matching the source's `_ -> False` arm (swap.ak:62).
- No builds, parsers, or compilers were run by this lane (ask forbids it); the check route is controller-owned and currently rejects locked forms (HARNESS.md baseline 2026-09-22).

Lane uncertainties for the reviewer: License: CU-057 is a user-ruling W7 makeup promotion whose corpus license record is empty; 'unknown' is recorded verbatim in the header, never upgraded or omitted. The Claim fail-closed posture follows CU-021's GUESS ruling: this leg has no expressible condition beyond the tag (unlike CU-097's Swap leg, whose source expected a present datum), and a tag-only clause would authorize unverified fund release; a senior reviewer may reweigh the CU-021-vs-CU-097 rung choice. swap_datum_v1 is a stand-in datum module, not resolvable at the base commit (accepted-pending-route); its typing (Owner as payment key hash, byte fields, integer deadline) follows the CU-097/CU-021 conventions. Tag dispatch rides pre-lock tx_redeemer_constr/1 (pending-route). This lane ran no builds, parsers, or compilers; route verification is controller-owned (A6). Reviewer queued; no self-acceptance.


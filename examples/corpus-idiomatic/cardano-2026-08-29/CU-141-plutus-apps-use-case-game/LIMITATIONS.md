# LIMITATIONS — CU-141-plutus-apps-use-case-game

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Guess width narrowing (the one policy divergence): the locked surface has no variable-length byte-array leaf (CU-021/CU-050 recorded limit); ClearString binds at nominal PIC X(32), so a guess whose length differs from 32 bytes rejects at the LINKAGE atomic leaf check where the source accepts any length that hashes to the digest - artifact is strictly stronger, never weaker (CBL-28 net-relation sentence in banner).
- Unexercised composition flagged for review: OPTIONAL attached to a typed BYTE-STRING leaf (LOCK and every prior artifact attach OPTIONAL to USAGE DATA); grounded in Phase 8 LD-C3 and disclosed in the banner.
- Unexercised composition flagged for review: typed PIC leaf directly on the REDEEMER slot (LOCK and the corpus bind the redeemer opaque); grounded in LD-C3's leaf rule and FC06's typed redeemer fields, disclosed in the banner.
- GameParam (payeePkh, startTime) is not represented: no locked validator-parameter construct exists; the source discards it in validation (address parameterization only, Alonzo.hs 116-118), so no datum relocation was performed - relocating it would add a datum dependence the source lacks (CBL-30(3) note in banner).
- Off-chain code (lock/guess endpoints 166-186, hashString/clearString packers 135-141, findSecretWordValue/secretWordValue 189-197, contract loop 199-202) is wallet-driver code with no on-chain expression and is out of artifact scope (campaign convention).
- No signature, time, or value policy exists in the source validator (mkValidator ignores the ScriptContext); none was added - purpose preserved, no strengthening.
- Parse NOT run (the ask forbids running parsers/compilers): locked-surface forms stand accepted-pending-route per style-guide A6; controller owns verification.

Lane uncertainties for the reviewer: Two LINKAGE compositions are authority-grounded but unexercised in LOCK and the accepted corpus: OPTIONAL on a typed BYTE-STRING leaf, and a typed leaf directly on the REDEEMER slot. LD-C3 grounds both ('OPTIONAL ... does not replace USAGE or TAG'; raw byte strings bind as untagged leaves like TX-ID; 'any Data as the unused redeemer' describes the opaque spelling for UNUSED redeemers). Review should confirm the checker/lowering accepts them. Also unexercised: OF-qualification of a leaf by SPENDING-INFO (LOCK qualifies children by the OPTIONAL item; here the OPTIONAL item is qualified by its parent). The parser was NOT run (the ask forbids parsers/compilers); per style-guide A6 the locked forms are expected to fail today's pre-lock route regardless - the controller owns the parse verification.

## pascard

- Lane w3d3 (FAITHFUL, 2026-12-08, Wave 3d-3): the r27 refusal form is retired and the unit ships the guessing game on the original wire shape. Datum encoding: the datum and the redeemer are bare bytes, no constructor tag; HashedString (Alonzo.hs:82-83) and ClearString (Alonzo.hs:87-88). The validator accepts exactly when the datum bytes equal the SHA-256 digest of the redeemer bytes (rows valid-good-guess, valid-empty-guess and valid-long-secret accept; rows rej-wrong-guess, rej-case-differs, rej-datum-holds-clear-text, rej-truncated-digest, rej-extended-digest, rej-redeemer-repeats-the-digest, rej-datum-is-sha3-digest and rej-datum-is-blake2b-digest reject); isGoodGuess (Alonzo.hs:124-125). The script context is not read (row valid-context-contents-ignored accepts); mkValidator (Alonzo.hs:120-121). A datum or redeemer that is no bytestring rejects (rows rej-datum-is-an-integer, rej-datum-is-a-constr, rej-redeemer-is-an-integer and rej-redeemer-is-a-constr), and so does a spend without a datum (row rej-spending-datum-absent). Battery r37-batteries/CU-141.json value-proves 17/17 rows at default and -O1 with the pinned pluc (4 accepts, 13 rejects, zero disclosed divergences).
- Disclosed out-of-battery corners (lane w3d3): the source targets Plutus V2 script contexts and the artifact the V3 context, where the datum rides the Spending ScriptInfo; GameParam only parameterises the script address and is not carried; the off-chain endpoints, the datum-decode helpers and the contract loop are wallet and PAB host effects, not translated.
(retired form, superseded w3d3) RECORDED GAP (lane 88 r26, review r23 B2): the unit ships no artifact. The
(retired form, superseded w3d3) source datum HashedString is a newtype over BuiltinByteString
(retired form, superseded w3d3) (Alonzo.hs:82-83), i.e. a bare on-chain bytestring with no constructor
(retired form, superseded w3d3) tag. The r22 rewrite wrapped the digest as the one-field record GameDatum,
(retired form, superseded w3d3) but the locked cast is tag-strict, so the real bare-bytes datum was
(retired form, superseded w3d3) rejected — the rewrite rejected every source-shaped input, including the
(retired form, superseded w3d3) source-accepting correct-guess spend (review r23 B2, value-proven on
(retired form, superseded w3d3) source-shaped data at default and -O1). A bare-bytes datum has no binding
(retired form, superseded w3d3) form on this surface (the locked surface knows PaymentKeyHash and
(retired form, superseded w3d3) PosixTime besides records), so the honest cast below refuses at check
(retired form, superseded w3d3) time (measured: `CU-141…pascard:48:6: error: [PASC-EP-E005] unknown type
(retired form, superseded w3d3) 'Bytes': the locked surface knows PaymentKeyHash and PosixTime`;
(retired form, superseded w3d3) `pascard check`, `pascard compile` default and `-O1` all exit 1, no
(retired form, superseded w3d3) artifact). The r22 reject-all is gone by refusal:

- (retired form, superseded w3d3) Datum wire shape inexpressible: bare bytestring digest has no datum-binding spelling; the record wrap is removed, not kept as a coarsening [CAP:DATUM-BARE].
- (retired form, superseded w3d3) The single source leg (isGoodGuess actual == sha2_256 guess', Alonzo.hs:125) is kept in the refusing source as the documented policy core: the digest would live in the datum binding, the ClearString guess rides the redeemer, same hash family.
- (retired form, superseded w3d3) GameParam (payee_pkh, start_time) dropped, not relocated: source-documented as validation-unused, script-address parameterization only (Alonzo.hs:115-118); no key-hash or time literal invented.
- (retired form, superseded w3d3) Off-chain endpoints lock/guess, datum-decode helpers, the contract loop are wallet/PAB host effects — not translated (PAS-15(14), A7); covIdx is tooling plumbing.
- (retired form, superseded w3d3) Source targets Plutus V2 script contexts (ScriptContextV2, the 'Alonzo version'); the unit makes no era claim.
- (retired form, superseded w3d3) Net relation against the source: no artifact ships, so no source-shaped input is accepted — the r22 reject-all is gone by refusal.
- (retired form, superseded w3d3) `pascard parse` still exits 0 (`name: PlutusAppsUseCaseGame`, `params: [ctx]`); the refusal is at check/compile time, located at the var declaration.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: GameParam dropped rather than PAS-21(3) datum-relocated, because the source's own comment (Alonzo.hs:115-118) says it is not used in validation; CU-149's apAsset drop is the precedent. Route measured this session (parse/check/compile exits above). Flagged for the queued senior review.

## adabasic

- Wave 3d-3 state: FAITHFUL. 15-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 3 accept/accept, 12 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR Game SPENDING CONTEXT Ctx`) through the shared `Cardano_ir` lowering; the Wave 3a refusal of the retired v0.1.0 spelling is superseded.
- Wire shape (Alonzo.hs:82-88): the datum HashedString and the redeemer ClearString are newtypes over a bytestring, bare bytes on the wire (no constructor tag). The artifact reads both as `ByteString` and requires datum = `SHA2_256(redeemer)` (isGoodGuess, Alonzo.hs:124-125); the GameParam and the script context are ignored (:120-121). A spend without a datum, a non-bytes datum or redeemer, and every non-spending purpose reject.
- Not battery-witnessed and not claimed: a V2 script context (rows are fed the V3 ScriptContext only); the off-chain endpoints (Alonzo.hs:127-203).
- Fail-open audit: no battery row where the original rejects and the artifact accepts; no row where the original accepts and the artifact rejects.

## karda

- (retired form, superseded w3d3c2) The recorded gap (no redeemer carrier, no hash primitive, fail-closed body) is retired. The open-world artifact spells the guess check.
- Wave 3d-3 continuation 2 (FAITHFUL, 2026-12-08): `PlutusV3.spending[`bytes; `bytes; game]` with `d = PlutusV3.sha256[r]`. Accept rows: acc-guess-correct, acc-guess-empty-string, acc-guess-long, acc-guess-context-ignored. Reject rows: rej-guess-wrong, rej-guess-is-the-digest, rej-datum-is-clear-text, rej-guess-differs-by-one-byte, rej-datum-integer, rej-datum-constr-wrapped, rej-redeemer-integer, rej-redeemer-constr-wrapped, rej-no-spent-datum, rej-purpose-minting.
- 14-row battery, 4 original accepts, 10 original rejects, 14 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. The datum and redeemer are bare byte strings on the source wire.
- Off-wire spent datum: bare `I` (row rej-datum-integer, bare-kind): the original rejects it (the derived FromData of the newtype fails) and the artifact rejects it, a MATCH.
- Off-wire spent datum: `Constr 0 [B]` (row rej-datum-constr-wrapped, constr-instead-of-bare): the original rejects it (HashedString is the bare bytes) and the artifact rejects it, a MATCH.
- The GameParam lifted into the script (Alonzo.hs:57-62) is unused by the validator and not modelled. The V2 ScriptContext of the source is read as the V3 shape. Off-chain endpoints (Alonzo.hs:127-200) are not translated.

## cardalog

- Wave 3d-3 re-expression (ADDENDUM 13(3)): the retired v0.1.0 reject-all carrier is gone; isGoodGuess (Alonzo.hs:124-125) is spelled as sha2_256(redeemer bytes) == datum bytes. GameParam (:72-80) has no on-chain consumer and is not relocated; the PAB endpoints (:127-203) are off-chain.
- FAITHFUL on the 12-row original-shaped battery at -O3 and -O1 (3 accept/accept, 9 reject/reject, 0 disclosed).

## karda r31 battery (CU-141)

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The isGoodGuess digest equality over the redeemer-carried guess (Game/Alonzo.hs:123-125). Value-proven by r31
  battery CU-141-plutus-apps-use-case-game.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-good-guess
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Redeemer carriage and the sha2_256 primitive cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard GuessHashMatchesDigest[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.karda line 118); no artifact
  ships. Battery CU-141-plutus-apps-use-case-game.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.

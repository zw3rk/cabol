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

- Reject-all posture (KRD-17(b)): the artifact rejects every transaction; net acceptance relation vs source is strictly stronger — accepts nothing the source accepts.
- No redeemer carrier on the locked surface (KRD-15(4)/(6)): the ClearString guess — the payload the entire policy consumes — never reaches the policy.
- No sha2_256 primitive (KRD-15(5); pre-lock sha256' retired; CU-023 blake2b_256/CU-149 sha2_256 precedents): the acceptance leg is doubly inexpressible.
- Datum reshaped: bare-bytestring HashedString becomes constrType GameDatum{secretHash}; spends additionally require a constructor-wrapped datum where the source carried a bare bytestring (combinator boundary, CU-138 wording).
- secretHash byte-string field spelling is owned by the datum module record; no byte-string type spelling is attested on the locked contract (CU-023 convention; only PubKeyHash/POSIXTime attested).
- GameParam (gameParamPayeePkh, gameParamStartTime) dropped: unused in source validation (:117-118, script-address parameterization only), no locked construct, not relocated, no fabricated identity/time literal (KRD-12, KRD-19(3), CU-021/CU-023 unused-argument precedent). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Off-chain machinery (lock/guess endpoints, hashString/clearString, findSecretWordValue/secretWordValue, selectList contract loop, covIdx) is host code with no on-chain representation — not translated.
- Syntax route not run: the ask prohibits builds/parsers/compilers (controller verifies); locked-surface artifacts verify per A6 accepted-pending-route at integration gates.

Lane uncertainties for the reviewer: Reviewer is queued; the reject-all posture follows same-family precedents (CU-138/CU-149 contradicting-fence cases; CU-022/CU-023 hash-leg drops; adabasic sibling REJECT) but the artifact's own verdict is pending. Datum-module naming chose GameDatumV1/GameDatum over HashedStringV1/HashedString (the source type name) for consistency with the pascard sibling's GameDatum and CU-138's coining precedent — flag for reviewer. Syntax was not machine-checked: the ask prohibits running parsers/builds/compilers, and the style guide's verification note records the base-commit route rejects locked forms anyway, so A6 accepted-pending-route applies; controller to re-verify at the wave integration gate.

## cardalog

- Core policy gap: sha2_256(guess) == digest has no locked relation (sha256_eq/2 is pre-lock FC06 only, CLG-15) — recorded, not silenced.
- Redeemer payload (ClearString bytes) unbindable (CLG-15); a bare bytestring has no constructor tag, so no tag dispatch and no tag fact exists.
- Datum (HashedString) is a bare newtype bytestring with no compound schema form; datum slot rides as named ignore _Datum, no datum module imported (CU-148 convention).
- Whole-policy fail-closed posture (CLG-17b, CU-137 same-repo direction): the entry rejects every context — net acceptance strictly stronger than the source, which conditionally accepts correct guesses.
- GameParam (payeePkh, startTime) untranslated: the source validator ignores it (address parameterization only, :115-121); no deployment fact or literal fabricated; no datum fields added (would alter the bare-bytestring datum ABI).
- guess_verified/1 is a fail-closed carrier (CU-135/CU-123 pattern) — a named marker of the gapped check, not an implementation; declared as documented with an explicitly empty clause since r7 (lane 91, B4/CLOG-E3013: clauseless-called now refuses).
- Off-chain endpoints/clients (lock/guess, hashString/clearString, findSecretWordValue/secretWordValue, contract loop, covIdx, address/instance helpers) not translated — PAB client logic with no on-chain locked-surface counterpart (CU-148 convention).
- The secret's sha2_256 runs off-chain at lock time (:135-136); the datum carries the precomputed digest — only the on-chain check is owed by the validator.
- accepted-pending-route (A6): locked forms; this lane ran no parser/build per the work order (controller verifies); today's check route rejects the locked surface (HARNESS.md baseline 2026-09-22).

Lane uncertainties for the reviewer: Newtype-over-BuiltinByteString Data encoding is read as a bare bytestring from PlutusTx newtype-derived ToData; if the corpus pins a wrapped encoding, the datum/redeemer shape notes change — the fail-closed posture and net relation do not. Source is a Plutus V2 (ScriptContextV2) typed validator while the locked cardalog surface is plutus(v3); the V3 schema path is the campaign-fixed rendering used by the same-repo precedents (CU-135/CU-137/CU-148). V2 datum-wrapping helpers (datumInDatumFromQuery, decoratedTxOutDatum) are off-chain only. Whether a future locked hash relation would take bytes or string operands is undecided; the carrier declares no operand typing for the check itself.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The isGoodGuess digest equality over the redeemer-carried guess (Game/Alonzo.hs:123-125). Value-proven by r31
  battery CU-141-plutus-apps-use-case-game.prefail (the pre-gap artifact REJECTS the source-accept-shaped accept-good-guess
  row, CLAIM-NOT-VERIFIED at default and -O1, pinned pluc). Redeemer carriage and the sha2_256 primitive cannot be restored on
  the locked surface, so the artifact now refuses: the honest guard GuessHashMatchesDigest[tx;datum]
  spells the source check with an inexpressible operand, and `karda check` / `karda compile`
  refuse with the located KARD-E2905 diagnostic (converted examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.karda line 118); no artifact
  ships. Battery CU-141-plutus-apps-use-case-game.json re-verifies the refusal (CLAIM-VERIFIED). The PARTIAL
  rejection-subset reading of this unit is superseded.

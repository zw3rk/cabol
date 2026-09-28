# REVIEW — CU-150-plutus-apps-use-case-stablecoin x cabol (W4 round 1)

**VERDICT: ACCEPT** — accepted-pending-route per plan A6 (a6_confirmed = true;
the pre-lock route rejects the locked surface, reproduced below). Zero blocking
findings in any of the six rubric classes. Two non-blocking notes recorded in
§7.

- **Unit:** CU-150-plutus-apps-use-case-stablecoin (corpus row CC-0150,
  IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a,
  plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs, Apache-2.0)
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.cabol
  (sha256 c2052ffbcb94a0c6641cb27d4f261473d0471730711c3198a1dc5bd09af8db3d —
  re-verified this session, matches the ask)
- **Reviewer identity:** model GLM-5.3
  (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md) after the Kimi allowance was exhausted. Date 2026-09-28.
  Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W4 review
  round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Bias control:** the translator's self-report was neither requested nor
  seen; SOURCE.md/LIMITATIONS.md were audited claim-by-claim against the
  artifact, the pinned corpus tree, the compiler sources, and the style
  authorities, and none of their claims was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source read in full (445 lines; sha256 verified). Every policy-bearing
literal, branch, operator and state transition traced:

| Source leg | Artifact | Verdict |
|---|---|---|
| SCAction declaration order MintStablecoin/MintReserveCoin (Stablecoin.hs:247-248, `unstableMakeIsData` default indexing) | `WHEN CONSTR 0 (WS-AMOUNT)` / `WHEN CONSTR 1 (WS-AMOUNT)` (.cabol:324-327) + `WHEN OTHER` REJECT | exact |
| Input = Constr 0 [action, signedMessage] (:262-267, :444) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (WS-ACTION, WS-SIGNED)` (:320-321) | exact |
| BankState field order reserves/stablecoins/reservecoins/mph (:144-150, :441) | `WHEN CONSTR 0 (WS-RESERVES, WS-STABLECOINS, WS-RESERVECOINS, WS-MPH)` (:318-319) | exact |
| SignedMessage = Constr 0 [sig 64B, hash 32B, datum] (Oracle.hs:111-117, makeIsDataIndexed :259 — both read in the pinned tree) | `WHEN CONSTR 0 (WS-SIG, WS-MSG-HASH, WS-ORACLE-DATUM)` with PIC X(64)/X(32)/DATA (:354-355, :254-256) | exact |
| Observation = Constr 0 [rate, obsTime] (Oracle.hs:97-102, :262) | `WHEN CONSTR 0 (WS-RATE, WS-OBS-TIME)` (:362-363) | exact |
| Oracle ed25519 verify over the redeemer-carried message hash with the parameter pubkey (Oracle.hs:138-154, `verifyEd25519Signature pk h sig` at :152) | `CALL "verify-ed25519-signature" USING WS-ORACLE-PK WS-MSG-HASH WS-SIG RETURNING WS-SIG-OK` + `IF WS-SIG-OK IS NOT EQUAL TO 1` (:356-359) | exact; arg order (pubkey, message, signature) verified against the dispatch table comment "3 args: pubkey, message, signature" (src/cps/transform.ml:3562-3565) |
| Lc: tx carries the signed datum at its signed hash (Oracle.hs:168, V2.hs:126-128 `findDatum dvh == Just dv`) | datums-map scan: hash EQUALS-BYTES + `data-equals`, hits >= 1 (.cabol:512-535) | decision-equivalent; any-entry vs first-entry narrowing recorded (LIMITATIONS.md cabol bullet 5) |
| L9 mint equality incl. negative = burn (Stablecoin.hs:298/:304; V2.hs:105-107 `valueOf (txInfoMint) (mpsSymbol mps) tn == v`) | `CALL "value-of-mint-asset" USING WS-MPH WS-SC-TN/WS-RC-TN RETURNING WS-MINT-QTY` + `IS NOT EQUAL TO WS-AMOUNT` (:411-415, :471-475) | exact; policy id taken from the datum's bsMintingPolicyScript (WS-MPH), as in the source |
| L3: whole validity range at or after obsTime (Stablecoin.hs:305 `mustValidateInTimeRange (Interval.from obsTime)`; V2.hs:82-84 containment) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER WS-OBS-TIME` (:416-417, :476-477) | exact: `Interval.from s` = [s,+∞] inclusive-lower (ValidityInterval.hs:72-76, "greater than or equal to @a@"), `contains` ⇒ effective lower bound >= s; the CBL-27 `IS AT OR AFTER` family, CU-112 r1-ACCEPT form |
| Guard integer legs on the NEW state (:336-338): reservecoins >= 0, stablecoins >= 0 | stablecoin arm: reservecoins unchanged → old bind checked (:403-405), stablecoins = old + amount (:406-409); reservecoin arm mirrored (:463-469) | exact per-arm (unchanged counters checked on the bound value, moved counters on the COMPUTE result — same integer) |
| Guard rational legs: NegativeReserves (:337), NegativeLiabilities (:339), NegativeEquity (:340), min/max reserve band (:342-348); reserves update round(fees+price*amount) (:297/:303); calcFees (:252-260); both nominal prices (:227-243); liabilities (:171-179); equity (:181-190) | keyed fail-closed REJECT (:419-420, :479-480) | CBL-28(b) posture; every leg listed in LIMITATIONS.md cabol bullets 1-2 with source lines; no integer approximation restated (A2) |
| S5 continuation: own-output inline datum restates new state (OnChain.hs:132-139, V2.hs:119-120) + La value >= bankReservesValue (V2.hs:124) | fields 1-3 via read-output-datum-field-{int,bytes} + EQUALS-BYTES (:422-452, :482-510); field 0 and La ride the keyed gap | exact on fields 1-3 (0-based indices verified: `access_field_at` recurses idx-1, src/cps/transform_v3_helpers.ml:68-74); first-output narrowing and tag gap both recorded (LIMITATIONS bullets 3-4) — helper semantics verified: walker takes the first hash-matching output and requires an inline datum; payload constr tag is never checked (transform_v3_helpers.ml:4699-4780, `on_match`) |
| S1/S2 vacuous (smCheck always True, OnChain.hs:94; threadToken Nothing, ThreadToken.hs:99 `checkThreadToken Nothing _ _ _ = True`) | no leg spelled; banner states why (.cabol:67-70) | exact |
| S3/S4 never fire (isFinal = False, :361-365) | banner records (.cabol:28-30) | exact |
| Decode failures → Nothing transition → S6 reject (OnChain.hs:140) | WHEN OTHER REJECTs at every MATCHING level (:328-341, :368-374) | exact |
| Off-chain half (endpoints/checkTransition :401-429, initialState :155-162, builders :316-326, machineClient :374-380, schema/error :382-399) | not translated | recorded (LIMITATIONS bullet 8); no on-chain form — verified against the source |
| Dual purpose (spending SM validator + forwarding mint policy, :51-52, :149, :155-162) | purpose spending; L9 mint equality enforced inside spending validation where the source checks it (checkScriptContext in the SM validator) | honestly recorded (banner :30-40, LIMITATIONS bullet 7); rubric accepts an expressible-purpose translation with the other recorded |

Net acceptance relation: "the artifact accepts nothing where the source
conditionally accepts — strictly stronger" (LIMITATIONS bullet 9). Traced and
confirmed: both arm paragraphs terminate in an unconditional REJECT
(.cabol:419-420, :479-480); the ACCEPT at :339 is unreachable (every inner
WHEN dispatches into an arm that always REJECTs). This matches the accepted
CU-104 shape (expressible prefix decision-exact, then keyed fail-closed).

No silent simplification found.

## 2. Surface legality (blocking) — PASS

Every construct sanctioned; no invented syntax; no cross-language leakage; no
pseudo-imports; no embedded UPLC (A7):

- Locked tagged LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO
  USAGE DATA TAG 0.` / FILLER-per-position / `02 SPENDING-INFO USAGE DATA
  TAG 1.` with SPENDING-REF/TX-ID/TX-INDEX — byte-for-byte the LOCK fixture
  shape (test/family/locked_fc01/family_vesting_claim.cabol:10-37); TxInfo
  positional layout (16 slots, datums at position 10) matches LOCK:12-29 and
  the compiler's single source of truth (src/common/plutus_v3.ml:31 `datums
  = 10`, :173 "10 datums — Map DatumHash Datum"). CBL-09.
- `03 DATUMS USAGE DATA MAP-OF BYTESTRING TO DATA.` — MAP-OF is
  compiler-shipped; identical spelling to accepted CU-104:120 (`MINT-VALUE
  USAGE DATA MAP-OF BYTESTRING TO DATA.`, w3-r1 ACCEPT, a6_confirmed).
  Position 10 is a flat Map per plutus_v3.ml `txinfo_field_is_map` (4|6|9|10|12).
- `03 BANK-STATE USAGE DATA OPTIONAL.` (tagless) + `IF BANK-STATE IS NOT
  OMITTED` + EVALUATE MATCHING dispatch — accepted precedent CU-017:109
  (pilot) and CU-135:218 (w2-r1 ACCEPT); banner documents the choice
  (.cabol:301-305). CBL-15 (banner-documented tags), LOCK:40/47 (OPTIONAL,
  IS NOT OMITTED).
- EVALUATE MATCHING / WHEN CONSTR n (binds) / WHEN OTHER — FC05:68-88
  (parse-verified canonical set), CBL-15. Nested EVALUATE MATCHING — CU-135
  (accepted) :230-236.
- CALL probe spellings — all five verified in the shipped dispatch table at
  the exact banner-cited lines: `verify-ed25519-signature`
  (transform.ml:3564-3565), `value-of-mint-asset` (:3611),
  `count-tx-outputs-at-script` (:3618), `read-output-datum-field-int` /
  `-bytes` (:3626-3627), `data-equals` (:3644). The CU-040/CU-142
  expressibility ruling (dispatch table = expressible catalogue) is applied
  correctly.
- `FUNCTION EQUALS-BYTES(...)` — GRAMMAR §6 function catalogue (docs/CABOL -
  Formal Grammar Specification.md:210); positive bare form (grammar §6
  function-call condition) and `IF NOT` mirror (CU-142:360) both used.
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER <WS-id>` —
  LOCK:50-51 verb form; WS-operand spelling = accepted CU-135:357
  (`IS AT OR AFTER WS-AUCTION-END`); CBL-18/CBL-27.
- `COMPUTE <id> = <int-expr>` — GRAMMAR §5:143; CU-110 spelling.
- MOVE / ADD / IF … IS NOT EQUAL TO / IS LESS THAN — GRAMMAR §5-6; FC03:52-66.
- No SCRIPT-PURPOSE on the tagged linkage (CBL-04/LD-C3) — purpose stated in
  the A1 banner (`* purpose: spending`, .cabol:8). No FC04 mint-shell forms
  are used (the wave's v3-pragma-plus-mint-forms grammar hazard does not
  apply: this is a spending artifact using CALL probes).
- No PROGRAM-ID/REMARKS/TRANSACTION SECTION/GO TO/STOP RUN (grep clean; the
  single "SCRIPT-PURPOSE" hit is inside a disclosure comment, :39).
- Columns follow LOCK/FC (division/paragraph names Area A col 8, sentences
  Area B col 12+, `*` col 7 comments, `*>` tails) — CBL-02/CBL-23.

## 3. Idiomaticity (quality) — PASS

- CONTRACT-ID `CU-150-STABLECOIN.` derived from the unit id; verb-noun
  paragraphs (VALIDATE-STABLECOIN-STEP, VALIDATE-ORACLE-SIGNATURE, …) —
  CBL-20. WS- scratch prefixes — CBL-21. PIC conventions: X(28) script/policy
  hashes, X(32) digests/pubkeys, S9(18) COMP-5 amounts/times, 9(2) counters —
  CBL-22 (FC03:26-27 counter mirror).
- Distinct REJECT BECAUSE literals per policy leg (CBL-07); symmetric arms
  share a message only for the same policy leg (reservecoins/stablecoins
  negative, continuation mismatches, keyed gap) — acceptable.
- Banner carries the CBL-15-required Constr-tag documentation for every
  matched shape, with source line references; layout and continued-line
  breaking (`IF NOT FUNCTION EQUALS-BYTES(` over two lines) match CU-142's
  accepted convention.
- Deviations from accepted precedent: none found. The named DATUMS field
  (LOCK uses FILLER) is the CU-104 convention for a consumed map slot. Lane
  id `w4-cu-0150-cabol` matches the campaign convention (w4-cu-0142 /
  w3-cu-0104 / w2-cu-135 / pilot-cu-0084 all inspected).
- CU-142 is cited in-banner as a spelling precedent but is a same-wave W4
  sibling (review queued), not an accepted artifact. I therefore rested each
  CU-142-cited form on independent authority — grammar (EQUALS-BYTES),
  dispatch table (CALL spellings), compiler helper semantics (first-output
  narrowing, tag-blind field reads), and accepted CU-104/CU-135 — all of
  which hold. No idiomaticity finding.

## 4. Honesty (blocking) — PASS (one minor note, §7-N1)

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
checked:

- Header/provenance data matches reality (hashes verified; see §6).
- The expressibility-basis line citations were verified against the compiler
  tree at the stated lines (transform.ml:3564-3565, 3611, 3618, 3626-3627,
  3644; transform_v3_helpers.ml:2144-2177 effective-endpoint probe —
  `valid_from_lookup` with `bound_effective_endpoint ~dir:1`; :4699-4772
  `read_output_datum_field_lookup`).
- The framework citations were verified in the pinned corpus tree:
  Oracle.hs (:97-102 Observation, :111-117 SignedMessage, :138-154
  checkSignature with `verifyEd25519Signature pk h sig` at :152, :156-169
  checkHashConstraints with mustIncludeDatumInTxWithHash at :168,
  :171-182 verifySignedMessageConstraints, makeIsDataIndexed :259/:262);
  OnChain.hs (mkValidator S1/S2/S5/S6, :94 always-true check, :132-139
  own-output replacement, :140 Nothing reject); V2.hs (L3 :82-84, L9 :105-107,
  La :109-124, Lc :126-128); ThreadToken.hs:99 (`checkThreadToken Nothing _
  _ _ = True`); ValidityInterval.hs:72-76 (`from s` = [s,+∞]).
- The gap inventory is complete and conservative: rational legs, tag gap,
  first-output narrowing, any-entry scan, opaque rate, parameter disclosures,
  off-chain scope, purpose disclosure, net acceptance relation — each maps to
  a real surface limit I verified (integers-only arithmetic per GRAMMAR §6;
  tag-blind positional reads per the helper code).
- The "rate is a Rational pair under ToData" description verified correct
  against PlutusTx/Ratio.hs:156-158 (`toBuiltinData (Rational n d) =
  toBuiltinData (n, d)`).
- VERIFICATION.md data reproduced exactly (§6). No overstated fidelity, no
  missing limitation, no fabricated verification data.

## 5. License / provenance (blocking) — PASS

Artifact header (.cabol:1-12) carries all A1 fields: unit id, corpus row
CC-0150, repo, pin, path, source sha256 (verified), license Apache-2.0
(permissive — no GPL/AGPL hygiene issue, A8), purpose, base commit
2c2700dcc…, date 2026-09-28, lane w4-cu-0150-cabol, reviewer `queued` —
correct for a first-round artifact (CBL-30(1); never self-filled). SOURCE.md
mirrors the same block.

## 6. Parse evidence (blocking) — PASS, a6_confirmed = true

Command run from /Users/angerman/Projects/zw3rk/cabol (this session):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.cabol
```

- exit: **1**
- first diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.cabol:273:36: examples/corpus-idiomat…`
  (full first line continues `…CU-150-plutus-apps-use-case-stablecoin.cabol:273:36: Syntax error`;
  error detail `Error: Unknown keyword '0'` at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`)
- VERIFICATION.md (cabol cell) records exit 1, mechanical state
  `parse-rejected-route-prelock`, and the same first diagnostic line —
  **reproduced exactly**.

A6 determination: the rejected form at 273:36 is the locked CBL-09 form
(`USAGE DATA TAG 0`, LOCK:10 identical), and the failure mode is the same the
style guide documents for LOCK itself at the base pin (exit 1, `Error:
Unknown keyword '0'`) — the documented pre-lock route behavior, not a defect.
Every locked-surface form the artifact uses is authority-sanctioned (§2) and
the parse failure is reproduced and logged. a6_confirmed = **true** →
accepted-pending-route.

## 7. Non-blocking notes (recorded, no rubric class breached)

- **N1 (honesty note, conservative direction).** LIMITATIONS.md cabol
  "Lane uncertainties": "PlutusTx.Ratio's exact serialization was not pinned
  (plutus-tx repo is not in the pinned corpus tree)". The plutus repo — which
  contains the plutus-tx package — IS present in the shared corpus tree at
  repositories/IntersectMBO/plutus/c3077e3665ff/plutus-tx/src/PlutusTx/Ratio.hs,
  so the serialization was checkable from the corpus. The claim's substance
  is nonetheless accurate (verified: ToData Rational = integer pair,
  Ratio.hs:156-158) and nothing rides on it (the rate binds opaque with zero
  consumers). An under-claim about verification reach, not an overstatement
  of fidelity; not REJECT/REVISE material. Suggested clerical fix if any
  future round touches the file: reword to "not pinned by the lane".
- **N2 (immaterial corner).** `WS-DATUM-HITS PIC 9(2)` (FC03's canonical
  counter width): a pathological tx carrying ≥100 datums all matching
  (hash, datum) would wrap the counter to 00 and change which REJECT fires —
  but both arms terminate in the keyed REJECT regardless, so the recorded net
  acceptance relation ("accepts nothing") is unaffected. No action needed.

## 8. Checks run (this session)

1. `shasum -a 256` on artifact and pinned source — both match the expected
   values (c2052ffb…, 3569f4eb…).
2. Read Stablecoin.hs in full (445 lines) and Oracle.hs (:90-185, :250-265),
   OnChain.hs (:85-145), V2.hs (:70-135), ThreadToken.hs (:92-104),
   ValidityInterval.hs (:70-110) in the pinned corpus tree (read-only).
3. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   diagnostic at 273:36 (§6).
4. Compiler verification (read-only): transform.ml dispatch-table rows at
   3564-3565/3611/3618/3626-3627/3644; transform_v3_helpers.ml
   `bound_effective_endpoint` (:2129-2141) + `valid_from_lookup`
   (:2142-2177), `read_output_datum_field_lookup` (:4699-4780),
   `access_field_at` (:68-74, 0-based); plutus_v3.ml TxInfo map fields
   (:169-186); grammar spec §5-6 (COMPUTE :143, EQUALS-BYTES :210,
   function-call conditions).
5. Precedent verification: LOCK re-read; FC03/FC05 re-read; CU-104:100-175
   (MAP-OF + two-target VARYING + REJECT posture); CU-142:340-380 (CALL
   spellings, EQUALS-BYTES); CU-135 (:100-135, :214-236, :357); CU-040
   (:144-153, :252); grep lane ids across CU-084/CU-104/CU-135/CU-142.
6. Acceptance status of precedents: reviews/w2-r1/CU-135-…-cabol/REVIEW.md —
   VERDICT ACCEPT; reviews/w3-r1/CU-104-…-cabol/REVIEW.md — Verdict ACCEPT
   (accepted-pending-route, a6_confirmed = true). CU-017/CU-112 are
   pilot-round units per the ask; CU-142 confirmed a W4 sibling (this round,
   queued) and its forms were re-rested on independent authority (§3).
7. Prohibited-form grep (SCRIPT-PURPOSE/REMARKS/PROGRAM-ID/GO TO/STOP RUN)
   and column-discipline scan of the artifact.

## 9. What I did NOT check

- I did not verify that `_build/install/default/bin/cabol` was built at the
  base commit 2c2700dcc (building is forbidden for reviewers; the recorded
  mechanical state and the reproduction are consistent, and the failure mode
  matches the style guide's base-pin documentation for LOCK).
- I did not re-run the FC00-FC07 parse baseline (the style guide's 2026-09-22
  runs are cited as documentation; sanction was judged from the fixtures'
  text, not their route acceptance, per the ask's A3 instruction).
- I did not review the unit's other four languages (pascard / adabasic /
  karda / cardalog cells) — out of scope for this per-artifact review; the
  pascard r1 gate-fix note in VERIFICATION.md/SOURCE.md is controller-owned.
- I did not execute any corpus code, and I wrote nothing outside this
  dossier (REVIEW.md, SHA256SUMS).
- The translator's self-report was not available and not reconstructed.

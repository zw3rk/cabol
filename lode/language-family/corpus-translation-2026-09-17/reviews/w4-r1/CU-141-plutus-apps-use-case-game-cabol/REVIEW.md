# Senior review — CU-141-plutus-apps-use-case-game × cabol (W4 round 1)

- **Verdict: ACCEPT** (accepted-pending-route posture: a6_confirmed = true and the base-commit route rejects the locked surface — reproduced below).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); reviewer is not the author lane.
- **Date:** 2026-09-28 (review executed 2026-09-29 session against the same pins).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Campaign plan T-21 (W4 review round 1).
- **Under review:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.cabol` (157 lines).
- **Source of record:** `plutus-use-cases/src/Plutus/Contracts/Game/Alonzo.hs` @ IntersectMBO/plutus-apps dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, read in full this session.

## A6 determination

**a6_confirmed = true.** Every locked-surface form in the artifact is sanctioned by the locked fixture LOCK, the Phase 8 authority (LD-C3/LD-C4), or the style guide (CBL rules), including the two compositions the lane itself flagged as unexercised (analysis below); and the route's parse rejection was reproduced and logged (class 6). Per the rubric §5, the artifact stands accepted-pending-route; the pre-lock rejection is evidence, not a defect.

## Six rubric classes

### 1. Fidelity — PASS (no finding)

The source's entire on-chain policy is one leg: `mkValidator _ hs cs _ = isGoodGuess hs cs` with `isGoodGuess (HashedString actual) (ClearString guess') = actual == sha2_256 guess'` (Alonzo.hs:120-125). The artifact renders exactly that, nothing more:

- `CALL "sha256" USING REDEEMER RETURNING WS-GUESS-HASH` then `IF WS-GUESS-HASH IS NOT EQUAL TO SECRET-DIGEST OF SPENDING-INFO → REJECT` (artifact:148-152). Operand positions match the source (hash of the redeemer compared against the datum); both wire shapes are bare bytestrings, matching the newtype-over-BuiltinByteString Data encoding of HashedString/ClearString (Alonzo.hs:82-88).
- The datum-required ELSE branch (artifact:154-156) mirrors the typed-validator wrap semantics (`Scripts.mkUntypedValidator`, Alonzo.hs:113): a missing or non-decoding datum fails the source validator too. LOCK's own branch shape (LOCK:47-55).
- The one divergence — redeemer bound at fixed `PIC X(32)` where the source accepts any-length clear string — is recorded in LIMITATIONS.md (cabol §, first bullet) with the net-relation sentence CBL-28 requires. I re-derived the relation independently: a source-accepting guess of length ≠ 32 (any length hashing to the 32-byte digest is source-acceptable) is artifact-rejected, and every artifact-accepting input is source-accepting — strictly stronger, never weaker, exactly as claimed. I also verified the banner's datum-width decision-exactness argument (artifact:52-56): sha2_256 output is always 32 bytes, so a non-32-byte datum can never satisfy the source equality either; both sides reject.
- GameParam (payeePkh, startTime) appears nowhere — correct: the source states it "is not used in the validation" (Alonzo.hs:117-118) and `mkValidator` discards it (the first `_` at :121). The non-relocation choice is disclosed (banner:63-71, LIMITATIONS cabol §), consistent across all five sibling languages in this unit's LIMITATIONS.md, and precedented (CU-111's recorded redeemer-ignored reasoning; CU-149's apAsset drop). Relocating into the datum would have changed the bare-bytestring datum ABI the source defines — CBL-30(3)'s policy-change escape applies.
- No signature/time/value leg was invented (source has none — the ScriptContext is discarded, Alonzo.hs:121). Purpose `spending` preserved (banner:8; `SPENDING-INFO ... TAG 1`, artifact:127).
- Off-chain scope exclusion (endpoints/packers/UTxO scan/contract loop) is recorded and matches the campaign convention; every source line range cited in the banner was checked against Alonzo.hs and is accurate (82-83, 87-88, 116-118, 120-121, 124-125, 135-136, 166-186, 189-197, 199-202).

### 2. Surface legality — PASS (no finding)

Form-by-form against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`), the Phase 8 authority, and the FC canon:

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` + sixteen `03 FILLER USAGE DATA. *>` positions (artifact:104-121) — LOCK:10-29 shape; I counted the FILLERs: 16, matching the V3 TxInfo arity LD-C3 states ("TxInfo has sixteen fields"). Leaving unread positions opaque is the blessed FC01 profile ("the other fourteen positions remain opaque Data, matching CABOL FILLER USAGE DATA"; "A future policy that reads another field must add that field's checked view explicitly" — PHASE8-DESIGN-ACTIONS.html).
- `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (artifact:127-130) — LOCK:34-37 verbatim.
- **Flagged composition (1): `03 SECRET-DIGEST PIC X(32) USAGE BYTE-STRING OPTIONAL.` (artifact:135).** Sanctioned: LD-C3 "OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG" and "the OPTIONAL clause supplies the outer Maybe representation while TAG 0 independently states the constructor of the present datum" — here the Just-payload is a bare bytestring (newtype Datum), so per LD-C3's leaf rule ("TxId is the byte string …; it is not another constructor … TX-ID is a 32-byte leaf") the payload is an untagged typed leaf with no TAG to state. The accepted W1 precedent CU-021 already ships `PIC X(32) USAGE BYTE-STRING` under an OPTIONAL datum (CU-021 `.cabol:95-97`, there under TAG 0 because that source's datum was a Constr). Honestly disclosed in banner:38-50 and LIMITATIONS as unexercised — true: LOCK and CU-021 attach OPTIONAL to `USAGE DATA` items only.
- **Flagged composition (2): `02 REDEEMER PIC X(32) USAGE BYTE-STRING.` (artifact:125).** Sanctioned: CBL-09 instructs "type the fields you use"; LD-C3's mechanism for a non-constructor wire value is an untagged typed leaf (TX-ID, SIGNATORY `PIC X(28) USAGE PAYMENT-KEY-HASH`, TIME-RANGE are all typed children of tagged groups in the fixture itself); the authority's opaque `02 REDEEMER USAGE DATA.` example describes the unused-redeemer profile ("They accept any Data as the unused redeemer", PHASE8 line 224) — this redeemer is the policy's sole input, and the checked-view principle applies. The pre-lock FC06 canon types redeemer fields (`PREIMAGE PIC X(32)`, FC06 `ref.cabol:24-27`) and passes a LINKAGE item to `CALL "sha256" USING PREIMAGE` (FC06:48), exactly this artifact's call. Disclosed as unexercised — true: LOCK:31 and CU-021:86 bind the REDEEMER slot opaque (CU-021 then consuming its Constr payload via `EVALUATE MATCHING`; unavailable here because ClearString has no constructor tag).
- `IF SECRET-DIGEST IS NOT OMITTED` (artifact:147) — LOCK:47; payload use dominated by the guard, per LD-C3 ("Payload fields are available only on paths dominated by IS NOT OMITTED"). `SECRET-DIGEST OF SPENDING-INFO` — CBL-12 OF-qualification, same leaf-of-parent shape as CU-021:118 `SECRET-DIGEST OF HTLC-DATUM`. `IS NOT EQUAL TO` — CBL-13/FC06:50. `CALL "sha256" USING … RETURNING …` — LD-C4 registry spelling, verbatim. `REJECT BECAUSE`/`ACCEPT`/`END-IF.`/`END CONTRACT` — CBL-07/LOCK:52-56.
- No `SCRIPT-PURPOSE.` on the locked tagged LINKAGE (CBL-04 correction record honored; purpose stated in the banner instead). No CBL-25 banned forms (mechanical grep; the only hits were the `BYTE-STRING` substring). No minting forms, no v3-pragma composition (spending unit — the known FC04-in-v3-pragma failure mode cannot arise).
- Columns (CBL-02): mechanical check — division/section/paragraph names and `01` items at col 8, sentences at col 12, comments at col 7, no tabs, file ends `END CONTRACT CU-141-GUESSING-GAME.\n`.

### 3. Idiomaticity — PASS (no finding)

Reads as LOCK's locked structure with FC06's canonical hash-comparison procedure. CONTRACT-ID `CU-141-GUESSING-GAME` traces to the unit id (CBL-20); `VALIDATE-GUESS` is verb-noun (CBL-20); `WS-GUESS-HASH PIC X(32) VALUE SPACES` is FC06:17's exact scratch pattern (CBL-21/22: digest bytes PIC X(32)); two distinct rejection literals (CBL-07); numbered policy-step comments (CBL-23, FC04 pattern); wire shapes documented in the banner (FC05 pattern). The reused literal `"SPENDING DATUM IS REQUIRED"` is the campaign convention for this exact LOCK branch (LOCK:54 = CU-021:133, verbatim). Lane token `w4-cu-0141-cabol` and AUTHOR `"W4-CU-0141-CABOL"` match the accepted wave convention (CU-021 `w1-cu-0021-cabol`/`"W1-CU-0021-CABOL"`, CU-024 `w2-cu-024-cabol`) per CBL-30(2). No deviation from accepted precedent without recorded justification; the two novel compositions carry recorded justification in the CU-149 flagged-for-review convention (CU-149 `.cabol:175` confirms the convention).

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none overstated, none fabricated:

- Provenance fields match my own shasum runs and the campaign pins (see checks).
- Both "unexercised composition" claims are true — I searched LOCK and the accepted corpus (CU-021 inspected line-by-line; grep over the accepted artifacts) and found no prior OPTIONAL-on-typed-leaf or typed-REDEEMER-slot spelling.
- The net-relation claim ("strictly stronger, never weaker") was independently re-derived and is correct (class 1 above).
- The banner's authority quotes were verified against the actual PHASE8-DESIGN-ACTIONS.html text ("OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG"; "TX-ID is a 32-byte leaf"; "any Data as the unused redeemer" at line 224) — all accurate, none paraphrased into meaning something else.
- VERIFICATION.md's parse data is real and exactly reproducible (class 6 below). The apparent tension between LIMITATIONS' "Parse NOT run (the ask forbids running parsers/compilers)" and VERIFICATION.md's recorded run resolves as the documented controller-owns-verification split (VERIFICATION.md header; LIMITATIONS "controller owns the parse verification") — the controller ran and recorded it; the lane did not. Not an honesty issue: the recorded evidence is genuine.
- The banner's per-claim source line citations all check out against Alonzo.hs.

### 5. License/provenance — PASS (no finding)

Artifact banner lines 1-12 carry every A1 field: unit-id CU-141-plutus-apps-use-case-game, corpus-row CC-0141, repo IntersectMBO/plutus-apps, commit dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, path, source-sha256 7f54f265…, license Apache-2.0, purpose spending, base-commit 2c2700dcc…, date 2026-09-28, lane w4-cu-0141-cabol, reviewer `queued` — correct for a first-round artifact (not yet through an earlier round, so no reviewer id is appended). SOURCE.md carries the same fields. Apache-2.0 is permissive; no GPL/AGPL hygiene issue (A8). `DATE-WRITTEN. "2026-09-28"` matches the header date.

### 6. Parse evidence — PASS (no finding; reproduced)

- Recorded in VERIFICATION.md: command `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`, snapshot copy), exit 1, state parse-rejected-route-prelock, first diagnostic `…CU-141-plutus-apps-use-case-game.cabol:104:36: examples/corpus-idiomatic/cardano-2`.
- Reproduced by me: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-141-plutus-apps-use-case-game/CU-141-plutus-apps-use-case-game.cabol` → **exit 1**, diagnostic `…cabol:104:36: … Syntax error / Error: Unknown keyword '0'` pointing at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the same locked-form rejection the style guide records for LOCK itself at its 10:36 (`Error: Unknown keyword '0'`, sections/cabol.md A6 caveat). The rejection stems from the sanctioned `TAG 0` locked form, not from any unsanctioned construct, and is logged — A6 satisfied.

## Checks run (this session)

1. `shasum -a 256` on corpus source → `7f54f265ffa2d2837913421ac50fc6d7699d041064537edcac34962e8dd9e044` (matches ask pin and SOURCE.md).
2. `shasum -a 256` on artifact → `751a6f5ec52427bf6944fe33cb3d1297f31ce9d2b525cd38e3fdbcbd8febbc05` (matches ask pin).
3. Full read of Alonzo.hs (203 lines) — policy, types, endpoints, all banner line-citations.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, `104:36 … Unknown keyword '0'` (reproduces VERIFICATION.md; no dune build/make run — the existing executable was used).
5. Read of REVIEW-RUBRIC.md, sections/cabol.md (style guide), LOCK fixture, PHASE8-DESIGN-ACTIONS.html LD-C3/LD-C4 sections and the FC01 common-profile paragraph (lines 215-232).
6. Read of FC06 `ref.cabol` (canonical hashlock: `CALL "sha256" USING PREIMAGE RETURNING WS-HASH`, typed redeemer fields, `WS-HASH IS NOT EQUAL TO HASHLOCK`).
7. Inspection of accepted precedents: CU-021 (W1 hashlock — LINKAGE/procedure forms, `SECRET-DIGEST PIC X(32) USAGE BYTE-STRING`, OF-qualification, lane/author tokens), CU-024 (lane token), CU-149 (flagged-for-review convention, line 175), CU-111 (redeemer-ignored precedent banner).
8. Mechanical greps on the artifact: banned-form scan (CBL-25), tab/trailing check, TxInfo FILLER count (16), column discipline (headers col 8 / sentences col 12 / comments col 7).

## What I did NOT check

- No compiler/checker acceptance of the two disclosed compositions beyond the authority text — the pre-lock route rejects the whole locked surface at line 104, so no post-parse pass exists at this base commit to exercise `OPTIONAL`-on-typed-leaf or the typed REDEEMER leaf mechanically. My sanction ruling (and thus a6_confirmed) rests on the LD-C3/CBL-09/checked-view authority analysis recorded above, which is the review's job per rubric §5; route acceptance is explicitly not the legality test.
- The sibling-language artifacts (.pascard/.abas/.karda/.clog) and their LIMITATIONS sections were read only for unit-consistency of the GameParam decision; their cells are separately reviewed.
- `covIdx`, `gameAddress`, `gameInstance` — read in the source, tooling/address plumbing with no on-chain policy; exclusion from the artifact follows the recorded off-chain convention and was not separately re-litigated.
- No dune build or make was run (forbidden by the ask); the existing `_build/install/default/bin/cabol` symlink (dated Sep 28 21:15) was used as-is and worked.

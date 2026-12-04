# W7 round-1 senior review — CU-134-plutus-scaffold × cabol

- **Verdict: REVISE** (one class-1 disclosure correction; classes 2/3/5/6 clean, class 4 clean of REJECT triggers)
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned; the parse failure is reproduced and logged below)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance
  was exhausted. Date 2026-09-30 (review executed 2026-10-02). W7 round 1 (campaign plan T-21).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol`
  (sha256 `0a7155251fe795ec4c0ce6f2f0cfbff27efcb7f02ed8802b8d2072de2a188d62`, verified below)
- Source of record: `mlabs-haskell/the-plutus-scaffold` @ `26ff37dca7a529f3370b7a109f6bde8975d2ee7e`,
  `onchain/src/Plutarch/ExampleContracts.hs` (read in full, 104 lines; sha256 verified below)

## Six scored classes

### 1. Fidelity (blocking) — ONE FINDING (drives REVISE)

The rendered subject `nftMp` (source :20-32) is faithfully and completely translated:

- **Guard 1 "UTxO not consumed"** (:27-29, `pany` over `txInfo.inputs` with
  `pfield @"outRef" # x #== pdata ref`) → `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR
  MINT-AUTH-UTXO.` + `IF WS-AUTH-COUNT IS LESS THAN 1 REJECT BECAUSE "UTXO NOT CONSUMED"`
  (artifact:167-171). At-least-one direction preserved (pany ⇔ `< 1` rejects); the
  tally-projects-outRef device is the accepted CU-201 idiom (CU-201 `.cabol:133-141`).
- **Guard 2 "Wrong NFT mint amount"** (:30-31, `PValue.pvalueOf # mint # ownSym # tn #== 1`)
  → `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-TOKEN-NAME RETURNING WS-MINT-QTY.`
  + `IF WS-MINT-QTY IS NOT EQUAL TO 1 REJECT BECAUSE "WRONG NFT MINT AMOUNT"` (artifact:178-183).
  Exact-quantity operator preserved; both message literals preserved. Crucially the artifact does
  NOT import CU-201's extra single-policy/single-name cardinality guards — the source checks only
  the one (ownSym, tn) quantity, and so does the artifact. Correct per-source scoping.
- **ownSymbol** (:24-25, from the `PMinting` payload) → `02 MINTING-INFO USAGE DATA TAG 0. /
  03 POLICY-SYMBOL USAGE DATA.` binding `CURRENT-POLICY-ID` (artifact:156-157, 179) — the
  CU-201/CU-092 idiom, byte-identical layout to CU-201 `.cabol:89-90`.
- **Dead leading `PScriptHash` parameter** (:21, bound `_`, never checked) — not checked in the
  artifact, recorded as no-strengthening in banner (artifact:29-33) and LIMITATIONS.md:14. A2 clean.
- **Unused redeemer** (:21, fourth binder `_`) → opaque `02 REDEEMER USAGE DATA.`
  (artifact:149), any redeemer accepted, recorded (artifact:146-148; LIMITATIONS.md via banner
  CU-201 posture). A2 clean.
- **Incomplete `PMinting` match** (:24) → one `MINTING-INFO TAG 0` ScriptInfo declaration, so a
  non-minting invocation fails at the boundary decode — recorded in banner (artifact:66-68) and
  LIMITATIONS.md:17. Posture-matched, disclosed.
- **Parameters** `ref`/`tn` relocations are disclosed CBL-30(3) moves: `SELECT MINT-AUTH-UTXO
  ASSIGN TO UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` (artifact:103-104; CU-092 `.cabol:121`,
  CU-165 `.cabol:174`, CU-203 `.cabol:96` precedents) and `WS-TOKEN-NAME PIC X(32) VALUE SPACES`
  (artifact:113-114; CU-084 `VALUE SPACES` spelling per CBL-30(3); FC04 `SCR-MINTED-NAME
  PIC X(32)` width). Net acceptance relation stated per CBL-28 (artifact:85-91; LIMITATIONS.md:15).
- **Subject selection (CBL-29)**: the module's four exports are all accounted for — `alwaysSucceeds`
  (:17-18), `nftMp` (:20-32, rendered), `mkSimpleMP`/`pmkSimpleMP` (:41-59, Constr 0/1 arms and both
  sign guards accurately summarized), `mkPasswordValidator`/`pmkPasswordValidator` (:66-85) — banner
  artifact:44-68 + LIMITATIONS.md:9-11. Line citations all verified against the source.

**F-1 (class 1, repairable): the dropped-sibling disclosure of `mkPasswordValidator` mislabels the
plaintext-password channel as the datum.** Artifact banner artifact:53-54: "a spending validator
checking psha3_256 pw == pwHash over a **plaintext password datum**", and LIMITATIONS.md:11:
"checking **psha3_256(datum pw)** == parameter pwHash". In the source the plaintext password is the
**redeemer**: `mkPasswordValidator = plam $ \pwstr _ pwD cxt` (:81) binds `pwD` in the
PValidator redeemer position (PUnit datum ignored), decodes it with `pasByteStr # pwD` (:83), and
`pmkPasswordValidator` checks `psha3_256 # pw` (:76-77) against the parameter hash; the snapshot's
own offchain driver confirms the channel — `offchain/src/Validator.purs:79`: "by providing the
password **in the redeemer**". The same unit's LIMITATIONS sections for the other languages record
it correctly (pascard, LIMITATIONS.md:29 "redeemer-carried plaintext password"; adabasic,
LIMITATIONS.md:40 "Raw bytestring redeemer: no SELECT CASE labels written"), so the cabol cell
contradicts both its source and its sibling disclosures. CBL-29 requires the dropped alternative to
be disclosed; a disclosure that misstates the source's argument structure is a defective recording
(not a silent simplification — the policy check, the parameter side, and the source's own :61-65
never-deploy warning are all recorded correctly). The rendered `nftMp` policy is unaffected.
**Correction (exact, two spots, nothing else changes):**
1. artifact `.cabol:54`: "over a plaintext password datum" → "over a plaintext password redeemer"
   (cite source :81 `pwD` redeemer binder, :83 `pasByteStr # pwD`, and/or offchain
   `Validator.purs:79`).
2. `LIMITATIONS.md:11` (cabol section): "psha3_256(datum pw)" → "psha3_256(redeemer pw)".

### 2. Surface legality (blocking) — PASS

Every executable form is sanctioned (LOCK / FC00–FC07 / style guide / accepted precedents):

- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5; CBL-04) — and correctly **no**
  `SCRIPT-PURPOSE.` on the locked tagged LINKAGE (CBL-04/LD-C3; MINTING-INFO TAG 0 is the one
  purpose declaration, artifact:151-157).
- `ON-CHAIN-IO SECTION.` / `REFERENCE-INPUT-CONTROL.` / `SELECT … ASSIGN TO UTXO-REFERENCE`
  (FC04:18-22).
- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  `03 FILLER USAGE DATA. *> …` / `02 REDEEMER USAGE DATA.` (LOCK:10-31, CBL-09); the full 16-field
  TxInfo positional layout matches LOCK:12-29 field-for-field with `MINT-VALUE` typed at the mint
  position — identical to accepted CU-201 `.cabol:63-83`.
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC.` (CU-201:65, CU-092:145, CU-165:208, CU-203:127);
  `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (12+ accepted artifacts, first at
  CU-084:67).
- `INSPECT … TALLYING … FOR <select-name>` (FC04:50-51; GRAMMAR §5 tallying-only INSPECT, CBL-25);
  `CALL "value-of-mint-asset" USING … RETURNING …` (documented builtin spelling, LD-C4; CU-116:210,
  CU-129:301, CU-201:127); word relationals `IS LESS THAN` / `IS NOT EQUAL TO` (CBL-13);
  `REJECT BECAUSE` + `ACCEPT.` (CBL-07); `END CONTRACT` (CBL-01).
- No invented syntax, no `SCRIPT-PURPOSE` on a tagged artifact, no pseudo-imports, no embedded
  UPLC, no cross-language leakage (no Haskell path spellings — CBL-12 clean).
- Header conventions fleet-consistent: `purpose: minting+spending` records the module span exactly
  as accepted W3 CU-092 `.cabol:8` does; lane `w7-cu-0134-cabol` matches the unit-slug fleet form
  (w3-cu-0203, w7-cu-0226, w7-cu-0165); `reviewer: queued (…)` matches the fleet form
  (CU-203:12, CU-165:12, CU-226:12).
- The route rejection is A6 evidence, not a defect: the diagnostic points at line 125 col 36, the
  locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form — the same form LOCK itself is rejected on
  (style-guide A6 caveat: LOCK errors at 10:36 on its identical line).

Subject selection is disclosed per CBL-29 (banner + LIMITATIONS together). Unit-level posture
divergence (adabasic/karda render the spending password validator; cabol/pascard/cardalog render
minting nftMp) is a controller reconciliation item per the ask, not a per-cell defect — the cabol
cell discloses its choice and names the rule.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical mint idiom (FC04 + accepted CU-201): same paragraph name
`VALIDATE-NFT-MINT.` (FC04:47), numbered policy-step comments (CBL-23, FC04:49-70 style),
`WS-` scratch groups with `PIC 9(2)` counter and `PIC S9(18) USAGE COMP-5` quantity (CBL-21/22,
byte-identical to CU-201:53-58), distinct reject literals (CBL-07), verb-shaped paragraph (CBL-20),
`CONTRACT-ID. CU-134-NFT-MP.` unit-derived and subject-accurate (CBL-20). Column layout verified
mechanically: structural lines (`02 TX-INFO`, `02 REDEEMER`, `02 MINTING-INFO`, 05-level items)
start at col 11 and division headers at col 8 — byte-identical indentation to LOCK:11/31/34 and
CU-201 (CBL-02). No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — clean of REJECT triggers; F-1 recorded above

Every testable claim in SOURCE.md / LIMITATIONS.md (cabol section) / the banner audited:

- Both sha256 claims reproduce exactly (artifact `0a7155…`, source `82215416…` — see checks).
- "Parse check NOT run [by lane]" (LIMITATIONS.md:16,19) vs VERIFICATION.md:11-14 controller-run
  record — mutually consistent, and the record itself is real: my rerun is byte-identical (below).
- License disclosure: "no licence file and no cabal licence field" verified against the snapshot —
  `find … -iname "*licen*"` returns nothing at the snapshot root; `grep -i license` over every
  snapshot `.cabal` returns no match (only `copyright: MLabs` at
  `onchain/mlabs-plutus-template-onchain.cabal:6`); `license: unknown` recorded verbatim, never
  upgraded; W7 user-ruling promotion of 2026-09-30 disclosed. Disclosure judged (the underlying
  question is user-settled).
- All banner line-citations verified against the source: nftMp 20-32, `_` binder 21, guards 27-29
  and 30-31, ownSymbol 24-25, pguardC 89-90, alwaysSucceeds 17-18, mkSimpleMP 41-59 (PMintTokens
  Constr 0 / PBurnTokens Constr 1 in declaration order :35-36 with PlutusTypeData; `> 0` :50-51,
  `< 0` :53-54; ptryFrom wrapper :57-59), mkPasswordValidator 66-85, never-deploy flag 61-65,
  incomplete match 24. All accurate.
- Cited precedents exist as described: CU-092:121 and CU-165:174 (placeholder spelling, and its
  standing review flag honestly re-carried), CU-201 MINTING-INFO/CURRENT-POLICY-idiom (:89-90,
  :102, :127), CU-023 fail-closed VALUE SPACES posture (:139-151), CU-044 `CALL "sha3_256"`
  spelling (:190), CU-084 `PIC X(28) VALUE SPACES` per CBL-30(3).
- Net acceptance relation present and correct (CBL-28): resolved ⇔ neither weaker nor stronger
  (guards are the source's own two, conjunct same order); unresolved ⇔ stronger (fail-closed) —
  and the fixed-width token-name limitation is disclosed rather than hidden.
- The one claim that fails the audit is F-1 (the datum/redeemer channel label on the dropped
  sibling). It is not an overstated fidelity claim about the rendered policy, not a missing
  limitation, and not fake verification data — no REJECT trigger; recorded as the class-1
  repairable finding above.

### 5. License/provenance (blocking) — PASS

Header (artifact:1-12) carries every A1 field with correct values: unit id CU-134-plutus-scaffold,
row CC-0134, repo, pin `26ff37dca7a529f3370b7a109f6bde8975d2ee7e`, path, source sha256 (matches my
hash), `license: unknown` verbatim per the row's empty record (banner caveat artifact:18-25; judge
the disclosure — the license question is user-settled 2026-09-30), base commit, date 2026-09-30,
lane `w7-cu-0134-cabol`, `reviewer: queued` (correct for a first-round artifact; never self-filled
per CBL-30(1)). SOURCE.md and LIMITATIONS.md agree with the header on every field.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md:11-14 records command (`dune exec cabol -- parse <artifact>`, executed via
`_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, and
the diagnostic. I reproduced the run myself (below): exit 1, first diagnostic line byte-identical
to VERIFICATION.md:14, caret on the `0` of the locked `USAGE DATA TAG 0` form at line 125 — the
same sanctioned form LOCK is rejected on. A5/A6 satisfied; the artifact is
accepted-pending-route material once F-1 lands.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol; git read-only; no writes outside this dossier)

1. `shasum -a 256` artifact → `0a7155251fe795ec4c0ce6f2f0cfbff27efcb7f02ed8802b8d2072de2a188d62` (matches ask).
2. `shasum -a 256` source → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` (matches ask).
3. Read the corpus source in full (104 lines, `ExampleContracts.hs`); audited every export's literals/branches/operators against the artifact + LIMITATIONS.
4. Read rubric, style guide `sections/cabol.md`, LOCK (hash `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` — matches guide pin), FC04 ref, CU-201 ref in full.
5. `_build/install/default/bin/cabol parse …/CU-134-plutus-scaffold.cabol` → **exit 1**, first
   diagnostic `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol:125:36`
   (byte-identical to VERIFICATION.md:14; then `Error: Unknown keyword '0'` with the caret on the
   `TAG 0` line, as the style-guide A6 caveat predicts for locked forms).
6. Column-layout check (awk first-nonblank-column survey + `cat -A` compare vs LOCK/CU-201 structural lines) — byte-identical.
7. Precedent greps across `examples/corpus-idiomatic/`: `value-of-mint-asset` (CU-116/CU-129/CU-201 and more), `MAP-OF BYTESTRING TO DATA` (12+), `USAGE DATA OCCURS DYNAMIC` (CU-203/165/201/092/051), `MINTING-INFO … TAG 0` (12+), `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` (CU-092:121, CU-165:174, CU-203:96), `purpose: minting+spending` (accepted W3 CU-092:8), reviewer/lane line formats (CU-203/165/226), CU-044 sha3_256 (:190), CU-023 VALUE-SPACES fail-closed (:139-151) — all as cited by the artifact.
8. License verification in the snapshot: no licence file (`find … -iname "*licen*"` empty), no `license:` field in any snapshot `.cabal` (`grep -i license` no matches; `copyright: MLabs` at onchain cabal :6).
9. Offchain ground truth for F-1: `grep -rn -i password …/offchain/src/` → `Validator.purs:79` "by providing the password in the redeemer".
10. Sibling-review calibration read: `reviews/w7-r1/CU-134-plutus-scaffold-adabasic/REVIEW.md` and `reviews/w7-r1/CU-133-plutus-cardano-samples-cabol/REVIEW.md` (verdict severity only; no self-report reconstructed).

## What I did NOT check

- The other four language cells' artifacts and gates beyond what bears on this cell's disclosures
  (their disclosures were read where they bear on the unit; their cells are separate reviews).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) was read or written; I took the ask's statement that prior-wave
  units are accepted precedent context.
- No dune build / make (prohibited). The prebuilt `_build/install/default/bin/cabol` (symlink to
  `default/src/cabol.exe`) was used as-is; the working tree carries modified
  `src/parser/lexer.mll` / `src/parser/syntax_helper.ml`, and I did not verify the binary's
  freshness against those sources — immaterial here because my rerun reproduced VERIFICATION.md's
  recorded diagnostic byte-for-byte.
- Corpus code was never executed; the only code executed was the campaign's own parse gate on the
  artifact (the check the ask names).
- The underlying license question (user-settled 2026-09-30; disclosure judged only, per the ask).
- Runtime semantics of `value-of-mint-asset` / the tally against an unresolved SELECT placeholder
  (compiler behavior; untestable without a build — the fail-closed claim is taken as the disclosed
  CU-023/CU-040 posture, consistent with precedent, not as executed proof).

## Notes for the controller (non-blocking)

- **Reconciliation item (per the ask, not a per-cell defect):** the unit tells two subject stories
  (adabasic/karda → spending password validator; cabol/pascard/cardalog → minting nftMp). The cabol
  cell discloses its CBL-29 strength-ladder choice in banner and LIMITATIONS; per-unit consistency
  is controller-owned (LIMITATIONS.md:19 says so).
- Once F-1's two-word correction lands from a fresh revise lane, this artifact is
  accepted-pending-route material (a6_confirmed true; the route rejects the locked surface exactly
  as LOCK is rejected).
- F-1's mislabel appears in the cardalog section of the same LIMITATIONS.md
  ("the plaintext-password datum is a raw bytestring (:83)", LIMITATIONS.md:71) — outside this
  cell's scope, flagged here for the cardalog/karda reviewers and the controller's unit-level pass.

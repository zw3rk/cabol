# W7 round-2 FINAL senior review — CU-134-plutus-scaffold × cabol

- **Verdict: ACCEPT — recorded accepted-pending-route** (zero blocking findings across all six rubric classes; `a6_confirmed` = true and the route rejects the locked surface exactly as LOCK itself is rejected)
- **Corrections (round 1, F-1): BOTH APPLIED EXACTLY** — verified on the current bytes and by git diff against the round-1 commit; see §1.
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance
  was exhausted. Date 2026-09-30 (review executed 2026-10-02). W7 review round 2 (campaign plan T-21/L-5;
  this is the second and final revise round).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol`
  (sha256 `2bb462efff409111780921d5f5d70f05299a0c111a83f6bcf62b436501340eaf`, verified below —
  the hash moved from round 1's `0a7155251fe795ec4c0ce6f2f0cfbff27efcb7f02ed8802b8d2072de2a188d62`
  because the revision landed)
- Source of record: `mlabs-haskell/the-plutus-scaffold` @ `26ff37dca7a529f3370b7a109f6bde8975d2ee7e`,
  `onchain/src/Plutarch/ExampleContracts.hs` (read in full, 104 lines; sha256 verified below)

## 1. Round-1 corrections — verification on the current bytes

Round 1 (REVISE) had exactly one finding, F-1, with two exact corrections: the dropped-sibling
disclosure of `mkPasswordValidator` mislabeled the plaintext-password channel as the **datum**
when the source puts it in the **redeemer**.

1. **artifact `.cabol:54` — APPLIED EXACTLY.** Round-1 bytes at `0851e64b7` read
   `*    plaintext password datum, which the source itself flags`; current bytes read
   `*    plaintext password redeemer, which the source itself flags` (artifact:54, read this
   session). `git diff 0851e64b7 HEAD -- …​/CU-134-plutus-scaffold.cabol` shows exactly that
   one word on that one banner line and **nothing else** — the file is otherwise byte-identical
   to what round 1 scored; working tree equals HEAD for this file.
2. **`LIMITATIONS.md:11` (cabol section) — APPLIED EXACTLY.** The diff for the same commit pair
   shows `psha3_256(datum pw)` → `psha3_256(redeemer pw)` on that one line and nothing else in
   the file.

The corrected disclosure is now **true against the source**: `mkPasswordValidator = plam $ \pwstr
_ pwD cxt` (:81) binds `pwD` in the PValidator redeemer position (PUnit datum ignored), decodes
it with `pasByteStr # pwD` (:83), and `pmkPasswordValidator` (`plam $ \pwHash _ pw _`, :75;
type `PByteString :--> PUnit :--> PByteString` with the :71 comment `Password in "plaintext" -
bad!`) checks `psha3_256 # pw` (:76-77) against `pwHash`. The snapshot's own offchain driver
confirms the channel — `offchain/src/Validator.purs:79`: "by providing the password in the
redeemer." (all read this session). No deviation, no scope creep in the revision.

## 2. Fresh scoring — six rubric classes

### Class 1: Fidelity (blocking) — PASS

The rendered subject `nftMp` (source :20-32) is faithfully and completely translated; the
revision (one comment word) touched nothing in the executable policy:

- **Guard 1 "UTxO not consumed"** (:27-29, `pany` over `txInfo.inputs` with
  `pfield @"outRef" # x #== pdata ref`) → `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR
  MINT-AUTH-UTXO.` + `IF WS-AUTH-COUNT IS LESS THAN 1 REJECT BECAUSE "UTXO NOT CONSUMED"`
  (artifact:167-171). At-least-one direction preserved (pany ⇔ `< 1` rejects); the
  tally-projects-outRef device is the accepted CU-201 idiom (CU-201:133-141).
- **Guard 2 "Wrong NFT mint amount"** (:30-31, `PValue.pvalueOf # getField @"mint" txInfo #
  ownSym # tn #== 1`) → `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-TOKEN-NAME
  RETURNING WS-MINT-QTY.` + `IF WS-MINT-QTY IS NOT EQUAL TO 1 REJECT BECAUSE "WRONG NFT MINT
  AMOUNT"` (artifact:178-183). Exact-quantity operator preserved; argument order identical to
  CU-201:127-128 (`CURRENT-POLICY-ID`, name). The artifact correctly does **not** import
  CU-201's extra single-policy/single-name cardinality guards — the source checks only the one
  (ownSymbol, tn) quantity (verified: the source body has exactly the two pguardC guards).
- **Guard order preserved** (source evaluates the consumption guard first; CU-134 renders it
  first — unlike CU-201, which orders the census last; CU-134 follows its own source, correct).
- **ownSymbol** (:24-25, from the `PMinting` payload field `_0`) → `02 MINTING-INFO USAGE DATA
  TAG 0. / 03 POLICY-SYMBOL USAGE DATA.` binding `CURRENT-POLICY-ID` (artifact:151-157, 179) —
  byte-identical layout to CU-201:85-90 and CU-092:172 (both verified this session).
- **Dead leading `PScriptHash` parameter** (:21, bound `_`, never checked) — not checked in the
  artifact; recorded as no-strengthening (banner:29-33; LIMITATIONS:14). A2 clean.
- **Unused minting redeemer** (:21, fourth binder `_`) → opaque `02 REDEEMER USAGE DATA.`
  (artifact:149), any redeemer accepted exactly as in the source; recorded (artifact:146-148).
  A2 clean.
- **Incomplete `PMinting` match** (:24) → one `MINTING-INFO TAG 0` ScriptInfo declaration, so a
  non-minting invocation fails at the boundary decode — recorded (banner:55-68;
  LIMITATIONS:17). Posture-matched, disclosed.
- **Parameter relocations** are disclosed CBL-30(3) moves: `SELECT MINT-AUTH-UTXO ASSIGN TO
  UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` (artifact:103-104; CU-092:121, CU-165:174,
  CU-203:96 all verified this session, the standing unattested-verbatim flag honestly
  re-carried) and `WS-TOKEN-NAME PIC X(32) VALUE SPACES` (artifact:113-114; FC04:38
  `SCR-MINTED-NAME PIC X(32)` width; CU-023:151/CU-040:153/CU-084:50 fail-closed VALUE SPACES
  spellings all verified). Net acceptance relation stated per CBL-28 and logically verified
  (banner:85-91; LIMITATIONS:15): resolved ⇒ neither weaker nor stronger (same two guards,
  same direction, same order); unresolved ⇒ reject-all (stronger).
- **Subject selection (CBL-29)**: all four exports accounted for — `alwaysSucceeds` (:17-18),
  `nftMp` (:20-32, rendered), `mkSimpleMP`/`pmkSimpleMP` (:41-59, Constr 0/1 in declaration
  order :35-36 with PlutusTypeData :39, `> 0` :50-51, `< 0` :53-54, ptryFrom wrapper :57-59 —
  all line citations re-verified against the source this session), `mkPasswordValidator`/
  `pmkPasswordValidator` (:66-85, **now correctly described over the redeemer channel**),
  never-deploy warning :61-65, incomplete match :24. Banner:44-68 + LIMITATIONS:9-11.

### Class 2: Surface legality (blocking) — PASS

Every executable form is sanctioned; I inventoried all of them against LOCK/FC00-FC07/style
guide/precedents:

- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5; CBL-04) and correctly **no**
  `SCRIPT-PURPOSE.` on the locked tagged LINKAGE (CBL-04 exception clause / LD-C3;
  MINTING-INFO TAG 0 is the one purpose declaration, artifact:151-157).
- `ON-CHAIN-IO SECTION.` / `REFERENCE-INPUT-CONTROL.` / `SELECT … ASSIGN TO UTXO-REFERENCE`
  (FC04:18-22); `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05).
- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA
  TAG 0.` / `03 FILLER USAGE DATA. *> …` / `02 REDEEMER USAGE DATA.` (LOCK:10-31, CBL-09).
  The 16-field TxInfo positional layout matches LOCK:12-29 field-for-field (1 inputs →
  TX-INPUT, 5 mint → MINT-VALUE, 8-9 unused → FILLER with comments, LOCK's TIME-RANGE/
  SIGNATORY intentionally FILLER'd here); identical to CU-201:63-83.
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC.` (CU-201:65; 6 artifacts carry the exact form);
  `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (23 artifacts; CU-201:71, CU-084:67);
  `02 MINTING-INFO … TAG 0` (21 artifacts) — all counted by grep this session.
- `INSPECT … TALLYING … FOR <select-name>` (FC04:50-51; tallying-only INSPECT per GRAMMAR
  §5:145-147/CBL-25); `CALL "value-of-mint-asset" USING … RETURNING …` (documented builtin
  spelling, LD-C4; 29 artifacts incl. CU-201:127); word relationals `IS LESS THAN` /
  `IS NOT EQUAL TO` (CBL-13; FC03:64, FC04:52); `REJECT BECAUSE` + `ACCEPT.` (CBL-07);
  `END CONTRACT` (CBL-01).
- **Column layout verified mechanically**: division/paragraph/01-level entries at col 8,
  02-level at col 11, 03-level at col 14, `*` comments at col 7, PROCEDURE sentences at col
  12+ — byte-identical to LOCK (LOCK: 8/11/14/7) and CU-201 (awk first-nonblank-column
  survey, artifact lines 1-187; no tabs; no trailing whitespace; the one >80-char line is the
  source-sha256 provenance comment at :6, matching CU-201:6 len 87 and CU-092's 87/97-char
  provenance/banner lines — fleet form).
- No invented syntax, no `SCRIPT-PURPOSE` on a tagged artifact, no pseudo-imports, no embedded
  UPLC, no cross-language leakage in code (banner comments quoting the upstream Haskell
  identifiers are the CU-201-precedented source-description form, cf. CU-201:22, 134-136 —
  CBL-12 governs code references, which contain none).
- The route rejection is A6 evidence, not a defect: the diagnostic caret sits on the locked
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` form at :125:36 — the identical form LOCK itself
  is rejected on (style guide A6 caveat: LOCK at 10:36; guide re-verified this session, both
  authority hashes match pins).

Subject selection disclosed per CBL-29/W7 multi-validator rule (CLG-18/PAS-20 siblings named
in the ask); unit-level posture divergence across the unit's five languages (adabasic/karda →
spending password validator; cabol/pascard/cardalog → minting nftMp) is a controller
reconciliation item per the ask, not a per-cell defect — this cell discloses its choice and
names the rule (banner:44-68; LIMITATIONS:19).

### Class 3: Idiomaticity (quality) — PASS

Reads like the canonical mint idiom (FC04 + accepted CU-201): same paragraph name
`VALIDATE-NFT-MINT.` (FC04:47), numbered policy-step comments (CBL-23; FC04:49,56,65 style),
`WS-` scratch groups byte-identical to CU-201's (`WS-AUTH-COUNT PIC 9(2)` artifact:120 vs
CU-201:57; `WS-MINT-QTY PIC S9(18) USAGE COMP-5` artifact:117 vs CU-201:58/FC04:39), distinct
reject literals (CBL-07), verb-shaped paragraph and unit-derived subject-accurate CONTRACT-ID
`CU-134-NFT-MP.` (CBL-20), uppercase `REJECT BECAUSE` literals matching the accepted-fleet
convention (CU-203:181-211, CU-165:251-285 — all uppercase; the source's mixed-case trace
wording is preserved verbatim in the banner at :36-38, and message strings are not
acceptance-policy data). No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### Class 4: Honesty (blocking) — PASS (clean of REJECT triggers)

Every testable claim audited (see §3 for commands):

- Both sha256 claims reproduce exactly (artifact `2bb462…`, source `82215416…`).
- "Parse check NOT run [by lane]" (LIMITATIONS:16,19) vs VERIFICATION.md:11-14 controller-run
  record — mutually consistent, and my own rerun reproduces the record byte-identically
  (§3 check 5).
- License disclosure verified against the snapshot: `find …​ -iname "*licen*"` returns nothing;
  `grep -ri license …​ --include="*.cabal"` exit 1 (no field in any snapshot cabal; only
  `copyright: MLabs` at `onchain/mlabs-plutus-template-onchain.cabal:6`); the snapshot's
  `.corpus-provenance.json` carries `"license_files": []`. `license: unknown` recorded
  verbatim, never upgraded; the W7 user-ruling promotion of 2026-09-30 disclosed
  (banner:19-24). Disclosure judged (the underlying question is user-settled).
- All banner line-citations re-verified against the source in full this session: nftMp 20-32,
  `_` binder 21, guards 27-29 / 30-31, ownSymbol 24-25, pguardC 89-90, alwaysSucceeds 17-18,
  mkSimpleMP 41-59 (Constr 0/1 at 35-36, `> 0` at 50-51, `< 0` at 53-54, wrapper 57-59),
  mkPasswordValidator 66-85, warning 61-65, incomplete match 24. All accurate — including the
  **corrected** redeemer-channel description (verified against :75, :81, :83 and offchain
  `Validator.purs:79`).
- Cited precedents exist as described (all read this session): CU-092:8 purpose token
  `minting+spending` (identical multi-export-module situation), CU-092:121 / CU-165:174 /
  CU-203:96 placeholder spellings, CU-201:85-90/:127-128 idiom, CU-044:718-722
  `CALL "sha3_256"` spellings, CU-023:151 / CU-040:153 / CU-084:50 VALUE SPACES fail-closed
  spellings, FC04:38 PIC X(32) token-name width, CU-092:172 MINTING-INFO form.
- Net acceptance relation present, disclosed, and logically correct (CBL-28).
- No overstated fidelity claim, no missing limitation, no fake verification data.

### Class 5: License/provenance (blocking) — PASS

Header (artifact:1-12) carries every A1 field with correct values: unit id, row CC-0134, repo,
pin `26ff37dca7a529f3370b7a109f6bde8975d2ee7e`, path, source sha256 (matches my hash),
`license: unknown` verbatim per the row's empty corpus record (banner caveat :18-25; the
underlying license question is user-settled 2026-09-30 and the disclosure satisfies W7),
base commit, date 2026-09-30, lane `w7-cu-0134-cabol` (unit-slug fleet form: w3-cu-0203,
w7-cu-0226, w7-cu-0165), `reviewer: queued (…)` — correct for a second-round artifact that is
not yet accepted (never self-filled per CBL-30(1); the ask confirms queued-plus-prose is the
correct form for this round). SOURCE.md and LIMITATIONS.md agree with the header on every
field.

### Class 6: Parse evidence (blocking) — PASS

VERIFICATION.md:11-14 records command (`dune exec cabol -- parse <artifact>`, executed via
`_build/install/default/bin/cabol`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. **Reproduced by me this session**: exit 1,
first diagnostic line `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/
examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol:125:36`
— byte-identical to VERIFICATION.md:14 (no line shift: the revision was same-line-count; the
caret sits on the `0` of the locked `USAGE DATA TAG 0` form, then `Error: Unknown keyword '0'`
— exactly the A6-predicted rejection for a sanctioned locked form). A5/A6 satisfied;
**a6_confirmed = true**: every locked-surface form in the artifact is authority-sanctioned
(§2 inventory) AND the parse failure is reproduced and logged.

## 3. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol; git read-only; no writes outside this dossier)

1. `shasum -a 256` artifact → `2bb462efff409111780921d5f5d70f05299a0c111a83f6bcf62b436501340eaf` (matches ask).
2. `shasum -a 256` source → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` (matches ask).
3. Read the corpus source in full (104 lines, `ExampleContracts.hs`); audited every export's
   literals/branches/operators against the artifact + LIMITATIONS; re-verified the F-1 ground
   truth (`pwD` redeemer binder :81, `pasByteStr # pwD` :83, `psha3_256 # pw` :76-77) and the
   offchain confirmation `offchain/src/Validator.purs:79`.
4. Read the rubric, style guide `sections/cabol.md` (374 lines, all rules CBL-01..30), LOCK in
   full, FC04 in full, CU-201 in full; `shasum -a 256` LOCK → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` and AUTH HTML →
  `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` — both match the guide's pins.
5. `_build/install/default/bin/cabol parse …/CU-134-plutus-scaffold.cabol` → **exit 1**, first
   diagnostic `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.cabol:125:36`
   (byte-identical to VERIFICATION.md:14; then `Error: Unknown keyword '0'` with the caret on
   the `TAG 0` line, the A6-predicted form).
6. Round-1 correction verification on the exact bytes: `git show 0851e64b7:…​/CU-134-plutus-scaffold.cabol
   | shasum` → `0a715525…` (round-1's recorded hash — confirms r1 scored those bytes);
   `git diff 0851e64b7 HEAD -- <artifact>` → exactly one word (datum→redeemer, banner :54);
   `git diff 0851e64b7 HEAD -- <LIMITATIONS.md>` → exactly one word (datum→redeemer, :11);
   `git diff HEAD -- <both>` → empty (worktree == HEAD).
7. Column-layout check (awk first-nonblank-column survey, artifact vs LOCK/CU-201 structural
   lines — byte-identical 8/11/14/7 pattern); whitespace scan (no tabs, no trailing
   whitespace; one 87-char provenance banner line, matching CU-201:6/CU-092's 87/97-char
   lines).
8. Precedent greps across `examples/corpus-idiomatic/` (counts this session):
   `CALL "value-of-mint-asset"` 29 files, `USAGE DATA MAP-OF BYTESTRING TO DATA` 23,
   `USAGE DATA OCCURS DYNAMIC` 6, `02 MINTING-INFO      USAGE DATA TAG 0` 21,
   `UTXO-REFERENCE "TO_BE_FILLED_BY_COMPILER"` 4 (CU-203/CU-165/CU-092/CU-134);
   line-level verification of CU-092:8/121/172, CU-165:174, CU-203:96/181-211,
   CU-044:190-191/718-722, CU-023:151, CU-040:153, CU-084:50/67, CU-201:63-90/127-141,
   CU-165:251-285, FC04:5/18-22/38/47-71.
9. License verification in the snapshot: `find …​ -iname "*licen*"` (plus copying/notice)
   → empty; `grep -ri license …​ --include="*.cabal"` → exit 1; the only copyright field is
   `copyright: MLabs` at `onchain/mlabs-plutus-template-onchain.cabal:6`; snapshot
   `.corpus-provenance.json` → `"license_files": []`.
10. Sibling-review calibration: round-1 dossier for this cell read in full (corrections
    extracted and verified above); cardalog sibling's r1 verdict checked (ACCEPT — see
    finding 3 below for the persisting cross-cell note); the five CU-134 language headers'
    purpose tokens compared (SOURCE.md calibration, finding 2).

## 4. Findings (non-blocking observations — none drives the verdict)

1. **[non-blocking, controller reconciliation — carried from round 1, unchanged]** Unit-level
   subject split: adabasic/karda render the spending password validator; cabol/pascard/
   cardalog render minting nftMp. Each cell discloses its CBL-29 choice; per-unit consistency
   is controller-owned (LIMITATIONS:19 says so; the ask confirms this is a reconciliation
   item, not a per-cell defect).
2. **[non-blocking, companion formatting looseness]** SOURCE.md:21 (cabol section) reads
   `Purpose (header): minting (rendered subject nftMp; …)` while the cabol artifact header
   actually carries the module-span token `purpose: minting+spending` (artifact:8; CU-092's
   identical accepted form, LIMITATIONS:17 explains the token). The parenthetical discloses
   the full span accurately, so no claim in the line is false — but it paraphrases rather
   than quotes, unlike CU-092's SOURCE.md which quotes the header token exactly. Controller's
   companion-pass item; no artifact change needed.
3. **[non-blocking, cross-cell — persists from round 1's note]** LIMITATIONS.md:71 (the
   **cardalog** section of the shared unit companion) still reads "the plaintext-password
   datum is a raw bytestring (:83)" — the same source channel mislabel round 1 flagged for
   the cardalog/karda reviewers; the source puts the plaintext password in the redeemer
   (:81, :83; `Validator.purs:79`). The cardalog cell's own round-1 verdict was ACCEPT
   without ordering this correction, so it persists by that cell's choice; it is outside this
   cell's scope (this cell's own disclosures are corrected and verified) and does not affect
   the cabol verdict. Re-flagged here so the controller's unit-level pass sees it is still
   open.

## 5. What I did NOT check

- The other four language cells' artifacts and gates beyond what bears on this cell's
  disclosures (their banners/LIMITATIONS sections were read where they bear on the unit; each
  is a separate review).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) was read or written — hard law per the ask; the ask's statement
  that the ledger records the review is taken on the ask's authority.
- No dune build / make (prohibited). The prebuilt `_build/install/default/bin/cabol` (symlink
  to `default/src/cabol.exe`) was used as-is; I did not verify the binary's freshness against
  the working tree's parser sources — immaterial here because my rerun reproduced
  VERIFICATION.md's recorded diagnostic byte-for-byte.
- Corpus code was never executed; the only code executed was the campaign's own parse gate on
  the artifact (the check the ask names).
- The underlying license question (user-settled 2026-09-30; disclosure judged only).
- Runtime semantics of `value-of-mint-asset` / the tally against unresolved SELECT/VALUE
  SPACES placeholders (compiler behavior; untestable without a build — the fail-closed claim
  is taken as the disclosed CU-023/CU-040 posture, consistent with verified precedent, not as
  executed proof).
- Whether the r1-ordered corrections for OTHER cells landed correctly beyond the .abas
  CONTRACT-id change I incidentally saw in the unit diff (their round-2 reviews own that).

## 6. Verdict

**ACCEPT — recorded accepted-pending-route.** Both round-1 corrections applied exactly; zero
blocking findings in all six rubric classes scored fresh; `a6_confirmed` = true with the route
rejection reproduced and logged on an authority-sanctioned locked form. Per the round-2
verdict law this is FINAL — the artifact stands as-is.

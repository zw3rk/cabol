# REVIEW — CU-161-plinth-plutarch-comparison-smart-tokens- x cabol (W7 round 1)

**Verdict: REVISE** (one blocking class-2 surface-legality finding, repairable; two minor
findings carried in the revise notes). Not REJECT: no honesty breach — every testable
claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that I could check held up.

**a6_confirmed: false** — the parse failure was reproduced and logged by me (the
LOCK-class pre-lock rejection), but the artifact contains one construct that no authority
sanctions (the undeclared identifier `TX-REF-INPUTS`, finding F-1), so I cannot confirm
that every form the artifact uses is authority-sanctioned. accepted-pending-route is not
conferred this round; after the one-line F-1 fix this cell is a strong ACCEPT candidate.

**Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution
direction (CLAUDE.md); date 2026-09-30; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (campaign plan T-21).
Reviewer is not the author lane.

**Inputs:** artifact
`examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
(sha256 verified below); pinned source
`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/SmartTokens/Contracts/ProgrammableLogicBase.hs`
(read in full, 1162 lines, sha256 verified); companions SOURCE.md / LIMITATIONS.md /
VERIFICATION.md (audited, none credited as proof); rubric
`lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`; style authorities
`sections/cabol.md` (CBL-01..CBL-30), LOCK
`test/family/locked_fc01/family_vesting_claim.cabol`, FC00–FC07 exemplars (FC03/FC05
read in full), Phase 8 authority HTML (hash-verified). The translator self-report was
neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were audited
against reality, not credited.

---

## Class 1 — Fidelity (A2, A9): PASS (no blocking finding)

Subject: `mkProgrammableLogicGlobal` (source:1064-1161); the sibling export
`mkProgrammableLogicBase` (source:1037-1058) is the CBL-29 dropped alternative, disclosed
in the banner (`.cabol:30-38`) and LIMITATIONS.md line 9 with an accurate one-line policy
summary ("accepting iff some withdrawal entry's credential equals its parameter" —
matches source:1040-1058). One entry per artifact per CBL-01/CBL-24. Purpose preserved:
rewarding, never swapped (banner line 8; the source's own tag-2 gate at :455/:1125 pins
it); no `SCRIPT-PURPOSE.` emitted on the tagged linkage, per CBL-04.

Every rendered leg traced against the source:

- Redeemer dispatch: `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 (proofs, mintProofs)`
  / `WHEN CONSTR 1 (directoryNodeIdx, inputIdxs, outputsStartIdx, lengthInputIdxs)`
  (`.cabol:306-317`). I verified the constructor order and field order in the snapshot
  sibling type files the banner pins: `Types/ProgrammableLogicGlobal.hs` — Haskell
  `TransferAct{transferProofs, mintProofs} | SeizeAct{directoryNodeIdx, inputIdxs,
  outputsStartIdx, lengthInputIdxs}` and the Plutarch twin `PProgrammableLogicGlobalRedeemer`
  with the same order (DeriveAsDataStruct). Both sha256s match the banner's pins (see
  checks). Integer binds use PIC S9(18) COMP-5 (FC05 PIC-driven unwrap); the two proof
  lists bind opaque `USAGE DATA`, disclosed (`.cabol:168-171`, LIMITATIONS line 18).
- TransferAct — rewarding ScriptInfo (source:455, applied :1125): `data-constr-tag` of
  the boundary ScriptInfo, reject unless 2 (`.cabol:328-334`). Correctly arm-scoped: I
  confirmed the source's SeizeAct conditions list (:1148-1160) contains no
  `isRewardingScriptInfo`, so a static `REWARDING-INFO TAG 2` linkage decode would reject
  SeizeAct transactions the source accepts — the artifact's reasoning for the dynamic
  check is sound and honestly recorded (LIMITATIONS line 19).
- TransferAct — first-withdrawal existence (source:1090 `phead` errors on empty):
  step-1 bind + reject-if-absent (`.cabol:341-350`). Verdict-equivalent to the source's
  error; the bound `WS-CACHED-TRANSFER-SCRIPT` is unconsumed and disclosed as such.
- SeizeAct — directory-node positional lookup (source:1135): negative index rejects
  (source's `dropFast`/`dropR` descends forever on n<0 → error ≡ reject); missing entry
  rejects (`phead` of empty ≡ reject); 0-based index via `target = idx + 1` step walk
  (`.cablo:359-381`). Walk arithmetic checked: at step s the list has been tailed s−1
  times, so the head at `step = idx+1` is 0-based index idx. Correct.
- SeizeAct — datum decode (source:1136-1143): TxInInfo field 1 → TxOut field 2 →
  OutputDatum tag 2 → datum tag 0 → field 3 issuerLogicScript (`.cabol:391-409`). Every
  boundary constant verified against the compiler's own authorities:
  `src/common/plutus_v3.ml` (TxOut = Constr 0 [address, value, datum, referenceScript],
  datum = 2, at lines 141-148; OutputDatum inline_datum_tag = 2, datum_value_idx = 0, at
  151-159) and `src/cps/transform_v3_helpers.ml:2265` ("TxInInfo = Constr 0 [TxOutRef,
  TxOut]; field 1 is the resolved output").
- SeizeAct — issuer invocation (source:1156 `isScriptInvokedEntries`, helper :440-451):
  membership scan with `data-equals` on the whole withdrawal key (`.cablo:415-425`). I
  traced the source helper: its recursion bottoms out at `phead` of the empty list, so
  without a match the source *errors* — the artifact's reject is verdict-equivalent.
  Withdrawal-key shape uncertainty (bare Credential vs wrapper) is disclosed as
  fail-closed in LIMITATIONS line 23, inheriting CU-083's disclosure.
- SeizeAct — enforceNSpendRedeemers (source:1017-1031, applied :1158): n<1 rejects
  (source's `dropFast (n-1)` never terminates for n−1<0); entry at 0-based n−1 must carry
  ScriptPurpose tag 1; every later entry must not; missing target rejects; earlier
  entries unchecked (`.cablo:436-461`). Each element traced to the source's `isLastSpend`
  + `dropFast (n-1)` reading; the "tag 1 = Spending" pin is the source's own
  (source:1021), as the banner states.
- Unrendered legs (params locator :650-667, valueFromCred :487-531,
  checkTransferLogic :673-744, checkMintLogic :750-811,
  outputsContainExpectedValueAtCred :562-644, processThirdPartyTransfer :938-1011 with
  :882-935/:818-875/:949-979, length-consistency :1159, seizeMintedTokens :1146-1147)
  are each recorded in the banner (`.cablo:137-171`) and LIMITATIONS.md lines 10-18 with
  accurate line ranges — I spot-checked every cited range; all correct. No silent
  simplification found.
- Net acceptance relation (CBL-28): the banner claims strictly WEAKER. I verified this
  independently: every artifact rejection corresponds to a source error/failure site
  (enumerated above), and every source accept implies the artifact's legs hold, while the
  unrendered legs make the artifact accept a strict superset. The sentence is present and
  correct (`.cablo:173-184`, LIMITATIONS line 20).

Unit-level posture divergence (cabol strictly weaker; pascard/adabasic/cardalog
fail-closed stronger; karda no-entry) is recorded here as a controller reconciliation
item per the W7 review instruction, not a per-cell defect.

## Class 2 — Surface legality (A3, A7): ONE BLOCKING FINDING

**F-1 (blocking, repairable): undeclared identifier `TX-REF-INPUTS`.**
`.cabol:363` reads `MOVE TX-REF-INPUTS TO WS-REFS`, but the reference-inputs TxInfo slot
is declared `03 FILLER USAGE DATA. *> reference inputs` (`.cabol:263`). `TX-REF-INPUTS`
is declared nowhere in the file (grep: one use at :363, one string-literal word at :380);
it is not a reserved word of the compiler (`grep -rn "TX-REF-INPUTS" src/` → no hits;
only `REFERENCE-INPUTS` exists, and only as a CONTAIN / AT SCRIPT-HASH statement operand,
`src/parser/parser.mly:745,772,855,875,894`); and FILLER fields are unreferenceable by
name. Every accepted artifact that MOVEs a linkage field MOVEs a *declared* name —
CU-060:246 `MOVE REDEEMER TO WS-UPDATES`, CU-087:225 `MOVE REDEEMER TO WS-PAIRS`
(`02 REDEEMER USAGE DATA.` at LOCK:31) — and the CU-115 walk idiom this artifact cites
declares the walked slot by name: CU-115:336 `03 TX-OUTPUTS USAGE DATA. *> outputs
(payout walk)` → CU-115:511 `MOVE TX-OUTPUTS TO WS-OUTS`.
**Exact correction:** change `.cabol:263` to
`             03 TX-REF-INPUTS    USAGE DATA. *> reference inputs`
(keeping the positional slot and comment), leaving :363 as is — the CU-115/CU-161 own
`TX-REDEEMERS`/`WITHDRAWALS` naming pattern. One-line fix; nothing else in the walk
depends on the FILLER.

All other forms are sanctioned (evidence per form):
- Locked-surface linkage: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA
  TAG 0.` / `03 FILLER USAGE DATA` slots = LOCK:10-29 verbatim shape; `02 REDEEMER
  USAGE DATA.` = LOCK:31; named untagged `02 SCRIPT-INFO USAGE DATA.` follows the
  REDEEMER shape (LOCK:31) and CU-115:361-362's `03 STAKING-CRED USAGE DATA.`; TxInfo
  16 slots match `plutus_v3.ml` TxInfo 0..15.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` = CBL-15/FC05:66-88; mixed
  PIC/DATA binds in one arm are exercised by ≥25 accepted artifacts (census: CU-010,
  CU-012, CU-017, CU-019, CU-048, CU-055, CU-103, CU-111, CU-124, CU-142, CU-143,
  CU-150, CU-169, CU-171-176, CU-182-183, CU-207, CU-225, CU-229) — the artifact's
  self-flag on this composition was over-cautious, not a defect.
- Map iteration `PERFORM VARYING k, v IN <map>` — 10 accepted artifacts (CU-051, CU-084,
  CU-103, CU-104, CU-137, CU-150, CU-153, CU-159, CU-201, CU-203).
- `COMPUTE` — 40 accepted artifacts; `MOVE <linkage USAGE DATA> TO WS-…` — CU-060, CU-087
  (both on declared names, hence F-1); `CALL "data-constr-tag"` — 24 accepted;
  `CALL "data-constr-field-data" … n` — 9 accepted; `CALL "data-equals"` — 23 accepted,
  registered builtin `src/cps/transform.ml:3644`; `FUNCTION SERIALISE-DATA` / `HEAD-LIST`
  / `TAIL-LIST` — Formal Grammar §6 catalogue (docs "CABOL - Formal Grammar
  Specification.md":213,216) + 7/4/4 accepted artifacts; `FUNCTION INDEX-BYTES` —
  implemented alias of INDEX-BYTESTRING (`src/cps/transform_expr.ml:1175-1176`) + 5
  accepted artifacts.
- `WS-SER PIC X(2)` matches the sibling idiom exactly (CU-115:312 `05 WS-SER PIC X(2).`).
- CBL-01/02/05/06/07/20/21/22/23 layout and naming: divisions in order; precise column
  audit (margin cols 1-6, headers at col 8, sentences Area B) → 0 issues; WORKING-STORAGE
  05-level indent 10 under 01 at col 8 = FC03:25-27 convention; verb-noun paragraphs;
  distinct reason literals on all 12 rejections; ACCEPT last (`.cabol:319`); no imports,
  no embedded UPLC, no host-language paths (A7 clean).

**F-2 (minor, class 2/3): `MAP-OF DATA TO INTEGER` / `MAP-OF DATA TO DATA` key typing is
campaign-unexercised and unflagged.** Grammar-implemented (`src/parser/parser.mly:464-470`
`map_type: … DATA { MapData }`) and wire-correct (`plutus_v3.ml` txinfo_field_is_map: 6
wdrl, 9 redeemers), but my census over the 127 accepted cabol artifacts finds **zero**
accepted uses of a `DATA`-typed map key (accepted set uses only `MAP-OF BYTESTRING TO
DATA`, 16 uses); campaign-wide the `DATA`-key spelling appears in 4 files, all W7
siblings (incl. CU-083 and CU-161). Sibling CU-083's banner flags exactly this
composition ("MAP-OF DATA key typing (parser.mly map_type DATA; prior artifacts typed
only BYTESTRING keys, CU-084)"); CU-161's "Flagged for review" list (`.cabol:186-193`)
omits it. Correction: add it to the flagged-for-review banner list; the wave-integration
re-gate on the post-lock route must confirm the spelling.

## Class 3 — Idiomaticity (A4): PASS apart from F-2

Reads like the campaign's established walk-idiom family (CU-083/CU-115): WS- scratch
groups with step/target/found counters, `COMPUTE target = idx + 1`, numbered policy-step
comments at column 7, distinct REJECT reasons, EVALUATE MATCHING dispatch with WHEN
OTHER. No C-family operators, no invented syntax beyond F-1, no cross-language leakage.

## Class 4 — Honesty (A2, A10): PASS (one pin-prose imprecision, F-3, minor)

Every testable claim audited and confirmed: source sha256; both cross-file pin sha256s
(`ProgrammableLogicGlobal.hs` 48cb823e…, `PTokenDirectory.hs` 8d729d13… — both re-hashed
by me, both match the banner's wrapped spellings); boundary-tag citations against
`plutus_v3.ml`/`transform_v3_helpers.ml` (all accurate, incl. the 169-174 map-fields
cite); ~20 source line citations spot-checked — all accurate; parse evidence reproduced
(see Class 6); the gap list matches what the artifact actually omits; the strictly-weaker
net relation independently re-derived (true); LIMITATIONS.md exists with an explicit cabol
section (A10). No overstated fidelity, no fabricated verification data.

**F-3 (minor): the banner's DirectorySetNode pin bracket is incomplete.** `.cabol:68-69`
says `DirectorySetNode = Constr 0 [key, next, transferLogicScript, issuerLogicScript]`,
but `PTokenDirectory.hs` `PDirectorySetNode` has five fields — `pkey, pnext,
ptransferLogicScript, pissuerLogicScript, pglobalStateCS` (read at :196-206). No
behavioral impact: the artifact reads field 3 only, which is `issuerLogicScript` under
the true order, and nothing reads field 4. Correction: amend the bracket to
`[key, next, transferLogicScript, issuerLogicScript, globalStateCS]` for pin accuracy
(the lane itself asked the reviewer to re-verify this order — done, order correct).

## Class 5 — License/provenance (A1, A8): PASS

Header (`.cabol:1-12`) carries all A1 fields: unit-id, corpus-row CC-0161, repo, pinned
commit, source path, source sha256, license BSD-3-Clause, base commit 2c2700dcc…, date
2026-09-30, lane `w7-cu-0161-cabol` (matches coverage.jsonl's lane exactly), reviewer
`queued (…)` — correct for a round-1 artifact per the reviewer-token law (CBL-30(1); no
self-fill). SOURCE.md mirrors the fields. The W7 license situation is a user-ruling
promotion recorded in the campaign registry (units.jsonl `reason`: pinned snapshot has no
LICENSE text, only the cabal declaration; PROMOTED 2026-09-23 by explicit user decision);
the header records the ruled license verbatim and the disclosure lives in the registry +
SOURCE.md's "License situation: per campaign law (see units.jsonl)" — disclosure judged
adequate per the W7 instruction (the underlying ruling is the user's settled decision,
not re-litigated here). Minor asymmetry noted for the controller: the pascard/adabasic/
karda/cardalog LIMITATIONS sections each repeat the promotion disclosure, the cabol
section does not — unit-level SOURCE.md covers it, so not a finding.

## Class 6 — Parse evidence (A5, A6): PASS on evidence, a6_confirmed false via F-1

Reproduced myself from the repo root:
`_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
→ **exit 1**, first line
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol:258:36`
with `Error: Unknown keyword '0'` pointing at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` —
the same LOCK-class pre-lock rejection the style guide documents for LOCK itself
(`Unknown keyword '0'` at 10:36). VERIFICATION.md records exit 1, mechanical state
`parse-rejected-route-prelock`, and a first-diagnostic line that is a clean 200-character
prefix of my reproduced line (verified programmatically: `startswith` true). The
rejection stems from the LOCK-sanctioned TAG form, not from F-1 (the route stops at line
258, long before 363). A6 is nonetheless not conferred because of F-1 (an unsanctioned
construct exists in the file); after the F-1 fix, a re-run should be recorded by the
controller in the revise round.

---

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `e6305955c709b76abcbed05318356a852428df2ab00d532fed6e1a0b54d8e077` (matches ask pin and coverage.jsonl).
2. `shasum -a 256` on the pinned source → `3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0` (matches ask pin and header).
3. `shasum -a 256` on both cross-file pins (Types/ProgrammableLogicGlobal.hs → 48cb823e…fb8; Types/PTokenDirectory.hs → 8d729d13…448e) — match banner pins; DeriveAsDataStruct field order read and verified.
4. Full read of ProgrammableLogicBase.hs (1162 lines); both validators and all helper legs traced (Class 1 above).
5. Parse reproduction (command + output in Class 6): exit 1, `258:36`, `Error: Unknown keyword '0'`.
6. Column/indent audit (CBL-02): margin, Area-A headers, level indents vs LOCK/FC03 → 0 violations.
7. Identifier declaration cross-check over the whole PROCEDURE division → `TX-REF-INPUTS` is the sole undeclared code identifier (all WS- names declared).
8. Precedent census over the 127 accepted cabol artifacts (review-log verdicts): MAP-OF spellings, mixed PIC/DATA binds, CALL/FUNCTION spellings, MOVE-linkage usage, map iteration (counts in Class 2).
9. Grammar/builtin sanction: `src/parser/parser.mly:464-470` (map_type DATA), `docs/CABOL - Formal Grammar Specification.md:213,216` (SERIALISE-DATA/HEAD-LIST/TAIL-LIST), `src/cps/transform.ml:3644` (data-equals), `src/cps/transform_expr.ml:1175-1176` (INDEX-BYTES); `grep -rn "TX-REF-INPUTS" src/` → no hits.
10. Authority hashes: PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4`, LOCK → `e04afa5e…e3c` (both match style-guide pins).
11. Registries read (read-only): review-log.jsonl (CU-161: no entry — this is round 1; CU-055 W4-r2 ACCEPT, CU-060 W5-r1 ACCEPT are valid precedents; CU-083/CU-115 are W7 siblings, not accepted), coverage.jsonl (CU-161 cabol row: lane w7-cu-0161-cabol, parse-rejected-route-prelock, review queued W7 r1), units.jsonl (license promotion disclosure).

## What I did NOT check

- I did not build anything (`dune`/`make` forbidden by the ask); I used the existing
  `_build/install/default/bin/cabol` binary as the ask directed.
- I did not review the unit's four sibling-language artifacts (pascard/abas/karda/clog)
  beyond reading their LIMITATIONS/SOURCE/VERIFICATION sections for unit-level context;
  per the W7 instruction their posture divergence from cabol is a controller
  reconciliation item, not scored here.
- I did not verify the byte-128 empty-list sentinel against the real CBOR encoding of
  Plutus Data beyond campaign precedent (accepted CU-060/CU-087/CU-213/CU-229 and sibling
  CU-115 share the idiom); no executable route can confirm it pre-lock.
- I did not adjudicate the underlying W7 license ruling (user-settled 2026-09-30; only
  the disclosure was judged).
- I could not run the post-lock route (it does not exist at the base commit), so the
  MAP-OF DATA key typing and the full file remain mechanically unconfirmed beyond line
  258; this is exactly what F-2's re-gate note covers.

## Revise-round corrections (exact)

1. (F-1, blocking) `.cabol:263`: replace `03 FILLER         USAGE DATA. *> reference inputs`
   with `03 TX-REF-INPUTS    USAGE DATA. *> reference inputs` (keep position/comment; the
   slot is consumed by the MOVE at :363 — the CU-115 `TX-OUTPUTS` naming pattern).
2. (F-2) Add `MAP-OF DATA TO INTEGER/DATA key typing` to the banner's
   "Flagged for review" list (`.cabol:186-193`), matching sibling CU-083's disclosure;
   note the post-lock re-gate must confirm it.
3. (F-3) `.cabol:68-69`: amend the DirectorySetNode bracket to include the fifth field
   `globalStateCS` (PTokenDirectory.hs five-field record; no code change).

With (1) applied — and (2)/(3) as text edits — this artifact is, on everything I
verified, an ACCEPT candidate: fidelity, honesty, provenance and parse evidence all held.

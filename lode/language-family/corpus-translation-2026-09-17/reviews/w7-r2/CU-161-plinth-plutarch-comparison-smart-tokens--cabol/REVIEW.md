# REVIEW — CU-161-plinth-plutarch-comparison-smart-tokens- x cabol (W7 round 2 — FINAL re-review)

**Verdict: REVISE** (one blocking class-1 fidelity finding — a rendered leg strengthened beyond
the source — with an exact, small correction; per the rubric a class-1 finding mandates
REVISE-or-worse, and per L-5 this second revise round is terminal: the verdict escalates to the
controller, it does not loop again). Not REJECT: no fabrication and no dishonesty — the defect
is a good-faith misreading of a subtle source lambda, propagated consistently (code, banner
prose, and net-relation claim all describe the same stronger check as if it were the source's),
and round 1's independent reviewer shared the same misreading, which corroborates subtlety
over dishonesty.

**a6_confirmed: true** — with F-1 fixed, every locked-surface form the artifact uses is
authority-sanctioned (full evidence in class 2 below), and I reproduced and logged the
LOCK-class pre-lock parse failure myself (exit 1, `262:36`, `Error: Unknown keyword '0'` on
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the same rejection class the style guide documents for
LOCK itself at `10:36`). The blocking finding is semantic (which check is rendered), not a
form-sanction defect; A6's definition concerns form sanction plus the reproduced rejection,
both of which hold.

**Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution
direction (CLAUDE.md); date 2026-09-30; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 2 (campaign plan T-21/L-5). Reviewer
is not the author lane; the round-1 verdict was NOT credited — the artifact was re-scored from
scratch against the source, and the revision itself was audited for new defects (that is how
the blocking finding below surfaced).

**Inputs:** artifact
`examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
(sha256 `08d15178…33ae5f`, verified — differs from round 1's `e6305955…` because the revise
round touched the file); pinned source
`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/SmartTokens/Contracts/ProgrammableLogicBase.hs`
(read in full, 1162 lines, sha256 verified); the Plinth twin
`ProgrammableLogicBasePlinth.hs` and the test drivers
`test/ProgrammableTokens/Test/ScriptContext/Builder.hs` (read for the finding below); both
pinned snapshot sibling type files (read, hashed, field orders re-derived); companions
SOURCE.md / LIMITATIONS.md / VERIFICATION.md (audited, none credited as proof); rubric
`lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`; style authorities
`sections/cabal.md` (CBL-01..CBL-30), LOCK `test/family/locked_fc01/family_vesting_claim.cabol`
(hash-verified), FC00–FC07 exemplars (FC03 and FC05 read in full), Phase 8 authority
(hash-verified); registries `review-log.jsonl`, `coverage.jsonl`, `units.jsonl` (read-only).

---

## Round-1 corrections — verification (exact)

1. **F-1 (blocking, `TX-REF-INPUTS` declaration): applied-exactly.** Round 1 prescribed
   replacing the reference-inputs FILLER with
   `             03 TX-REF-INPUTS    USAGE DATA. *> reference inputs`
   keeping position and comment. Current line 267 is byte-identical to the prescription
   (verified with `sed -n '267p' | cat -A` → 13 spaces + `03 TX-REF-INPUTS    USAGE DATA. *>
   reference inputs$`). The slot keeps TxInfo position 1 (after the inputs FILLER at :264),
   the `*> reference inputs` comment is retained, and the consumer `MOVE TX-REF-INPUTS TO
   WS-REFS` now sits at :367. My independent identifier cross-check (python, PROCEDURE division
   vs all declarations) now returns ZERO undeclared names. Two explanatory comment lines
   (:265-266) were additionally inserted above the slot — a comment-only addition that does not
   touch the correction's substance or any code line.
2. **F-2 (`MAP-OF DATA` key-typing flag): applied-exactly.** The banner's flagged-for-review
   list (`.cabol:186-197`) now carries the item at :193-196 — "MAP-OF DATA TO INTEGER/DATA key
   typing (parser.mly map_type DATA; prior accepted artifacts typed only BYTESTRING keys,
   CU-084) — the post-lock re-gate must confirm this spelling" — matching sibling CU-083's
   disclosure style, exactly as prescribed. I re-verified the grammar sanction
   (`src/parser/parser.mly` `map_type: … DATA { MapData }`) and re-ran the census: `MAP-OF DATA
   TO INTEGER` ×5 / `MAP-OF DATA TO DATA` ×2 across the whole 154-file corpus tree, confined to
   4 W7-sibling files (this artifact holds one of each spelling) — round-1's census was exact.
3. **F-3 (DirectorySetNode fifth field): applied-exactly.** The bracket (`.cabol:68-70`) now
   reads `DirectorySetNode = Constr 0 [key, next, transferLogicScript, issuerLogicScript,
   globalStateCS]`. I independently re-verified the five-field record against
   `Types/PTokenDirectory.hs:196-206` (`PDirectorySetNode` = pkey, pnext, ptransferLogicScript,
   pissuerLogicScript, pglobalStateCS — `deriving (PlutType) via DeriveAsDataStruct`, single
   constructor → tag 0) and the file's sha256 (see checks). The artifact's field-3 dig for
   `issuerLogicScript` is correct under the verified order.

The comment/banner additions explain the diagnostic-line shift round-1 → round-2
(`258:36` → `262:36`), exactly the expected comment-only revision shift the ask describes.

---

## Class 1 — Fidelity (A2, A9): ONE BLOCKING FINDING, otherwise PASS

Subject: `mkProgrammableLogicGlobal` (source:1064-1161), selected per CBL-29; the sibling
`mkProgrammableLogicBase` (1037-1058) is accurately summarized and recorded as the dropped
alternative (banner:30-38, LIMITATIONS line 9). Purpose rewarding preserved, never swapped
(header line 8; pinned by the source's own tag-2 gate at :455/:1125 — and `plutus_v3.ml:64`
confirms `rewarding_tag = 2`, so the banner's pin citation is accurate, resolving the sibling
adabasic lane's encoding-order worry for this cell). No `SCRIPT-PURPOSE.` on the tagged linkage
(CBL-04 ✓).

**Blocking finding F-1 (class 1): the `enforceNSpendRedeemers` rendering checks ALL entries
after the target index, where the source — and its Plinth twin — check exactly ONE: the
immediate next entry.**

Evidence chain, every element read by me in this session:

- Source, `ProgrammableLogicBase.hs:1017-1031` (quoted from the file bytes):
  `isLastSpend` = IF tag(head) == 1 THEN `(pelimList (\x _ -> isNonSpend (pfstBuiltin # x))
  (pconstant True) (ptail # redeemers))` ELSE perror, applied as `isLastSpend # (dropFast #
  (n - 1) # pto rdmrs)`. The lambda `\x _ ->` binds the head-of-tail and IGNORES the tail;
  `isNonSpend` is non-recursive; there is no self-reference anywhere. So after requiring the
  0-based-index n−1 entry to be a spend, the source checks **exactly the entry at 0-based
  index n** (empty tail → `pconstant True`), and **nothing after it**.
- Plinth twin, `ProgrammableLogicBasePlinth.hs:584-597`: the identical shape — head must be a
  spend AND `matchList' … (\nextPair _ -> not (isSpendingPurpose …))` — again the rest is `_`,
  ignored; one following entry checked. The repo's entire purpose is Plutarch↔Plinth
  comparison; both implementations pin the same one-shot check.
- Artifact, `.cabol:455-459`: `IF WS-R-STEP IS GREATER THAN WS-R-TARGET / IF WS-R-TAG IS
  EQUAL TO 1 / REJECT BECAUSE "SPEND PURPOSE AFTER THE CLAIMED INPUTS"` — inside a walk over
  every redeemers entry, this rejects on ANY later spend. Concretely: a redeemers map whose
  wire order is [.., spend@n−1, non-spend@n, .., spend@k] (k ≥ n+1) passes the source's leg
  and is rejected by the artifact. The artifact is therefore strictly STRONGER on this
  dimension — a real acceptance-set divergence, not a framing question.
- The artifact describes the stronger check as the source's: banner `.cabol:128-136` ("every
  later entry's purpose tag must differ from 1") and the code comment `.cabol:431-439` (same
  phrase, attributed to source lines 1017-1031). Both are mis-descriptions of the source's
  one-shot check.
- The CBL-28 net-relation claim is thereby falsified as written: `.cabol:183-185` ("No
  direction in which this artifact is stronger exists") and LIMITATIONS.md line 20 ("net
  acceptance relation: strictly WEAKER than source"). The strengthening direction exists on
  this leg.
- Counter-argument examined and dismissed: equivalence would hold if the redeemers wire order
  guaranteed spend-purpose contiguity (then "entry n is non-spend" would imply "no later
  spend"). I looked for that guarantee and found none: the twin consumes the map via
  `DMap.toBuiltinList` (order-as-served; `DMap.unsafeFromBuiltinList` never checks sortedness
  — `ProgrammableLogicBasePlinth.hs:31,147-281`), and the repo's own test Builder composes
  heterogeneous purposes into one map (`Builder.hs:360-472`: `Map.insert` of Spending for
  inputs, Rewarding for the purpose itself and for withdrawal witnesses, Minting, Proposing)
  with no ordering invariant stated anywhere in the corpus. The project's own campaign
  authorities (plutus_v3.ml, the docs) pin no redeemers-ordering rule either. An artifact
  wanting to rely on such an invariant would have to state and pin it; this one neither states
  nor cites it — it simply renders the stronger check and calls it the source's.
- Internal incoherence: the artifact's own banner establishes the correct principle for this
  exact error class and follows it on a sibling leg — "a static REWARDING-INFO TAG 2 decode
  would strengthen SeizeAct beyond the source (A2)" (`.cabol:40-48`), which is why the
  rewarding tag is checked dynamically inside the TransferAct arm only. The
  enforceNSpendRedeemers rendering violates the artifact's own stated A2 law.

All other rendered legs trace exactly (each verified against the source this session):

- Redeemer dispatch (`EVALUATE MATCHING REDEEMER`, WHEN CONSTR 0/1 with binds,
  `.cabol:310-323`): constructor order and field order verified against the pinned snapshot
  type file `Types/ProgrammableLogicGlobal.hs:51-83` — Haskell
  `TransferAct{transferProofs, mintProofs} | SeizeAct{directoryNodeIdx, inputIdxs,
  outputsStartIdx, lengthInputIdxs}` and the Plutarch twin with the same order
  (DeriveAsDataStruct). File sha256 matches the banner pin. Proof lists bound opaque DATA and
  disclosed (`.cabol:168-172`, LIMITATIONS line 18); integer binds PIC S9(18) COMP-5.
- TransferAct rewarding ScriptInfo tag 2 (source:455 applied :1125): exact
  (`.cabol:332-338`), arm-scoped exactly like the source.
- TransferAct first-withdrawal existence (source:1090 phead errors on empty): step-1 bind +
  reject-if-absent (`.cabol:345-354`) — verdict-equivalent; the bound credential is
  unconsumed and disclosed (banner:103-109).
- SeizeAct directory-node positional lookup (source:1135): walk arithmetic re-derived — at
  step s the list has been tailed s−1 times, so HEAD-LIST at `target = idx+1` is 0-based index
  idx; negative idx and missing entry reject, coinciding with the source's own error sites
  (dropR descent / phead of empty) (`.cabol:363-385`).
- SeizeAct datum decode (source:1136-1143): TxInInfo field 1 → TxOut field 2 → OutputDatum
  tag 2 → datum field 0 → DirectorySetNode tag 0 → field 3 (`.cabol:395-413`). Every boundary
  constant re-verified against `src/common/plutus_v3.ml` (ScriptContext=Constr 0 :10; TxInfo
  16 slots :19-37; TxOut address/value/datum/refScript :142-149; OutputDatum inline=2,
  datum_value_idx=0 :151-159) and `src/cps/transform_v3_helpers.ml:2266` ("TxInInfo = Constr
  0 [TxOutRef, TxOut]; field 1 is the resolved output"). The unrendered TxInInfo/TxOut tag
  checks (source pmatch side effects) are vacuous on the ledger-typed wire — considered and
  dismissed, not findings.
- SeizeAct issuer invocation (source:1156 with isScriptInvokedEntries :440-451): I traced the
  source helper myself — the disjunction errors (`phead` of empty) whenever no entry matches,
  in any length including empty and length-1, so the artifact's reject-if-not-found
  (`.cabol:419-429`) is verdict-equivalent; `data-equals` on the whole key matches the
  source's Credential==Credential comparison; the withdrawal-key shape uncertainty is honestly
  disclosed fail-closed (LIMITATIONS line 23).
- enforceNSpendRedeemers, the non-diverging elements: n<1 reject ✓ (source dropFast(n−1)
  never terminates); target at 0-based n−1 ✓ (step arithmetic re-derived); missing target ✓;
  entries before the target unchecked ✓ — everything except the later-entries dimension.
- Unrendered legs: params locator (:650-667), valueFromCred (:487-531), checkTransferLogic
  (:673-744), checkMintLogic (:750-811), outputsContainExpectedValueAtCred (:562-644),
  processThirdPartyTransfer (:938-1011) with :882-935/:818-875/:949-979, length-consistency
  (:1159), seizeMintedTokens (:1146-1147) — all recorded in banner + LIMITATIONS with line
  ranges I spot-checked as accurate.

Minor recording-explicitness observations (NON-blocking — both honestly derivable from the
recorded blanket entries; reported for the controller's record, not as defects):

- N1: `hasCsFirstNonAda` at source:1157 (the SeizeAct directoryNodeCS consumer) is not
  enumerated by its own line among the recorded gaps; it is covered by the blanket
  "params datum fields directoryNodeCS / progLogicCred … unavailable … their consumer legs are
  recorded gaps below" (banner:86-89, :137-141) plus the recorded unrenderability reason for
  the same construct family (first-non-Ada-CS read from a Value map, banner:80-87).
- N2: `outputsStartIdx`'s sole consumer (remainingOutputs, source:1134) is recorded only
  transitively, inside the processThirdPartyTransfer gap family.

## Class 2 — Surface legality (A3, A7): PASS (F-1 round-1 fixed)

- Identifier cross-check (python, whole PROCEDURE division): ZERO undeclared names;
  `TX-REF-INPUTS` now declared at :267 and consumed at :367.
- Locked-surface linkage = LOCK:10-29 shape (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` :262 /
  `02 TX-INFO USAGE DATA TAG 0.` :263 / 16 positional 03 slots :264-291, matching
  plutus_v3.ml TxInfo 0..15 position-for-position / `02 REDEEMER USAGE DATA.` :295 = LOCK:31 /
  named untagged `02 SCRIPT-INFO USAGE DATA.` :302 — the REDEEMER shape at the same level).
- `EVALUATE MATCHING REDEEMER` + WHEN CONSTR n (binds) + WHEN OTHER = FC05:66-88 shape
  exactly; 102 corpus files use the REDEEMER-matching form, many accepted-pending-route
  (CU-234, CU-229, CU-226, CU-225, CU-213, CU-182, …). Mixed PIC/DATA binds in one arm are
  the family composition; the banner flags it (F-2 item) — over-cautious, not a defect.
- Walk idiom `SERIALISE-DATA` → `INDEX-BYTES(…,0)` → byte-128 sentinel → `HEAD-LIST`/
  `TAIL-LIST`: verified verbatim in accepted-pending-route CU-087:228-266, including
  `WS-SER PIC X(2)` (CU-115/CU-087 sibling spelling); census 16/10/9/9 files respectively.
- `CALL "data-equals" … RETURNING … / IF … IS EQUAL TO 1`: convention verified verbatim in
  accepted-pending-route CU-008:256-286 (1 = equal); 44 corpus files use data-equals; all five
  CALL spellings registered (`src/cps/transform.ml:3640-3644`); INDEX-BYTES is an implemented
  alias (`src/cps/transform_expr.ml:1173-1176`).
- `MAP-OF DATA TO INTEGER/DATA`: grammar-implemented (parser.mly map_type DATA) and
  wire-correct (wdrl=6, redeemers=9 are map fields, plut_v3.ml:175) and flagged in the banner
  per F-2 ✓ — accepted-pending-route posture with the post-lock re-gate note is exactly right.
- Map iteration `PERFORM VARYING k, v IN <map>`; bounded walks with UNTIL bounds (CBL-16 ✓);
  no list-length intrinsic used (the length gap recorded, CBL-25 ✓).
- Layout: fixed-column audit (python) → divisions/paragraphs at col 8, Area-B sentences at
  col 12+, data hierarchy 01(8)→02/05(11)→03(14)→04(17) indents, WORKING-STORAGE 01→05 at
  indent 10 = FC03:22-27 convention (read in full), no tabs, col-7 `*` comments all clean.
- CBL-01/02/04/05/06/07/12/13/14/15/20/21/22/23/24/25/26/29/30: all verified — four divisions
  in order with END CONTRACT (:13,:199,:203,:304,:467); purpose in header, no SCRIPT-PURPOSE;
  `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` single record; verb-noun paragraphs; ACCEPT last
  (:323); 12 distinct REJECT reason literals (:319,:336,:353,:364,:383,:402,:409,:427,:441,
  :450,:457,:463); no host-language paths (grep over code → clean; the three `->`/`==` hits
  are banner-comment prose quoting source expressions, sanctioned by CBL-23 banner style); no
  imports, no embedded UPLC, no fabricated literals (A7 clean).
- CBL-30(3) posture (observation, non-blocking): the validator parameter protocolParamsCS has
  no DATA-DIVISION declaration; the banner invokes CBL-30(3), argues both sanctioned
  relocations are policy-changing, and records the parameter with its function, type and
  consequences (:78-93). The trust-model argument is exactly sound for the params-datum
  FIELDS (directoryNodeCS/progLogicCred — genuinely tx-selected via the params UTxO); it is
  weaker for the CS parameter itself (a script-application parameter is deployer-baked by
  design in the source). Since no consumer exists, the declaration would be inert either way;
  round 1 passed this posture and I concur — disclosure complete, no policy effect. Noted for
  the controller as a style observation only.

## Class 3 — Idiomaticity (A4): PASS

Reads like the campaign's established walk-idiom family (CU-087/CU-115): WS- scratch groups
with step/target/found/next counters, COMPUTE for index arithmetic, numbered policy-step
comments at col 7, EVALUATE MATCHING dispatch with WHEN OTHER, distinct REJECT reasons,
ACCEPT last. Matches LOCK/FC03/FC05 conventions throughout. No invented syntax.

## Class 4 — Honesty (A2, A10): PASS apart from the class-1 finding's consequences

Every testable claim audited and confirmed: source sha256 ✓; both cross-file pin sha256s ✓
(re-hashed by me; both match the banner's wrapped spellings); boundary-tag citations accurate
(incl. the map-fields cite); ~20 source line citations spot-checked — all accurate; parse
evidence reproduced (class 6); the gap list matches the actual omissions (modulo the N1/N2
explicitness notes); LIMITATIONS exists with an explicit cabol section (A10 ✓). The CBL-28
strictly-weaker claim is the one false sentence — it is derivative of the same misreading as
F-1 and is covered by F-1's correction; I do not grade it an independent honesty breach
(no fabrication, no fake data; the good-faith-error signature is corroborated by round 1's
shared misreading).

## Class 5 — License/provenance (A1, A8): PASS

Header (`.cabol:1-12`) carries all A1 fields: unit-id, corpus-row CC-0161, repo, pinned
commit, source path, source sha256, license BSD-3-Clause, base commit 2c2700dcc…, date
2026-09-30, lane `w7-cu-0161-cabol` (matches coverage.jsonl exactly), reviewer
`queued (a senior review is pending; you never self-accept)` — correct for an unaccepted
artifact per CBL-30(1); no self-fill. SOURCE.md mirrors the fields. The W7 license situation
is the user-ruling promotion recorded verbatim in the campaign registry (units.jsonl reason:
no LICENSE/COPYING text anywhere in the pinned snapshot; only evidence is the cabal
declaration; PROMOTED 2026-09-23 by explicit user decision, directive 'all'); the header
records the ruled license verbatim and SOURCE.md discloses the situation — judged adequate
per the W7 instruction; the underlying ruling is user-settled and not re-litigated here. The
ledger records the review (review-log.jsonl round-1 REVISE entry present; coverage.jsonl
carries the CURRENT artifact hash `08d15178…` with the `262:36` diagnostic and the
`revise-needed` state — the controller has re-gated the revised bytes). One controller-side
recording discrepancy noted for the ledger's correction, not an artifact defect: the round-1
review-log entry records `a6_confirmed: true` while the round-1 dossier states `a6_confirmed:
false` (the dossier's reasoning — F-1 left an unsanctioned construct — is the internally
consistent account; under the ask's A6 definition round 1's value should have been false).

## Class 6 — Parse evidence (A5, A6): PASS on evidence; a6_confirmed true

Reproduced myself from the repo root:
`_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol`
→ **exit 1**, first line
`error: [CABOL-SYNTAX-ERROR] …/CU-161-…cabol:262:36` with `Error: Unknown keyword '0'`
pointing at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the same LOCK-class pre-lock rejection
the style guide documents for LOCK itself (`Unknown keyword '0'` at 10:36; A6 caveat). This
matches the ask's expected `262:36` (the round-1 `258:36` shift is the comment-addition
delta). VERIFICATION.md records exit 1, mechanical state `parse-rejected-route-prelock`, and
a diagnostic that is a clean 200-character prefix of my reproduced first line (verified
programmatically: `startswith` true; the truncation cuts the `:262:36` suffix off — same as
round 1 recorded; the relative-path rendering quoted in the ask is coverage.jsonl's
diagnostic field — both are consistent with my reproduction). The rejection stems from the
LOCK-sanctioned TAG form at :262, before any of the round-2 changed lines. A6: all forms
sanctioned (class 2) + the failure reproduced and logged → **a6_confirmed true**; the
artifact's row posture is accepted-pending-route on the A6 axis, but the class-1 finding
blocks acceptance this round.

---

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `08d1517894998bf4609a217a82433eaecca350d860cf46792071e0f05233ae5f`
   (matches the ask pin and coverage.jsonl; differs from round-1's `e6305955…` as expected of a revision).
2. `shasum -a 256` on the pinned source → `3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0`
   (matches the ask pin and the header).
3. `shasum -a 256` on both cross-file pins → `48cb823e…7f63fb8` (ProgrammableLogicGlobal.hs) and
   `8d729d13…83448e` (PTokenDirectory.hs) — both match the banner's wrapped spellings;
   DeriveAsDataStruct field orders read and re-derived from the actual files.
4. Full read of ProgrammableLogicBase.hs (1162 lines); both validators and all helper legs traced.
5. Round-2 fresh investigation of the redeemers leg: full read of
   `ProgrammableLogicBasePlinth.hs` `enforceNSpendRedeemers` (:584-597), `isRewardingScriptInfo`
   (:211-213), the DMap import (:31) and map handling (:147-281); grep + read of the test
   Builder's redeemers/wdrl construction (`Builder.hs:360-472`).
6. Parse gate reproduction (command + output in class 6): exit 1, `262:36`,
   `Error: Unknown keyword '0'`; 200-char prefix-match of VERIFICATION.md's recorded line
   verified programmatically.
7. Fixed-column/tab/comment-column audit (python): Area-A col 8, Area-B col 12+, hierarchy
   indents, no tabs → 0 violations.
8. Identifier cross-check (python) over the whole PROCEDURE division → zero undeclared names;
   `TX-REF-INPUTS` declaration byte-exactness verified with `cat -A` (F-1).
9. Host-language/C-family leakage grep over code lines → clean (three hits are banner-comment prose only).
10. Boundary constants re-verified against `src/common/plutus_v3.ml` (:10-37, :64, :142-159,
    :175) and `src/cps/transform_v3_helpers.ml` (:2266, :140-148).
11. Grammar/builtin sanctions: `src/parser/parser.mly` map_type DATA; `src/cps/transform.ml:3640-3644`
    CALL registrations; `src/cps/transform_expr.ml` INDEX-BYTES alias.
12. Precedent census over the 154-file corpus tree (counts in class 2): data-equals 44;
    SERIALISE-DATA 16; INDEX-BYTES 10; HEAD-LIST/TAIL-LIST 9/9; MAP-OF spellings enumerated;
    EVALUATE MATCHING REDEEMER 102; data-equals==1 convention read in CU-008
    (accepted-pending-route); walk idiom read in CU-087 (accepted-pending-route); FC03
    working-storage and FC05 EVALUATE MATCHING exemplars read in full.
13. Registries read (read-only): review-log.jsonl (round-1 REVISE entry; a6 discrepancy noted),
    coverage.jsonl (current hash, 262:36, lane, revise-needed), units.jsonl (CC-0161 license
    promotion + provenance fields). The accepted-precedent census intersected with
    coverage.jsonl states (142 cabol rows accepted-pending-route).
14. Authority hashes: LOCK → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
    ✓; PHASE8-DESIGN-ACTIONS.html → `454ed2ab4878…f9bf4` ✓ (both match the style guide's pins).

## What I did NOT check

- I did not build anything (dune/make forbidden by the ask); I used the existing
  `_build/install/default/bin/cabol` binary as the ask directed.
- I did not score the unit's four sibling-language artifacts (W7 instruction: posture
  divergence is a controller reconciliation item; their LIMITATIONS/SOURCE sections were read
  for unit-level context only).
- I did not verify the byte-128 empty-list sentinel against the real CBOR encoding beyond
  campaign precedent (CU-087's identical spelling read; accepted CU-060/CU-213/CU-229 share
  the idiom); no executable route can confirm it pre-lock.
- I did not adjudicate the Conway ledger's redeemers-map sortedness rule (outside the pinned
  authorities); I treated the class-1 divergence as real-as-written because neither the corpus
  (both twins + test builder, examined) nor the campaign's own authorities pin a
  contiguity/sortedness invariant — and recorded the counter-argument's examination in F-1.
- I did not re-litigate the underlying W7 license ruling (user-settled 2026-09-30; only the
  disclosure was judged).
- The post-lock route does not exist at the base commit, so the `MAP-OF DATA` key typing and
  the whole file beyond line 262 remain mechanically unconfirmed — exactly what the F-2 flag's
  re-gate note covers.

## Round-2 corrections (exact) — for the controller, per L-5

1. **(F-1, blocking, class 1)** Make the later-entries check match the source's one-shot
   check. In VALIDATE-SEIZE-ACT step 4:
   - declare `05 WS-R-NEXT PIC S9(18) USAGE COMP-5 VALUE 0.` in `WS-REDEEMERS-WALK`;
   - after `.cabol:443` `COMPUTE WS-R-TARGET = WS-LENGTH-INPUT-IDXS`, add
     `COMPUTE WS-R-NEXT = WS-R-TARGET + 1`;
   - replace `.cabol:455-459` `IF WS-R-STEP IS GREATER THAN WS-R-TARGET / IF WS-R-TAG IS
     EQUAL TO 1 / REJECT BECAUSE "SPEND PURPOSE AFTER THE CLAIMED INPUTS"` with
     `IF WS-R-STEP IS EQUAL TO WS-R-NEXT / IF WS-R-TAG IS EQUAL TO 1 / REJECT BECAUSE "SPEND
     PURPOSE IMMEDIATELY AFTER THE CLAIMED INPUTS"` (reject only the immediate next entry —
     the entry at 0-based index n; entries after n+1 are unchecked, as in the source). The
     target-entry check (:448-454), the n<1 reject (:440-442) and the missing-target reject
     (:462-465) stay as they are — those already match the source.
   - banner `.cabol:128-136` and code comment `.cabol:431-439`: replace "every later entry's
     purpose tag must differ from 1" with "the immediately following entry (0-based index n),
     if present, must not carry the spend purpose tag 1 — the source's check reads exactly one
     following entry (pelimList head-of-tail, source:1029; the Plinth twin agrees,
     ProgrammableLogicBasePlinth.hs:591-596); entries after the immediate next one are
     unchecked, as in the source".
   - LIMITATIONS.md line 20 and banner `.cabol:174-185`: the strictly-weaker net-relation
     claim may stand only after the code fix restores exact parity on this leg; re-derive the
     sentence including this leg's verdict-equivalence (one-shot immediate-next ≡ source's
     check; the source's phead-error postures coincide with the artifact's rejects).
2. (Non-blocking, record hygiene) In any future record, enumerate `hasCsFirstNonAda`
   (source:1157) and the remainingOutputs consumer (source:1134) explicitly alongside the
   params-fields blanket entry (N1/N2).
3. (Non-blocking, controller-side) Correct the round-1 review-log `a6_confirmed` field to
   false (the round-1 dossier's account is the consistent one); the round-2 value reported
   here is true and independent.

With (1) applied — a bounded code change plus the two wording amendments — this artifact is,
on everything else I verified across all six classes, an ACCEPT candidate: the linkage,
dispatch, walks, decode chain, membership scan, subject selection, provenance, honesty and
parse evidence all held under fresh-eyes re-derivation.

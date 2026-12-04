# Senior review — CU-164-plinth-plutarch-comparison-vesting-spend × cabol (W1, round 1)

**VERDICT: REVISE** — two class-5 (license/provenance) findings with exact
corrections below (F-1 lane-id mismatch vs coverage.jsonl / CBL-30(2); F-2
Plinth-twin variant not recorded per W1-selection instruction). Classes 1, 2,
3, 4, 6 pass with zero blocking findings. **a6_confirmed: true** — every
locked-surface form used is authority-sanctioned and the route rejection is
independently reproduced and logged. On application of F-1/F-2 the artifact
is recordable as **accepted-pending-route** (rubric §5, plan A6); no semantic
rework is required.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh — per task dispatch (AGENTS.md review-provider substitution
  2026-09-22).
- Identity date given by the task: 2026-09-22; checks in this dossier were
  executed on system date 2026-09-23.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  present: `git cat-file -t` → `commit`, dated 2026-09-18 20:58 +0900).
- Round: W1 review round 1 (campaign plan T-14/T-21), rubric
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Bias control (plan §9): the translator's self-report is not in the repo and
  was not requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md` were treated
  exclusively as claims to audit; none was credited as proof. Every claim below
  marked ✓ was independently re-derived from the corpus source, the style
  authorities, or a command run in this session.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol`
- sha256 `499620e9fb2f54cddbd66aa097162164a615445fb459102f4b7596e5be89bb9e`
  — **verified** with `shasum -a 256`, matches the task pin.
- Committed state: last touched by `6697c680e` (2026-09-23 13:03 +0900);
  `git status --porcelain` on the unit directory is clean (reviewed bytes =
  committed bytes).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Vesting/Contracts/Vesting.hs`
  — read **in full** (252 lines); sha256
  `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5`
  **verified**, matches the row pin, the artifact header (line 6) and
  SOURCE.md.

---

## Class 1 — Fidelity: PASS

Full trace of every policy-bearing element of `mkVestingValidator`
(Vesting.hs) to the artifact or to a recorded gap. Source line numbers were
checked against the file itself, not against the claims.

| Source element (Vesting.hs) | Where in artifact / record | Status |
|---|---|---|
| ctx decomposition txInfo/redeemer/scriptInfo (161-167) | LINKAGE `01/02` levels, artifact:99-121 | ✓ |
| `PSpendingScript` purpose match (169); `_ -> perror` (251) | `02 SPENDING-INFO USAGE DATA TAG 1.` artifact:121; banner:78-80 records boundary rejection per LD-C3 ("Any constructor, arity, field, or leaf mismatch rejects the validator atomically" — PHASE8-DESIGN-ACTIONS.html, LD-C3 section) | ✓ |
| `PDJust` datum arm (171) / `PDNothing -> perror` (250) | `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` artifact:127; `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` artifact:144-157 (LOCK:40-54 pattern verbatim; LD-C3: "IS OMITTED is true only for a valid Nothing") | ✓ |
| Datum 4 fields beneficiary/start/duration/amount (178-188) | artifact:128-132, exact 4-child arity (LD-C3: "Missing and extra fields reject" — arity is policy; children match the source record) | ✓ |
| Signer gate `pmustBeSignedBy` (199, def 115-121) | `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` artifact:147-149 (LOCK:48-49 verbatim) | ✓ |
| Redeemer `PRelease` decode (209) | `EVALUATE MATCHING REDEEMER WHEN CONSTR 0 (WS-DECLARED-AMOUNT) … WHEN OTHER REJECT` artifact:145-154; single-constructor tag 0 verified from VestingState.hs:40-45, 70-78 (`Release Integer`, `DeriveAsDataStruct`) | ✓ |
| Own-input lookup + contractAmount (36-44, 52-64, 203-208) | recorded gap: banner:42-45, LIMITATIONS cabol §1 | ✓ recorded |
| `released`/`releaseAmount`/linear formula (213, 214-220, 143-153) and `declared == releaseAmount` (241-242) | recorded gap: banner:46-52, LIMITATIONS cabol §2-3 (no dead COMPUTE emitted — deliberate, disclosed) | ✓ recorded |
| Payment leg `beneAdaOut == declared + beneAdaIn - fee` (243-246), folds (46-99, 221-222), fee (212) | recorded gap: banner:53-56, LIMITATIONS cabol §4 | ✓ recorded |
| Continuation leg: outputs-at-address, `plistLength == 1`, inline-datum read-back, whole-record datum equality (223-238, 101-113, 131-137) | recorded gap: banner:57-60, LIMITATIONS cabol §5 (whole-record equality = CBL-25 bullet "Whole-record structural equality", sections/cabol.md:266-268) | ✓ recorded |
| `txEarliestTime` / `pgetEarliestTime` non-finite → 0 (211, 123-129) | recorded deviation: banner:61-68, LIMITATIONS cabol §6; locked-view rejection of infinite bounds corroborated by LD-C3 text ("infinite or malformed lower bounds reject"); source behavior on unbounded ranges corroborated by test/Vesting/Test/Vesting.hs:656-657 (`neginf_range_nonzero_claim`, `posinf_range_nonzero_claim` — both `assertFails`, exact lines verified) | ✓ recorded |
| Final conjunction `pcheck` (239-247) | inexpressible legs → fail-closed `REJECT BECAUSE "RELEASE ACCOUNTING NOT EXPRESSIBLE"` artifact:150-151 | ✓ recorded |
| Helper plumbing (`pcheck`, `plistLength`, `phoistAcyclic`, `pfix`, `punsafeCoerce`) | host machinery, not policy; not translated (A7/CBL-24) — consistent with the unit doc preamble | ✓ n/a |

- **Purpose preserved (A9):** spending, never swapped; `* purpose: spending`
  header line 8; TAG 1 SPENDING-INFO is the sole purpose declaration
  (CBL-04, sections/cabol.md:66-80; LD-C3: "TAG 1 on SPENDING-INFO is the one
  purpose declaration"; no `SCRIPT-PURPOSE.` anywhere in the artifact —
  correct, since "SCRIPT-PURPOSE cannot accompany this linkage description").
- **Posture ladder adjudication (CBL-28):** rung (b) fail-closed is the
  **correct** choice, not merely a permitted one. CBL-28(b) applies "when the
  leg cannot be expressed and accepting would authorize unverified state
  transitions" (sections/cabol.md:330-345): the unexpressible legs
  (`declared == releaseAmount`, the ADA balance identity, the continuation
  output) are exactly what conditions the source's acceptance; accepting after
  the signature leg alone would let a beneficiary drain the whole contract
  UTxO with any declared amount — strictly weaker than the source. The lane's
  flagged alternative (CU-211-style rung (a) accept-after-signature,
  LIMITATIONS "Lane uncertainties") is **rejected** by this review for that
  reason; banner:70-81 states the rationale correctly.
- **Net acceptance relation verified against the artifact text:** `grep -c
  ACCEPT` → **0 occurrences**; every path (Nothing datum, WHEN OTHER, signed
  CONSTR 0, boundary mismatch) rejects. The claimed relation "strictly
  STRONGER — accepts nothing where the source conditionally accepts"
  (banner:74-78; LIMITATIONS cabol §7) is accurate, and the required
  net-relation sentence (CBL-28) is present in LIMITATIONS.
- **All ≈25 line citations in banner + LIMITATIONS cabol section checked
  against the source:** every one exact or within one line of the cited
  construct (e.g. `36-43` for `pfindOwnInput`, whose body closes at 44;
  `199`, `209`, `211`, `212`, `213`, `214-220`, `223-238`, `239-247`,
  `241-242`, `243-246`, `250`, `251`, `115-121`, `123-129`, `131-137`,
  `143-153`, `52-64`, `67-99` — all ✓). Test-file citations verified exact:
  defaultDatum builder test/Vesting/Test/Vesting.hs:64-71 ✓;
  `redeemer = Release declaredAmount` :118-120 ✓; inline datum on the spent
  input :127 and on the continuation output :149 ✓; unbounded-range nonzero
  claim failures :656-657 ✓. FC05 `CALL "tx-valid-from"` citation
  (banner:63-64) → `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:70`
  exact ✓.
- Wire-shape claims (banner:24-31): datum = `Constr 0 [pkh, int, int, int]`,
  redeemer = `Constr 0 [int]` — independently confirmed from
  VestingState.hs:24-34/40-45 (`PlutusTx.asData`, single constructors) and
  :51-64/:70-78 (`DeriveAsDataStruct`), plus the test builders. LIMITATIONS
  cabol §8 honestly discloses that VestingState.hs (sha256 `9d1a79aa…`,
  **re-verified this session**: `9d1a79aad655becb80876f45f77982226974267664a8ef50a60c16752d15ec59`)
  is outside the row-pinned hash.

No silent simplification found; no policy literal dropped unrecorded.

## Class 2 — Surface legality: PASS (A3 by sanction, not by route)

Every construct checked against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
re-verified = style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
re-verified = pin `454ed2ab…f9bf4`), `sections/cabol.md` (v1.0 + v1.1), and
the FC00-FC07 canonical set:

| Artifact form (line) | Sanction |
|---|---|
| Four divisions in order + `END CONTRACT CU-164-VESTING.` (83-158) | CBL-01; LOCK:1-5,55 |
| Fixed columns: Area A col 8, statements col 12, comments col 7, 0 tabs | CBL-02; verified mechanically (`grep -c $'\t'` → 0; col audit vs LOCK byte-identical on shared lines) |
| `CONTRACT-ID.`/`AUTHOR. "<lit>".`/`DATE-WRITTEN. "<date>".` + col-7 A1 banner (1-12, 84-86) | CBL-03; CU-005 (pilot r1 ACCEPT, cited in CBL-27) has the identical banner-first layout |
| No `SCRIPT-PURPOSE.` with tagged LINKAGE; purpose in banner (8) | CBL-04; LD-C3 verbatim |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (88-90) | CBL-05; LOCK:5, FC01:12 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb paragraph `VALIDATE-VESTING.` (134-135) | CBL-06 (LOCK:45-46); CBL-20 (FC01:35 has the same paragraph name) |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` … full positional TxInfo with 16 slots, `FILLER USAGE DATA. *>` skips, `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (99-118) | CBL-09; LOCK:10-30 line-for-line; LD-C3 expanded extract (HTML ~506-536) |
| `02 REDEEMER USAGE DATA.` (119) | LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (121-124) | LOCK:34-37 verbatim incl. comment `* SpendingScript = Constr 1 [TxOutRef, Maybe Datum]` (LOCK:33); LD-C3 "TAG 0 … belongs on SPENDING-REF, while TX-ID is a 32-byte leaf" |
| `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` + typed children `PAYMENT-KEY-HASH` / `POSIX-TIME` / `INTEGER` / `INTEGER` (127-132) | LOCK:40-43 shape; `USAGE INTEGER` sanctioned by LOCK:37; `USAGE POSIX-TIME` by LOCK:43 + LD-C3 ("unbounded Plutus integer … A fixed PIC S9(18) COMP-5 would add a range restriction"); ordered children only, no FIELD-INDEX mixing (LD-C3) |
| `01 WS-RELEASE-WORK.` / `05 WS-DECLARED-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.` in WORKING-STORAGE (94-95) | CBL-21/CBL-22; FC05:39-40 identical spelling; bind targets in DATA DIVISION per CBL-15 + FC05:43-45 |
| `IF VESTING-DATUM IS NOT OMITTED … ELSE … END-IF.` (144-157) | CBL-13; LOCK:47-54 |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (…) / WHEN OTHER / END-EVALUATE` (145-154) | CBL-14 (WHEN OTHER present) + CBL-15 (FC05:68-88 verbatim construct; operand is the LOCK-declared REDEEMER DATA item; in-wave precedent `EVALUATE MATCHING REDEEMER` at CU-204-vesting.cabol:120 and CU-211-pebble-linear-vesting.cabol:149 — both verified in-tree; LIMITATIONS discloses that no FC canonical applies it to a REDEEMER, which is accurate: FC05 applies it to VAULT-DATUM) |
| Sentence-medial scope terminators without periods (`END-EVALUATE` before `ELSE`, line 154) | FC05:74 (`END-IF` without period mid-arm) and LOCK:50 (`ACCEPT` without period before `ELSE`); sentence closes at `END-IF.` (157) |
| `VALIDATE SIGNATURE OF … OF … USING … OF …` qualified form (147-149) | CBL-12/CBL-17; LOCK:48-49 verbatim words |
| `REJECT BECAUSE "<distinct literal>"` ×3 (150-153, 156); reason-on-next-line wrap | CBL-07; LOCK:52; FC05:72-73 wrap pattern |
| No `ACCEPT` anywhere | CBL-28(b)/CBL-07 interaction: fail-closed posture recorded with net relation; reject-all is a permitted posture (CBL-28, CU-017 shape) — see Class 1 adjudication |
| Single self-contained file; no COPY/imports/pseudo-imports/UPLC/host code; no `CALL`, no loops, no `GO TO`-family; no C-family operators or host-language paths in code lines | CBL-24, CBL-25, A7; leakage grep (`==`, `&&`, `::`, `->`, `txInfo.`, `datum.`, `ctx.`) on non-comment lines → 0 hits |

No invented syntax found. No cross-language leakage. Nothing in the artifact
depends on route acceptance (A3 judged by sanction per the task law).

## Class 3 — Idiomaticity: PASS

Reads as LOCK ∘ FC05 — the locked-surface idiom: banner documents datum/
redeemer wire shapes and Constr tags (CBL-03 long form, FC05:6-32 pattern),
gap numbering mirrors the source's own leg order, paragraph name matches the
FC01 canonical (`VALIDATE-VESTING`, FC01:35), CONTRACT-ID derives from the
unit id per CBL-20 (`CU-164-VESTING`, cf. sibling CU-204 → `CU-204-VESTING`),
WS- naming and PIC conventions per CBL-21/22, comment discipline per CBL-23
(numbered policy-step comments inside the procedure, `*>` positional tails on
FILLERs exactly as LOCK). No non-idiomatic-but-legal constructs requiring
rewrite suggestions. (Observation O-5 below notes the declared-but-unused
`TIME-RANGE` field; it mirrors LOCK's positional completeness and the banner
explains why no time leg is expressed — no change requested.)

## Class 4 — Honesty: PASS (no REJECT/REVISE trigger)

Every testable claim in SOURCE.md (cabol-relevant parts), LIMITATIONS.md
(cabol section) and the artifact banner was audited; none was credited as
proof; all checked out (citations table in Class 1; hashes in Class 5 and
"Checks run"). Specifically:

- Posture claims verified against the artifact text itself (0 × `ACCEPT`).
- LIMITATIONS cabol §1-§8: each gap claim re-derived from the source lines ✓;
  the `9d1a79aa…` sibling-hash disclosure re-computed ✓.
- "Parser/compile not run (forbidden by the work order)" — consistent with
  HARNESS.md lane law ("lanes do not run builds, L-4"); VERIFICATION.md is
  controller-run and its recorded diagnostic matches my independent
  reproduction byte-for-byte on the first line (Class 6).
- Reviewer token `queued (a senior review is pending; you never self-accept)`
  (artifact:12) — no self-acceptance; CBL-30(1) compliant.
- Lane uncertainties are candid (tag-0 rests on standard PlutusTx encoding +
  test builders — correct; posture alternative flagged for senior review —
  adjudicated above; EVALUATE-MATCHING-on-REDEEMER precedent claim verified
  in-tree).
- Wording-level inaccuracies found are recorded as observations O-1/O-3/O-4
  below; none overstates enforcement, omits a limitation, or fabricates
  verification data — the honesty bar for REJECT is not approached.

## Class 5 — License/provenance: REVISE (F-1, F-2)

A1 header fields (artifact:1-12) present and verified: unit-id ✓, corpus-row
CC-0164 ✓ (row data per task + W1-selection.md:67), source-repo ✓,
source-commit `e21532661107…` ✓ (matches the corpus checkout directory and
SOURCE.md), source-path ✓, source-sha256 ✓ (independently recomputed),
license BSD-3-Clause ✓ (corroborated upstream:
`plinth-plutarch-paper-code.cabal:5` → `license:       BSD-3-Clause`; note
the pinned checkout has no top-level LICENSE file — the .cabal declaration is
the in-repo evidence; row license per task matches; A8: not GPL/AGPL),
base-commit ✓ (verified present in history), date ✓ (see O-2), reviewer
`queued` ✓ (correct for a first-round artifact per CBL-30(1) and the task's
reviewer-field law). SOURCE.md carries the same provenance set ✓. Two
findings:

**F-1 (REVISE-level) — lane id does not match coverage.jsonl and uses the
retired CC-row-based form.**
- Artifact:11 → `      * lane: w1-cc-0164-cabol`; artifact:85 →
  `       AUTHOR. "W1-CC-0164-CABOL".`
- Ledger (read-only grep, no writes):
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` at HEAD (committed in
  the same commit `6697c680e` as the artifact) records for this unit/language:
  `{"unit_id": "CU-164-plinth-plutarch-comparison-vesting-spend", "language": "cabol", "lane": "w1-cu-164-cabol", "review": "queued (W1 round 1)"}`.
- Law: CBL-30(2) (sections/cabol.md:359-367): "Lane ids are unit-based,
  `wave-<unit-slug>-cabol`, matching coverage.jsonl; the pilot's CC-row-based
  `pilot-cc-NNNN-cabol` header ids are retired (S-9)." `w1-cc-0164-cabol` is
  CC-row-based and ≠ coverage's `w1-cu-164-cabol`.
- **Exact correction:** artifact line 11 →
  `      * lane: w1-cu-164-cabol`. Recommended for consistency (AUTHOR is a
  free literal under CBL-03, so not itself blocking): line 85 →
  `       AUTHOR. "W1-CU-164-CABOL".`
- Scope note for the controller (not part of this artifact's correction):
  siblings share the defect — CU-204-vesting.cabol:11 `w1-cc-0204-cabol`,
  CU-211-pebble-linear-vesting.cabol:11 `w1-cc-0211-cabol` (both verified),
  while coverage.jsonl uses `w1-cu-211-cabol` etc. The W1 authoring gate
  evidently filled WORK-ORDER-TEMPLATE `<LANE-ID>` (template line 111) with
  CC-based ids wave-wide; a batch correction may be cheaper than per-artifact
  revise rounds.

**F-2 (REVISE-level) — the Plinth twin is not recorded as the unselected
variant anywhere in the unit's cabol-facing records.**
- Selection instruction: `waves/W1-selection.md:67` (CU-164 row): "pick the
  Plutarch main source, **record the Plinth twin as variant**."
- The twin exists in the pinned checkout:
  `src/Vesting/Contracts/VestingPlinth.hs` (directory listing; corroborated by
  `app/BenchScripts.hs:53` importing `plinthVestingScript`).
- The artifact banner (lines 14-31) identifies Vesting.hs/mkVestingValidator
  but never mentions the twin; SOURCE.md and LIMITATIONS.md (cabol section)
  likewise contain no variant record (`grep -i plinth` on both → only the
  unit/repo name). The karda LIMITATIONS note about "the repo's minting half"
  is a different subject.
- Convention precedent: CU-026's selection note carries the same "record … as
  variant" instruction and its cabol banner records the dropped variant
  (CU-026-…-payment-spli.cabol:20-21 "…the file's naive full-validation
  variant, not the referenced…").
- **Exact correction:** add col-7 banner lines to the artifact (suggested
  placement: after line 15, inside the identification block), e.g.:
  `      * Variant record (W1-selection.md row 12): the repo's Plinth`
  `      * twin src/Vesting/Contracts/VestingPlinth.hs (same commit) is`
  `      * the unselected variant; this artifact translates only the`
  `      * row-pinned Plutarch source Vesting.hs.`
  Controller option: mirror the record in the unit's SOURCE.md so the other
  four languages inherit it (SOURCE.md is controller-assembled; the cabol
  revise lane's write scope is the artifact).

## Class 6 — Parse evidence: PASS (reproduced)

- VERIFICATION.md cabol block records: command
  `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`),
  **exit 1**, mechanical state `parse-rejected-route-prelock`, first
  diagnostic line
  `examples/…/CU-164-….cabol:99:36: examples/…/CU-164-….cabol:99:36: Syntax error |   99 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |…`.
- **My independent reproduction** (no build run; binary used as found —
  `_build/install/default/bin/cabol` → symlink to `_build/default/src/cabol.exe`,
  executable present, mtime Sep 14 08:54):

  ```
  $ cd /Users/angerman/Projects/zw3rk/cabol && _build/install/default/bin/cabol parse \
      examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol
  exit=1
  stderr (first diagnostic line):
  examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol:99:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol:99:36: Syntax error

    99 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
       |                                    ^

  Error: Unknown keyword '0'

  Did you mean 'IF'?
  ```

  stdout empty. First diagnostic line matches VERIFICATION.md and the task's
  quoted line exactly (including the doubled path prefix); the caret sits at
  col 36 on the locked `USAGE DATA TAG 0.` statement.
- Route cause matches the documented baseline: HARNESS.md records the locked
  fixture rejection as cabol `:10:36 Error: Unknown keyword '0'` on
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — same statement, same column, same
  root error as artifact `:99:36`. The rejection therefore stems from the
  sanctioned locked form, not from any unsanctioned construct.
- Mechanical state `parse-rejected-route-prelock` is the correct HARNESS.md
  vocabulary; route (`parse` for cabol) matches the HARNESS route table;
  "accepted-pending-route is conferred only by senior review" respected —
  this review confers it conditionally on F-1/F-2.

### A6 determination: **a6_confirmed = true**

(a) every locked-surface form the artifact uses is authority-sanctioned —
form-by-form table in Class 2 (LOCK line-for-line on the LINKAGE block;
Phase 8 LD-C3 text; CBL rule ids; FC05 for EVALUATE MATCHING; in-tree
precedents CU-204:120/CU-211:149 for the REDEEMER operand), and (b) the parse
failure is reproduced by me (above) and logged in VERIFICATION.md (matching
byte-for-byte on the first diagnostic line). Rubric §5 conditions both met.

## Findings summary

| # | Class | Level | Finding | Correction |
|---|---|---|---|---|
| F-1 | 5 | REVISE | Header `lane: w1-cc-0164-cabol` (artifact:11; echoed in AUTHOR:85) ≠ coverage.jsonl `w1-cu-164-cabol`; CC-row form retired by CBL-30(2) | line 11 → `      * lane: w1-cu-164-cabol`; recommended line 85 → `       AUTHOR. "W1-CU-164-CABOL".` |
| F-2 | 5 | REVISE | Plinth twin `src/Vesting/Contracts/VestingPlinth.hs` not recorded as unselected variant (W1-selection.md:67 instruction; CU-026 cabol:20-21 precedent) | add col-7 banner lines recording the twin as the unselected variant (suggested text in Class 5) |
| O-1 | 1/4 | observation | Banner:33 "Expressed policy, in source order" lists redeemer (209) before signature (199); the source evaluates the signature gate (198-199) before the redeemer decode (209), and the artifact body (145-149) evaluates redeemer before signature. Conjunctive gates under an all-reject posture → zero acceptance-relation impact; cited line numbers are accurate | optional wording fix at next touch ("expressed legs" without "in source order", or reorder the listing) |
| O-2 | 5 | observation | Date fields diverge across unit docs: artifact:10 `* date: 2026-09-22` + DATE-WRITTEN "2026-09-22" (lane writing date; siblings CU-204/CU-211 identical) vs SOURCE.md "Translation date: 2026-09-23" (controller assembly date; W1 authoring commit 6697c680e is 2026-09-23 13:03) | controller convention call; artifact field is not wrong as the writing date |
| O-3 | 4 | observation | SOURCE.md karda section (line 38): "the pinned source is the **Plinth** mkVestingValidator under PSpendingScript (Vesting.hs:169)" — Vesting.hs is the **Plutarch** implementation (imports Plutarch.LedgerApi.V3/Plutarch.Prelude, Vesting.hs:15-16; PSpendingScript is Plutarch); the Plinth twin is VestingPlinth.hs. Unit-doc mislabel in the karda section (controller-assembled); the cabol artifact and cabol LIMITATIONS label the stacks correctly ("PlutusTx.asData, DeriveAsDataStruct") | controller fix in SOURCE.md karda line; outside the cabol revise lane's scope |
| O-4 | 4 | observation | LIMITATIONS cabol uncertainty "the repo has no off-chain driver": `app/BenchScripts.hs` exists (imports Vesting.Contracts.Vesting:52, Vesting.Test.Vesting:54; runVestingComparison:143) — a compile/eval bench harness consuming the test module's builders, not a tx-building off-chain driver. The encoding-evidence conclusion (tags from derives + test builders) is unchanged and independently verified | none required; claim materially accurate |
| O-5 | 3 | observation | `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (artifact:108) is declared in LOCK's spelling but unused (time legs are recorded gaps, banner:61-68) — positional fidelity to LOCK:19, documented; harmless | none |

## Checks run (this session, 2026-09-23)

1. `shasum -a 256` on: corpus `src/Vesting/Contracts/Vesting.hs` →
   `ed3a77b0…38f5` ✓ pin; artifact → `499620e9…bb9e` ✓ pin;
   `src/Vesting/Types/VestingState.hs` → `9d1a79aad655…` ✓ LIMITATIONS claim;
   `test/Vesting/Test/Vesting.hs` → `7230e3dccebf…` (recorded; unpinned);
   LOCK → `e04afa5e…e3c` ✓ style-guide pin; PHASE8-DESIGN-ACTIONS.html →
   `454ed2ab…9bf4` ✓ pin.
2. Read Vesting.hs in full (252 lines); read VestingState.hs in full; verified
   every cited line range by `grep -n`/`sed -n` on the test file
   (64-71, 118-120, 127, 149, 656-657 exact).
3. Read in full: REVIEW-RUBRIC.md; sections/cabol.md (v1.0 + v1.1, 374 lines);
   HARNESS.md (route table, mechanical states, baseline evidence); LOCK via
   `cat -A` (whitespace-exact); FC05 ref.cabol; FC01 ref.cabol; SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md of the unit; extracted LD-C3 section text
   from PHASE8-DESIGN-ACTIONS.html (`sed -n '496,640p'` + tag strip).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   recorded verbatim above; `ls -la` on the binary chain (symlink →
   `_build/default/src/cabol.exe`, present, mtime Sep 14 08:54). **No build
   run** (dune/make prohibited; none needed — executable present).
5. Mechanical artifact checks: `grep -c $'\t'` → 0; comment-column audit → all
   `*` at col 7; Area A/B column audit on lines 83-158 → divisions/01-levels/
   paragraphs/END CONTRACT at col 8, procedure statements col 12, nested data
   indentation byte-identical to LOCK/FC05; foreign-syntax leakage grep on
   code lines → 0 hits; `grep -c ACCEPT` → 0.
6. Read-only ledger/precedent lookups: coverage.jsonl CU-164 rows (lane ids
   `w1-cu-164-<lang>`) and CU-211 rows (`w1-cu-211-<lang>`);
   `git log`/`git show` on coverage.jsonl (lane value present at 6697c680e);
   `git cat-file -t 2c2700dcc…` → commit (2026-09-18); `git log -1` +
   `git status --porcelain` on the artifact (clean at HEAD);
   headers of CU-005/CU-204/CU-211 cabol artifacts (layout, lane ids,
   AUTHOR, reviewer tokens); `grep -n "EVALUATE MATCHING"` →
   CU-204:120, CU-211:149; CU-026 cabol variant record (lines 20-21);
   W1-selection.md CU-164 row (line 67).
7. License corroboration: `grep -in license plinth-plutarch-paper-code.cabal`
   → line 5 `license:       BSD-3-Clause`; repo root listing → no top-level
   LICENSE file; `ls app/` + head/grep of `app/BenchScripts.hs`.

## Not checked / not run

- No `dune build`, no `make`, no compilation to UPLC — prohibited by the task
  and unnecessary (parse binary present). Post-lock parser/kernel behavior
  (whether the locked surface compiles this artifact, TAG-boundary runtime
  semantics, `VALIDATE SIGNATURE` lowering) is **not executable at the base
  commit**; LD-C3's normative text was taken as the authority for those
  semantics, not observed behavior.
- The four sibling-language artifacts (.abas/.clog/.karda/.pascard) were not
  scored (other reviewers); their LIMITATIONS/SOURCE sections were read only
  as unit-doc audit input. The karda lane's cross-language posture-divergence
  flag (pascard accepts vs fail-closed siblings) is noted for controller
  reconciliation and is outside this cabol review — this review independently
  adjudicates cabol's rung (b) as correct on its own merits.
- `VestingPlinth.hs` was not read in full (existence + BenchScripts import
  only) — it is the unselected variant; the row-pinned source is Vesting.hs.
- The repo's minting half and the `site/`, `src-errormsg*` trees are outside
  the row pin — not read.
- The translator's self-report: absent from the repo by design; not requested,
  not reconstructed (bias control).
- Campaign ledgers were touched read-only only (grep/git show on
  coverage.jsonl for the F-1 cross-check); nothing was written outside this
  dossier. review-log.jsonl / campaign.lock.json / units.jsonl /
  catalogue-map.jsonl / STATUS.md were not opened.
- Pilot review dossiers (pilot-r1/r2/t17) were not consulted for this verdict;
  style-guide v1.1's citations of pilot outcomes (CBL-27/28/30) were used as
  the authority text they are.

## Verdict

**REVISE** — apply F-1 (artifact:11 lane id → `w1-cu-164-cabol`; recommended
AUTHOR alignment at :85) and F-2 (banner variant record for the Plinth twin).
Both are header/banner corrections; no body change is requested or permitted
by these findings. Classes 1/2/3/4/6 pass; a6_confirmed = true. After the
corrections land, the artifact is recordable as **accepted-pending-route**
(route rejection at 99:36 is sanctioned-form evidence, re-verify at the wave
integration gate per HARNESS.md). This is revise round 1 of at most 2
(plan L-5); the corrections go to a fresh revise lane.

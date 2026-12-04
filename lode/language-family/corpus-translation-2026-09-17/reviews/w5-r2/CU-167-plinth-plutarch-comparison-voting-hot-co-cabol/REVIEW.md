# REVIEW — CU-167-plinth-plutarch-comparison-voting-hot-co × cabol (W5 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route per plan §8 A6 / rubric §5 — a6_confirmed
  is true and the pre-lock route rejects the locked surface, reproduced and logged).
  All three round-1 corrections verified applied-exactly on the current bytes; the
  artifact re-scored afresh under all six rubric classes with zero blocking findings.
  Per L-5 this is the final round: the artifact is recorded accepted.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned, and the parse failure is reproduced by me and logged in
  VERIFICATION.md (evidence under class 6).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W5 review round 2 (campaign plan T-21/L-5).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol`
  (sha256 `92049b25404eabfce67d3f6f6b679237229b8ec3e3cd677f1350ce7f34394e0b` —
  verified by me with `shasum -a 256`, matches the ask; 187 lines, read in full).
  The bytes differ from round 1 (`442cd58a…`) — the revision is real and confined to
  the documentation corrections plus their neighborhood; logic, surface and posture
  are unchanged (verified below, including the four round-1 resolved non-findings).
- **Corpus source of record:**
  `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Voting/Contracts/Voting.hs`
  (sha256 `ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed` —
  verified by me with `shasum -a 256`, matches the pin; read in full, 96 lines).
- Verdict formed from the artifact, the corpus source, the style authorities
  (style guide `sections/cabol.md` CBL-01..CBL-30 + umbrella `STYLE-GUIDE.md`,
  LOCK `test/family/locked_fc01/family_vesting_claim.cabol` sha256
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  re-verified by me, FC00–FC07 under `examples/family/contracts/`, the Phase 8
  authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  and `phase8-action-ledger.json`) and my own runs — never from any translator or
  reviser self-report (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md were treated as controller-assembled claims, audited against
  reality, and credited as nothing else.

## Round-1 corrections — verification on the current bytes

- **F1 (citation drift, probe line numbers) — applied-exactly.** Banner :70-72 now
  cites "src/cps/transform.ml dispatch table at the base pin, entry 3569; builder
  2715-2732; lookup transform_v3_helpers.ml 2216-2240". I verified each number at
  base `2c2700dcc` myself: `git show 2c2700dcc…:src/cps/transform.ml | grep -n` →
  **:3569** `("value-spent-of-asset",        value_spent_of_asset);` (dispatch
  entry), builder doc comment **:2715** through `and value_spent_of_asset` :2720
  and the closing `InvalidCallUsage` raise :2731-2732, and
  `git show …:src/cps/transform_v3_helpers.ml | sed -n '2216,2240p'` → the
  `vsa_*` `value_spent_of_asset_lookup` body (input fold, TxInInfo→TxOut→value
  field walk). All three citations are now pin-accurate; the stale working-tree
  numbers (3612/2758-2776) are gone.
- **F2 (citation drift, Phase 8 line) — applied-exactly.** LIMITATIONS.md cabol §
  uncertainties item 1 (line 16) now cites
  "PHASE8-DESIGN-ACTIONS.html, line 92: VotingScript = Constr 4 [Voter]". I
  verified: `sed -n '92p'` → `VotingScript     = Constr 4 [Voter]` (inside the
  wire-fact block lines 88-99, Haddock-linked); `sed -n '31p'` is CSS, confirming
  the old citation was drift and the new one is exact.
- **F3 (precedent on a same-wave sibling) — applied-exactly.** Banner :27 now
  reads "Variant record (CU-164 convention; CU-162 same-repo context):" and
  :36-38 "(CBL-09's FILLER-skip rule, LOCK; CU-162 same-repo context)" — both
  lead with CU-164 / CBL-09+LOCK, and CU-162 survives only as explicitly-marked
  same-repo context, exactly the ordered correction. CU-164 is a legitimately
  accepted W1 precedent (w1-r1 REVISE → w1-r2 **VERDICT: ACCEPT**, dossier line 3;
  its artifact carries the variant-record convention at CU-164 `.cabol:23-25`),
  so the re-grounded citations rest inside the accepted precedent set.

**Round-1 resolved non-findings — confirmed not "fixed" into defects:** (a) the
aggregate gate stays `IS NOT EQUAL TO 1` (:180), not relaxed to the doc's `>= 1`
(which would fail open on a lone qty-2 input the source rejects at Voting.hs:52);
(b) the reviewer token stays `queued` plus prose (:12); (c) the TAG 0/TAG 4 forms
are untouched and still parse-reject at 135:36 (my reproduction below); (d) the
17-slot all-opaque FILLER TxInfo layout is preserved (:137-152).

## Six rubric classes (scored afresh)

### 1. Fidelity (blocking) — PASS

Source = `Voting.hs` (Plutarch `mkVotingValidator`, read in full). Every
policy-bearing element traced or recorded:

- **Purpose: voting, preserved (A9).** Source dispatches `PVotingScript _ ->
  validator; _ -> perror` (:91-95). Artifact: `* purpose: voting` (header :8) +
  `02 VOTING-INFO USAGE DATA TAG 4.` (:162) as the one purpose declaration
  (LD-C3); no `SCRIPT-PURPOSE.` — CBL-04's locked-surface rule. Every non-voting
  purpose rejects at the TAG 4 decode — same direction as the source's `perror`
  (:95), mechanism difference recorded (LIMITATIONS line 11, "LD-C3 atomic
  decode").
- **The one policy gate: some spent input carries exactly one unit of (cs, tn)**
  (`panyInputHasNFT` :64-74 → `pinputHasNFT` :58-62 → `pvalueHasNFT` :29-32 →
  `pfindCSEntry` :34-44 → `pfindTNEntry` :46-56 with `pasInt # … #== 1` at :52).
  Artifact restates the per-input existential as the aggregate
  `CALL "value-spent-of-asset" … RETURNING WS-SPENT-QTY` +
  `IF WS-SPENT-QTY IS NOT EQUAL TO 1 REJECT BECAUSE "COMMITTEE NFT NOT SPENT"`
  (:177-182). I verified the probe's semantics at the base pin myself: the
  builder doc (:2715-2719) says it "folds over [txInfo.inputs], summing
  [(policy, name)] amount across every spent input's resolved value" with **no**
  credential filter, and the `vsa_*` lookup (transform_v3_helpers.ml:2216-2240)
  walks each resolved value's map of maps (mirroring the source's `pasMap`),
  accumulator seeded 0. Input quantities are nonnegative, so Σ==1 ⟺ exactly one
  input carries qty 1 ⇒ the artifact's accept set {Σ==1} is a strict subset of
  the source's {∃ input with qty 1}: no fail-open. The converse corner (1+1
  split across two inputs: source accepts, artifact rejects) is disclosed in
  banner :76-89 and LIMITATIONS lines 9/13 — the CBL-28(b) fail-closed rung
  with the mandatory net-relation sentence (LIMITATIONS line 13).
- **The existential is genuinely unspellable on this surface** (audited, not
  credited from any self-report): I enumerated the full V3 CALL catalogue at the
  pin (`git show …:src/cps/transform.ml | sed -n '3540,3625p'`) — the input-count
  probes are `count-tx-inputs-at-script` (credential-filtered; builder doc
  :2756-2760 "counting entries whose payment credential is a [ScriptCredential]
  matching the supplied hash", verified by me),
  `count-tx-inputs-at-address-with-lovelace-at-least` (address-filtered), and
  `value-of-input-asset` takes a compile-time index; no probe returns the
  unfiltered tx input count. CBL-25 bars list-length intrinsics and recursion, so
  CBL-16's declared-bound law bars a hand walk. Gap correctly recorded, not
  surrogated.
- **Parameters csData/tnData (:90)** — applied-validator arguments with no
  carrier on the locked one-argument `USING` boundary (LD-C3, LOCK:45); datum
  relocation unavailable (VotingScript = Constr 4 [Voter] carries no datum,
  PHASE8:92). Spelled as CBL-30(3) disclosed placeholders `PIC X(28)/PIC X(32)
  VALUE SPACES` (:126-128) — verbatim the accepted idiom, spot-verified by me:
  CU-084 `.cabol:50`, CU-113 `.cabol:151-152`, CU-050 `.cabol:212`, CU-010
  `.cabol:166`. Fail-closed until deployment binds the credential, recorded
  (banner :43-58, LIMITATIONS line 10).
- **Datum/redeemer opaque** — `02 REDEEMER USAGE DATA.` (:155) with the source's
  never-inspected PData arguments (:89-90); recorded (LIMITATIONS line 12).
- **Variant record** — `VotingPlinth.hs` exists at the pinned repo (sha256
  `755961a8e7dd…` recomputed by me, matching the disclosure); only the
  row-pinned `Voting.hs` translated. Accurate.

### 2. Surface legality (blocking) — PASS

Every form authority-sanctioned (A3/A7), judged by sanction, not route
acceptance:

- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` + 17 `03 FILLER USAGE DATA.` slots /
  `02 REDEEMER USAGE DATA.` (:135-155) — byte-shape identical to LOCK:10-31
  (same 17 TxInfo positional slots, same indentation geometry, `*>` tails per
  LOCK:12).
- `02 VOTING-INFO USAGE DATA TAG 4.` + `03 FILLER USAGE DATA. *> voter
  (ignored)` (:162-163) — LOCK:34's tagged-group pattern (third positional
  ScriptContext group after TxInfo and Redeemer, matching Constr 0
  [TxInfo, Redeemer, ScriptInfo]) with CBL-09's FILLER-skip rule; TAG 4
  grounded in the Phase 8 wire fact at **HTML :92** (verified by me) within the
  authoritative Haddock-linked block :88-99. My TAG census across all corpus
  `.cabol`: TAG 0 ×419, TAG 1 ×96, TAG 2/3/4/5 ×1 each — CU-167 is the
  campaign's first voting linkage, exactly as LIMITATIONS uncertainty 1
  discloses; the authority (LOCK's tagged-group form + Phase 8's tag number)
  carries it, and the sibling map cited there is real (CU-162
  `02 PROPOSING-INFO USAGE DATA TAG 5.` :185, verified).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:165) — LOCK:45; LD-C3 verified
  verbatim in `phase8-action-ledger.json`: "One inline, tagged LINKAGE record
  with ordered positional fields."
- `CALL "value-spent-of-asset" USING a b RETURNING c` (:177-179) — CBL-25's
  documented-builtin-spelling rule (LD-C4); the spelling resolves in the base-pin
  dispatch table (transform.ml:3569, verified) and is used by 8 earlier artifacts
  (CU-035/050/124/152/153/157/159/225, grep-verified); CU-050:411-413 uses the
  identical shape down to the `WS-SPENT-QTY` name (verified by me); CALL
  RETURNING shape = FC06:48.
- `IF … IS NOT EQUAL TO 1 / REJECT BECAUSE "…" / END-IF / ACCEPT.` — FC04:52-54
  (verified: `IF WS-COUNT IS NOT EQUAL TO 1`) / CBL-13 / CBL-07 / FC03:63-67
  (verified).
- WORKING-STORAGE `01 WS-… / 05 … PIC X(28|32) VALUE SPACES` and
  `PIC S9(18) USAGE COMP-5 VALUE 0` — CBL-21/CBL-22/CBL-30(3).
- Columns and comments: all 140 comment lines are col-7 `*` with six leading
  spaces (awk-verified, zero exceptions), no tabs (awk `/\t/` scan clean),
  divisions/paragraph names in Area A col 8 (grep-verified), sentences Area B —
  CBL-02. Forbidden-form scan: the only `==` occurrences are inside banner
  comments (:24, :69, :76, :93-94, :172-173); no
  `PROGRAM-ID`/`REMARKS`/`FILE SECTION`/`TRANSACTION SECTION`/`GO TO`/
  `SCRIPT-PURPOSE`/`COPY`, no C-family operators in code, no host-language
  paths in code (CBL-12/CBL-25). Haskell names appear only inside comments —
  the campaign's banner practice.
- No minting-shell composition issue arises (voting artifact; no FC04 mint
  forms, no v3-pragma composition).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical set: verb-noun paragraph `VALIDATE-COMMITTEE-CREDENTIAL.`
(CBL-20), `CONTRACT-ID. CU-167-VOTING.` derived from the unit id (CBL-20),
`WS-` scratch naming tracing the contract's nouns (CBL-21), distinct reason
literal (CBL-07), long-form documented banner per FC05/CBL-03, `*>` inline tails
per LOCK:12 (CBL-23). Lane `w5-cu-0167-cabol` and `AUTHOR.
"W5-CU-0167-CABOL".` match the accepted campaign convention (CU-050
`w3-cu-0050-cabol`, verified in round 1 and unchanged). The round-1
documentation idiomaticity findings (F3 family) are resolved as recorded above.

### 4. Honesty (blocking) — PASS

I audited every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim against
reality:

- Probe citations pin-accurate (F1 verification above); "no credential filter"
  and "returns 0 when absent" match the pin's builder doc and lookup body.
- "no probe returns the tx input count" — verified by my own full catalogue
  enumeration at the pin.
- PHASE8 line 92 exact (F2 verification above).
- Net-relation math correct and if anything understated; the `>= 1` fail-open
  warning (LIMITATIONS uncertainty 2) is mathematically sound.
- Precedent references verified: CU-164 w1-r2 ACCEPT + variant-record
  convention; CU-084:50 / CU-113:151-152 / CU-050:212,411-413 / CU-010:166
  placeholder and CALL shapes; 8 prior `value-spent-of-asset` artifacts; CU-162
  TAG 5. "The CU-164 dead-arithmetic law" (banner :86-87) is grounded: CU-164
  w1-r1 REVIEW line 61 "(no dead COMPUTE emitted — deliberate, disclosed)" and
  w1-r2 line 144.
- "the compiler rejects a VALUE literal narrower than the PIC width, CU-084
  round-1 #151" (banner :54-55) — this is CBL-30(3)'s own rule text ("with the
  banner note that the compiler rejects a VALUE literal narrower than the PIC
  width") and CU-084's banner cites "#151 VALUE-width check"; the claim is
  style-guide-anchored, not lane-invented.
- "style guide read-first item 1, HARNESS.md baseline 2026-09-22" (banner
  :104-106) — verified: umbrella STYLE-GUIDE.md:822 "## Read first — two
  surface strata" item 1 (route rejects the locked fixture; accepted-pending-
  route per A6; never downgrade), HARNESS.md:4 "Recorded 2026-09-22 at campaign
  base 2c2700dcc".
- VERIFICATION.md's diagnostic matches my own reproduction byte-for-byte
  (class 6). No overstatement, no missing limitation, no fake verification
  data found.

Non-blocking observations (recorded so no future round churns them):
(i) LIMITATIONS line 9 cites "count-tx-inputs-at-script is credential-filtered,
transform.ml:1337" — :1337 is a genuine handling site of that probe (the
specialized call-shape match arm `| Some "count-tx-inputs-at-script",
[hash_op] ->`, verified at the pin), and the filtering is explicitly documented
at the builder :2756-2776 / registry :3573; the claim is pin-true, the anchor is
merely the weaker of the available ones. Not drift to an unrelated line; not a
finding. (ii) SOURCE.md's sibling-language "Purpose (header)" sentences remain
truncated mid-sentence (pascard :26-27, adabasic :33-34, cardalog :46-47) — a
controller assembly artifact outside this artifact's classes, re-flagged for
the controller exactly as in round 1.

### 5. License/provenance (blocking) — PASS

Artifact banner carries the complete A1 block: unit-id, corpus-row CC-0167,
source-repo, source-commit `e215326…`, source-path, source-sha256 (matches my
recomputation), license BSD-3-Clause (no GPL/AGPL issue, A8), purpose, base
commit `2c2700dcc…`, date 2026-09-29, lane `w5-cu-0167-cabol`, reviewer
`queued (a senior review is pending; you never self-accept)` — queued-plus-prose
is the correct reviewer spelling for an artifact not yet accepted at review
time (ask; CBL-30(1)). SOURCE.md mirrors the same block for cabol, complete and
accurate. DATE-WRITTEN 2026-09-29 is the authoring date; the round-2 revision
is honestly recorded where it happened (VERIFICATION.md "re-gated post
w5-r1-revise 2026-09-30") — consistent, no misstatement.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the command (`dune exec cabol -- parse <artifact>`,
executed via the `_build/install/default/bin/cabol` snapshot), exit 1,
mechanical state `parse-rejected-route-prelock (re-gated post w5-r1-revise
2026-09-30)`, and the first diagnostic line. I reproduced it myself:
`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol`
→ **exit 1**; first line `error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/
cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/
CU-167-plinth-plutarch-comparison-voting-hot-co.cabol:135:36` — byte-identical
to VERIFICATION.md:14 — plus `Error: Unknown keyword '0'` pointing at
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (:135), the precise analogue of the
LOCK fixture's own documented pre-lock rejection at 10:36 (style guide §
Surface-baseline caveat). This is the A6 evidence, not a defect.

## Findings

None blocking. The three round-1 findings are verified applied-exactly (above);
the two non-blocking observations (LIMITATIONS :1337 anchor strength; SOURCE.md
sibling truncations) are recorded for the controller and do not touch this
artifact's six classes.

## Checks run

1. `shasum -a 256`: corpus source → `ad18f089…6d0ed` (matches pin); artifact →
   `92049b25…94e0b` (matches ask); LOCK → `e04afa5e…e3c` (matches style-guide
   pin).
2. Read in full: Voting.hs (96 lines), artifact (187 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, sections/cabal.md, LOCK,
   round-1 REVIEW.md.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1; first
   diagnostic line byte-identical to VERIFICATION.md; `Unknown keyword '0'` at
   135:36 (LOCK 10:36 analogue).
4. `git show 2c2700dcc…:src/cps/transform.ml` with `grep -n` and `sed`:
   value-spent-of-asset dispatch :3569, builder :2715-2732, doc "folds over
   [txInfo.inputs] … every spent input's resolved value";
   count-tx-inputs-at-script handler :1337, builder :2756-2776 ("payment
   credential is a [ScriptCredential] matching the supplied hash"),
   registry :3573; full CALL catalogue :3540-3625 enumerated (no unfiltered
   input-count probe).
5. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml | sed -n '2216,2240p'`
   → the `vsa_*` lookup body (input fold, per-value map walk).
6. PHASE8-DESIGN-ACTIONS.html: `sed -n '88,99p;92p;31p'` → wire-fact block,
   VotingScript line 92 exact, line 31 is CSS.
7. `phase8-action-ledger.json` → LD-C3 "One inline, tagged LINKAGE record with
   ordered positional fields."
8. TAG census grep across `examples/corpus-idiomatic/cardano-2026-08-29/**/*.cabol`
   (TAG 0 ×419, TAG 1 ×96, TAG 2/3/4/5 ×1 each; CU-167 sole TAG 4);
   `CALL "value-spent-of-asset"` precedent grep (8 prior artifacts); CU-162
   `TAG 5` verified.
9. Precedent spot-reads: CU-084 `.cabol:48-52`, CU-113 `.cabol:149-153`,
   CU-050 `.cabol:210-214` and `:409-415` (identical CALL/IF/REJECT shape),
   CU-010 `.cabol:164-168`; FC04 `:50-54`, FC06 `:46-50`, FC03 `:63-67`;
   CU-164 artifact `:23-25` (variant-record convention) + w1-r1/w1-r2 dossiers
   (r2 line 3: **VERDICT: ACCEPT**; r1 line 61 / r2 line 144 dead-COMPUTE
   record).
10. STYLE-GUIDE.md:822 "Read first" item 1 and HARNESS.md:4 baseline 2026-09-22
    verified against banner :103-108.
11. Column/forbidden-form scans on all 187 lines: awk col-7 comment check
    (140/140 clean), awk tab scan (clean), Area A grep, banned-form grep (only
    in-comment `==` matches).
12. `VotingPlinth.hs` at the pinned repo: exists, sha256 `755961a8e7dd…`
    (matches the disclosure).

## What I did NOT check

- No `dune build`/`make` (prohibited by the ask); the parse used the prebuilt
  `_build/install/default/bin/cabol` exactly as instructed. I did not establish
  which commit that binary was built from — the A6 evidence is the reproduced
  diagnostic content, which matches VERIFICATION.md and the style guide's LOCK
  baseline.
- I did not execute compiled output or the probe's generated UPLC, and never
  executed corpus code (hard law).
- The compiler's "VALUE literal narrower than PIC width is rejected" behavior
  was not re-verified by execution (would need a build); the claim is
  style-guide-anchored (CBL-30(3)'s own text) and CU-084-banner-anchored
  ("#151 VALUE-width check"), which is sufficient grounding for a banner note.
- Sibling-language artifacts (pascard/adabasic/karda/cardalog) were not
  reviewed here; SOURCE.md's truncated sibling "Purpose" sentences are
  reported as a controller observation, not audited further.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, etc.) were not read or
  touched; precedent review states were taken from the reviews/ dossier
  files only.
- The empty currency-symbol edge (PIC X(28) cannot spell lovelace's empty
  policy id) is noted for completeness and not raised as a finding: the source
  parameter is a hot NFT credential (nonempty by design), deployment binding
  covers it, and the parameter trust-model change is recorded.

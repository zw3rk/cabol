# REVIEW — CU-167-plinth-plutarch-comparison-voting-hot-co × cabol (W5 round 1)

- **Verdict: REVISE** (three documentation-level corrections — two citation-drift
  findings against the declared pin and one same-wave-sibling precedent
  attribution; exact text below; the artifact's logic, surface and posture need
  no change). **a6_confirmed: true** — every locked-surface form the artifact
  uses is authority-sanctioned, and the pre-lock parse rejection is reproduced
  by me and logged in VERIFICATION.md. If the three corrections are applied in
  round 2, this artifact is ACCEPT (accepted-pending-route per plan §8 A6 /
  rubric §5).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md). Date 2026-09-29; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W5 review round 1 (campaign plan
  T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol`
  (sha256 `442cd58a7b9b9758d68a765e54655e4218dfd235fe688dc169340de24165bad3` —
  verified by me with `shasum -a 256`, matches the ask; 186 lines, read in full).
- **Corpus source of record:**
  `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Voting/Contracts/Voting.hs`
  (sha256 `ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed` —
  verified by me with `shasum -a 256`, matches the pin; read in full, 96 lines).
- Verdict formed from the artifact, the corpus source, the style authorities
  (style guide `sections/cabal.md` with rule ids CBL-01..CBL-30, LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol` sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  re-verified by me, FC00–FC07 under `examples/family/contracts/`, the Phase 8
  authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  and its action ledger) and my own runs — never from any translator
  self-report (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md were treated as controller-assembled claims, audited against
  reality, and credited as nothing else.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Source = `Voting.hs` (Plutarch `mkVotingValidator`, read in full). Every
policy-bearing element traced or recorded:

- **Purpose: voting, preserved (A9).** Source dispatches `PVotingScript _ ->
  validator; _ -> perror` (:91-95). Artifact: `* purpose: voting` (header :8)
  + `02 VOTING-INFO USAGE DATA TAG 4.` (:162) as the one purpose declaration
  (LD-C3, verified below); no `SCRIPT-PURPOSE.` emission — CBL-04's
  locked-surface rule. Every non-voting purpose rejects at the TAG 4 decode —
  same direction as the source's `perror` (:95), mechanism difference recorded
  in LIMITATIONS ("LD-C3 atomic decode").
- **The one policy gate: some spent input carries exactly one unit of
  (cs, tn)** (`panyInputHasNFT` :64-74 → `pinputHasNFT` :58-62 →
  `pvalueHasNFT` :29-32 → `pfindCSEntry` :34-44 → `pfindTNEntry` :46-56 with
  `pasInt # … #== 1` at :52). Artifact restates the per-input existential as
  the aggregate `CALL "value-spent-of-asset" … RETURNING WS-SPENT-QTY` +
  `IF WS-SPENT-QTY IS NOT EQUAL TO 1 REJECT BECAUSE "COMMITTEE NFT NOT SPENT"`
  (:177-182). I verified the probe's semantics at the base pin myself (see
  checks): it folds `txInfo.inputs` with **no** credential filter (helpers doc:
  "Unlike [sum_input_value_at_script_lookup] there's no credential filter —
  every input contributes"), walks each resolved value's map of maps via
  `PUnMapData` (mirroring the source's `pasMap`), seeds the accumulator at 0.
  The math holds: input quantities are nonnegative integers, so Σ==1 ⟺
  exactly one input carries qty 1 ⇒ the source's existential holds — the
  artifact's accept set {Σ==1} is a strict subset of the source's {∃ input
  with qty 1}; no input is accepted the source would reject (no fail-open).
  The converse corner (1+1 split across two inputs: source accepts, artifact
  rejects) is disclosed in banner :76-89 and LIMITATIONS line 9/13 — the
  CBL-28(b) fail-closed rung with the mandatory net-relation sentence.
  Crucially, `== 1` (not the transform.ml doc's own canonical `>= 1` gate) is
  the correct choice: `>= 1` would accept a lone qty-2 input that the source
  rejects (:52 demands exactly 1) — a genuine fail-open the artifact avoids.
- **The existential is genuinely unspellable on this surface** (audited, not
  credited from the self-report): I enumerated the full V3 probe catalogue at
  the base pin — no probe returns the unfiltered tx input count
  (`count-tx-inputs-at-script` is credential-filtered, verified at its
  builder/doc; `count-tx-inputs-at-address-with-lovelace-at-least` is
  address-filtered; `value-of-input-asset` takes a compile-time integer
  literal index). CBL-25 bars list-length intrinsics and recursion, so CBL-16's
  declared-bound law bars a hand walk. Gap correctly recorded, not surrogated.
- **Parameters csData/tnData (:90)** — applied-validator arguments with no
  carrier on the locked one-argument `USING` boundary (LD-C3, LOCK:45);
  datum relocation unavailable (VotingScript = Constr 4 [Voter] carries no
  datum). Spelled as CBL-30(3) disclosed placeholders `PIC X(28)/PIC X(32)
  VALUE SPACES` (:126-128) — verbatim the accepted idiom: CU-084 `.cabol:50`
  (r2-verified, named by CBL-30(3) itself), CU-113 `.cabol:151-152`,
  CU-050 `.cabol:212`, CU-010 `.cabol:166` (w4-r1 ACCEPT). Fail-closed until
  deployment binds the credential, honestly recorded (banner :43-58,
  LIMITATIONS line 10).
- **Datum/redeemer opaque** — `02 REDEEMER USAGE DATA.` (:155) with the
  source's never-inspected PData arguments (:89-90); recorded (LIMITATIONS
  line 12).
- **Variant record** — `VotingPlinth.hs` exists at the pinned repo
  (sha256 prefix `755961a8` recomputed by me, matching the disclosure); only
  the row-pinned `Voting.hs` translated. Accurate.

### 2. Surface legality (blocking) — PASS

Every form authority-sanctioned (A3/A7):

- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` + 17 `03 FILLER USAGE DATA.` slots /
  `02 REDEEMER USAGE DATA.` (:135-155) — byte-shape identical to LOCK:10-31
  (same 17 TxInfo positional slots, same indentation geometry).
- `02 VOTING-INFO USAGE DATA TAG 4.` + `03 FILLER USAGE DATA. *> voter
  (ignored)` (:162-163) — LOCK:34's tagged-group pattern with CBL-09's
  FILLER-skip rule; TAG 4 grounded in the Phase 8 wire-fact block
  (`VotingScript = Constr 4 [Voter]`, PHASE8 HTML :92, in the authoritative
  Haddock-linked enumeration :88-99). Campaign TAG census (my grep across all
  corpus `.cabol`): TAG 0 ×419, TAG 1 ×96, TAG 2/3/4/5 ×1 each — CU-167 is
  the first voting linkage, exactly as LIMITATIONS uncertainty (1) discloses;
  the non-spending TAG family's only other members are same-wave siblings
  (CU-162 TAG 5, CU-166 TAG 2/3), so the authority (not precedent) carries it
  — sufficient, since LOCK establishes the tagged-group form and Phase 8
  fixes the tag number.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:165) — LOCK:45; LD-C3 verified
  verbatim in `phase8-action-ledger.json`: "One inline, tagged LINKAGE record
  with ordered positional fields."
- `CALL "value-spent-of-asset" USING a b RETURNING c` (:177-179) — CBL-25's
  documented-builtin-spelling rule (LD-C4); the spelling resolves in the base-
  pin dispatch table (`transform.ml:3569`) and is used by 8 earlier artifacts
  (CU-035/050/124/152/153/157/159/225); CU-050:411-413 uses the identical
  shape down to the `WS-SPENT-QTY` name; CALL RETURNING shape = FC06:48.
- `IF … IS NOT EQUAL TO 1 / REJECT BECAUSE "…" / END-IF / ACCEPT.` —
  FC04:52 / CBL-13 / CBL-07 / FC03:63-67.
- WORKING-STORAGE `01 WS-… / 05 … PIC X(28|32) VALUE SPACES` and
  `PIC S9(18) USAGE COMP-5 VALUE 0` — CBL-21/CBL-22 (FC03:25-27, FC03:45),
  placeholder idiom CBL-30(3).
- Columns and comments: all banner lines are col-7 `*` comments (awk-verified,
  zero exceptions), no tabs, divisions in Area A, sentences Area B — CBL-02.
  Forbidden-form scan clean: no `PROGRAM-ID`/`REMARKS`/`FILE SECTION`/
  `TRANSACTION SECTION`/`GO TO`/`SCRIPT-PURPOSE`/`COPY`, no C-family
  operators, no host-language paths in code (CBL-12/CBL-25). Haskell names
  (`panyInputHasNFT` etc.) appear only inside comments, the campaign's banner
  practice.
- No minting-shell composition issue arises (voting artifact; no FC04 mint
  forms, no v3-pragma composition).

### 3. Idiomaticity (quality) — PASS on the code; documentation findings below

Reads like the canonical set: verb-noun paragraph `VALIDATE-COMMITTEE-CREDENTIAL.`
(CBL-20), `WS-` scratch naming tracing the contract's nouns (CBL-21), distinct
reason literal (CBL-07), long-form banner per FC05/CBL-03, `*>` inline tails
per LOCK:12 (CBL-23). CONTRACT-ID `CU-167-VOTING` derived from the unit id
(CBL-20); lane `w5-cu-0167-cabol` and `AUTHOR. "W5-CU-0167-CABOL".` match the
accepted campaign convention (CU-050 `w3-cu-0050-cabol`, CU-159
`w5-cu-0159-cabol`). Findings F1/F3 below are documentation idiomaticity.

### 4. Honesty (blocking) — no fabrication; two citation-drift findings (F1/F2)

I audited every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim.
Overstatement: none — the net-relation math is correct and if anything
understated. Missing limitations: none found. Fake verification data: none —
the VERIFICATION.md diagnostic matches my own reproduction byte-for-byte.
F1/F2 are wrong line references for true, pin-verifiable facts (the W4 CU-103
F2 family: "citation drift against the declared pin") — graded
documentation-level REVISE corrections, not the fabrication/overstatement that
mandates REJECT, consistent with the w4-r1 calibration.

### 5. License/provenance (blocking) — PASS

Artifact banner carries the complete A1 block: unit-id, corpus-row CC-0167,
source-repo, source-commit `e215326…`, source-path, source-sha256 (matches my
recomputation), license BSD-3-Clause (no GPL/AGPL issue, A8), purpose,
base-commit `2c2700dcc…`, date 2026-09-29, lane, reviewer `queued` — correct
for a first-round artifact (ask: queued-plus-reviewer only after an earlier
round). SOURCE.md mirrors the same block; its cabol section is complete and
accurate. (Non-blocking observation: SOURCE.md's sibling-language sections
carry truncated "Purpose (header)" sentences — pascard :26-27, adabasic
:33-34, cardalog :46-47 — a controller assembly artifact outside this
artifact's classes; flagged for the controller.)

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command (`_build/install/default/bin/cabol parse`),
exit 1, mechanical state `parse-rejected-route-prelock`, and the first
diagnostic line. I reproduced it myself (exact run below): exit 1,
`error: [CABOL-SYNTAX-ERROR] …CU-167…cabol:135:36` then
`Error: Unknown keyword '0'` pointing at
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — byte-identical to
VERIFICATION.md's record, and the precise analogue of the LOCK fixture's own
pre-lock rejection at `10:36` (style guide §Surface-baseline caveat). This is
the A6 evidence, not a defect.

## Findings (exact corrections for the round-2 lane)

**F1 — citation drift against the declared pin (documentation; banner :70-72,
also LIMITATIONS line 9's sibling framing).** The banner grounds the probe:
"src/cps/transform.ml dispatch table at the base pin, entry 3612; builder
2758-2776; lookup transform_v3_helpers.ml 2216-2240". Verified at base
`2c2700dcc`: the dispatch entry is **transform.ml:3569** and the
`value_spent_of_asset` builder is **2715-2732**; pin line **3612** is
`("choose-data", choose_data_call);` and pin **2758-2776** is
`count_tx_inputs_at_script`'s builder. 3612/2758-2776 are the **current
working tree's** numbers (src/cps/transform.ml:3612 dispatch entry, :2758
builder doc — verified by grep today). The lookup citation
(transform_v3_helpers.ml:2216-2240) **is** pin-accurate (the `vsa_*` lookup,
verified). **Correction:** cite the pin's ranges (transform.ml:3569 dispatch,
2715-2732 builder) or mark the numbers as current-working-tree numbering.
(The probe's existence and semantics are identical at both pins — I verified
the semantics at the pin — so no policy consequence.)

**F2 — citation drift, Phase 8 line (documentation; LIMITATIONS.md cabol §,
uncertainties item 1, line 16).** "PHASE8-DESIGN-ACTIONS.html, extracted
line 31: VotingScript = Constr 4 [Voter]" — the wire fact lives at **HTML
line 92**, inside the wire-fact block (lines 88-99, Haddock-linked); line 31
of the HTML is CSS, and a tag-stripped text extraction also lands it at line
92. **Correction:** cite PHASE8 line 92 (or the block at lines 88-99).

**F3 — precedent attributed to a same-wave sibling (documentation/idiomaticity;
banner :27-31 and :36-38).** "the CU-162/CU-164 convention" and "the CU-162
ignored-field convention" rest convention citations on CU-162, a W5
same-round sibling (its dossier is in this same w5-r1 round) — outside the
precedent set (pilot + accepted W1–W4). The substance stands independently:
the variant-record convention on accepted CU-164 (w1-r1/r2 dossiers, same
repo, vesting-spend) and the ignored-field carrying on CBL-09/LOCK's FILLER
rule. **Correction:** lead with CU-164 / CBL-09 (LOCK), keeping CU-162 only
as explicitly-marked same-repo context. (w4-r1 CU-103 F3 family.)

**Resolved non-findings (recorded so the round-2 lane does not "fix" them):**
(a) The `== 1` aggregate gate is correct and must NOT be relaxed to the
transform.ml doc's canonical `>= 1` — that would fail open on a lone qty-2
input the source rejects (:52). (b) The `queued` reviewer token is correct
for round 1. (c) The `Unknown keyword '0'` parse rejection at 135:36 is the
expected A6 pre-lock rejection — do not weaken the TAG forms to parse clean.
(d) The 17-slot FILLER TxInfo layout with all fields opaque is correct: the
source reads no TxInfo field except inputs (:82) and the probe walks inputs
from the preamble binding; do not type unused fields.

## Checks run

1. `shasum -a 256` corpus source `Voting.hs` → `ad18f089…6d0ed` (matches pin);
   artifact → `442cd58a…5bad3` (matches ask); LOCK → `e04afa5e…e3c` (matches
   style-guide pin).
2. Read in full: Voting.hs (96 lines), artifact (186 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md.
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.cabol`
   → **exit 1**; first line `error: [CABOL-SYNTAX-ERROR] …/CU-167-…-hot-co.cabol:135:36`
   (identical to VERIFICATION.md's record), plus `Error: Unknown keyword '0'`
   at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — LOCK:10:36 analogue.
4. `git show 2c2700dcc…:src/cps/transform.ml` — `grep -n` probe names
   (dispatch entry :3569; builder :2715-2732; count-tx-inputs-at-script
   dispatch :1337, builder :2756-2776, doc "counting entries whose payment
   credential is a ScriptCredential matching the supplied hash" =
   credential-filtered); `sed -n '3569p;3612p'` → value-spent-of-asset /
   choose-data. Full V3 probe catalogue sed'd (no unfiltered input-count
   probe; `value-of-input-asset` requires an integer-literal index).
5. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` sed 2185-2300 —
   `value_spent_of_asset_lookup`: doc "no credential filter — every input
   contributes. Returns 0 when the asset is absent"; folds inputs via
   `PUnListData`, `PUnMapData` per resolved value, accumulator
   `mk_value (VInt 0)`; canonical-use note "gate on [result >= 1]".
6. `grep -n` working-tree `src/cps/transform.ml` → value-spent-of-asset at
   :2758 (doc) and :3612 (dispatch) — establishing F1's drift.
7. PHASE8-DESIGN-ACTIONS.html grep/sed — wire-fact block :88-99:
   `ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]`,
   `VotingScript = Constr 4 [Voter]` (:92), `ProposingScript = Constr 5 …`,
   Just/Nothing; `phase8-action-ledger.json` LD-C3 text verified.
8. TAG census grep across `examples/corpus-idiomatic/cardano-2026-08-29/**/*.cabol`
   (counts above); `CALL "value-spent-of-asset"` precedent grep (8 prior
   artifacts; CU-050:411-413 identical shape).
9. Precedent spot-reads: CU-084:50, CU-113:151-152, CU-050:212 + :411-413,
   CU-010:166 (w4-r1 verdict ACCEPT), CU-164 unit identity
   (plinth-plutarch-comparison vesting-spend, w1-r1/r2 dossiers), CU-162
   dossier present in this same w5-r1 round.
10. Column/forbidden-form scans: awk over all 186 lines (banner col-7 `*`
    only; Area A/B discipline matches LOCK; no tabs) + grep for banned forms
    (clean in code lines).
11. `VotingPlinth.hs` at the pinned repo: exists, sha256 prefix `755961a8`.
12. `git cat-file -t 2c2700dcc…` → commit (base pin present; one earlier
    compound-command hiccup re-run directly).

## What I did NOT check

- No `dune build`/`make` (prohibited by the ask); the parse used the
  prebuilt `_build/install/default/bin/cabol` exactly as instructed. I did
  not establish which commit that binary was built from — the A6 evidence is
  the reproduced diagnostic content, which matches VERIFICATION.md and the
  style guide's LOCK baseline.
- I did not execute compiled output or the probe's generated UPLC, and never
  executed corpus code (hard law).
- The compiler's "VALUE literal narrower than PIC width is rejected" behavior
  (CU-084 round-1 #151 lore) was not re-verified (would need a build); the
  placeholder spelling is precedent-locked by CBL-30(3)/CU-084 r2 regardless.
- Sibling-language artifacts (pascard/adabasic/karda/cardalog) were not
  reviewed here; SOURCE.md's truncated sibling "Purpose" sentences are
  reported above as a controller observation, not audited further.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, etc.) were not read or
  touched; precedent review states were taken from the reviews/ dossier
  directory listing only.
- The empty currency-symbol edge (PIC X(28) cannot spell lovelace's empty
  policy id) is noted for completeness and not raised as a finding: the
  source parameter is a hot NFT credential (nonempty by design), deployment
  binding covers it, and the parameter trust-model change is recorded.

# VERDICT: ACCEPT — CU-164-plinth-plutarch-comparison-vesting-spend × pascard (W1 round 2, FINAL re-review)

- reviewer: **GLM-5.3-Flash** (Z.AI individual coding plan, the session model), fresh context —
  interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is
  exhausted (resets 2026-10-04); never misstate this provenance
- date: 2026-09-22 (review date pinned by the dispatch ask; host clock reads 2026-09-24 +0900 at
  session time)
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (`corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`, re-read this
  session)
- repo HEAD at review time: fccd5ef18fd99835c4a56497da0551b9ca217d13 ("corpus-idiomatic: W1
  revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run",
  2026-09-23T22:47:35+09:00), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.pascard`
  sha256 `cc4a2bf515dd6528ea448a055a2b097096b0df9b9166f1bfed2bd5bc14433c95` — verified this
  session by `shasum -a 256` on disk (= the ask = coverage.jsonl row `artifact_sha256`);
  `git status --porcelain` on the unit directory is empty (disk = HEAD)
- round-1 dossier: `reviews/w1-r1/CU-164-plinth-plutarch-comparison-vesting-spend-pascard/REVIEW.md`
  (verdict REVISE, F-1..F-3 blocking + F-4/F-5 minor); its pre-revision pinned bytes
  `a3ddaf5f01eba100b53561c1ccddce160520cb9283bbc07f926b7b74c9f3fe1c` re-derived this session via
  `git show 6697c680e:<artifact> | shasum -a 256` — exact match
- **supersession note (provenance honesty):** this dossier path previously held a completed
  round-2 ACCEPT authored by qwen3.8-max (file sha256
  `2d1b88cd5d3e34575462b01c8435ceaf2ebe606ead1b50bb751a326244937b2a`, written 2026-09-24 01:21
  +0900, before the quota stop). The controller dispatched this GLM-5.3-Flash re-review to the
  same dossier; the present file replaces it. My verdict was formed independently from the
  artifact, the pinned source, the rubric, and the style authorities; the outgoing text was
  consulted only for wave-consistency questions (reviewer-token precedent), and **no factual
  claim in this dossier rests on it** — every check below was executed by me this session.
- a6_confirmed: **true** (every form authority-sanctioned; the route *accepts* — exit 0
  reproduced — so there is no parse failure to log; §5)
- recordable state on this ACCEPT: plain **`accepted`**, NOT `accepted-pending-route` — the parse
  gate passes mechanically (pilot-t17 F-4 precedent, as round 1 also ruled)
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory. No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md), no src/, test/, Makefile, examples/,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, no locked-surface migration dossier
  touched. git read-only; no `dune build`/`make`; no corpus code executed; corpus root read-only;
  artifact and companions unmodified.
- bias control: the translator's self-report was not requested or reconstructed. SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims and audited
  against the pinned source, the ledgers, and my own runs; none was credited as proof.

## 0. Why ACCEPT

This is the final revise round (≤2-rounds law, rubric §4). All round-1 artifact-scope corrections
are applied **exactly as prescribed** — verified by byte diff of the revised artifact against the
round-1 pinned bytes (§1): F-1, F-2, F-3 (blocking) and F-4 (minor) each match their prescribed
replacement verbatim, and the diff contains no fourth hunk beyond them. The two items round 1
assigned to the **controller**, not the revise lane (F-2's SOURCE.md :38 side; F-5's
date-convention ruling, whose fix was explicitly conditional on a wave-wide ruling that does not
exist in the repo), remain open as controller-owned reconciliation items (§7) and are not
artifact-scope defects under the rubric. All six classes pass on my own independent re-audit
(§2–§6): the fidelity table re-derived from the full 252-line source, every surface form
re-checked against the registers on disk, the parse gate re-run by me, every testable companion
claim audited, every hash recomputed. No fabrication, no concealed gap, no invented syntax.
REJECT grounds are absent; no finding remains that a last-round exact correction could address at
artifact scope.

## 1. Round-1 corrections — verified against the pinned bytes

Method: `git show 6697c680e:<artifact> | shasum -a 256` → `a3ddaf5f01eb…` = the round-1 dossier's
pin (w1-r1 REVIEW.md:9); disk/HEAD = `cc4a2bf515dd…` = ask = coverage.jsonl. The diff
`git diff 6697c680e HEAD -- <artifact>` contains **exactly four hunks**, each matching one
prescribed correction and nothing else; the program body (:75-88) is untouched:

| Round-1 finding | Prescribed correction (w1-r1 REVIEW.md §2/§2a) | Revised bytes | Applied |
|---|---|---|---|
| **F-1** (blocking) — net-acceptance sentence mislabeled the one-tick subclass fail-closed | replace with "fail-closed on the non-positive-release and infinite-bound subclasses above, fail-open on the one-tick subclass" | `.pascard:58-60` reads exactly that | **EXACT** ✓ |
| **F-2** (blocking) — header called the pinned half Plinth; Plinth twin unrecorded | replace with "the Plutarch mkVestingValidator half of the comparison (the Plinth twin src/Vesting/Contracts/VestingPlinth.hs is a recorded variant, not translated)" | `.pascard:3-6` reads exactly that (line-wrapped; parens balanced — the twin parenthesis closes at :6 `translated))` together with the repo-path parenthesis opened at :2) | **EXACT** ✓ (artifact side; SOURCE.md side → §7 R-1) |
| **F-3** (blocking) — lane id CC-row-based, ≠ coverage.jsonl (PAS-21.2) | `.pascard` lane → `w1-cu-164-pascard` | `:72` `lane: w1-cu-164-pascard` = coverage.jsonl row `"lane": "w1-cu-164-pascard"` verbatim | **EXACT** ✓ |
| **F-4** (minor) — strict-guard derivation omitted the overfunded proviso | qualify ("for non-negative released") **or** enumerate the subclass | `:22-25` uses the qualification option: "the source's own arithmetic consequence that, for non-negative released, a positive release needs vested > 0, hence raw elapsed = t - startTimestamp > 0" | **EXACT** ✓ |
| **F-5** (minor, controller-owned) — header `date: 2026-09-22` vs controller records 2026-09-23 | "if the controller records govern, set … 2026-09-23" — conditional on a wave-wide ruling | `:71` unchanged (`date: 2026-09-22`) | **OPEN — controller item** (§7 R-2); the conditional ruling does not exist in the repo, so no unconditional exact correction was available to apply |

Semantic re-verification of the corrected sentences (beyond the byte diff):

- **F-1 direction is right.** The source reads the RAW validity lower bound with the closure
  flag discarded (`PLowerBound ext _`, Vesting.hs:126; `PFinite t -> t`, :128) and computes at
  raw t = startTimestamp: `plinearVesting` gives vested = 0 there (:146-152 — not < start, not >
  start+duration, so `pdiv (total*0) duration` = 0), so releaseAmount = −released (:214-220) and
  the declaredAmount == releaseAmount conjunct (:241-242) admits only non-positive declared
  amounts when released ≥ 0. The surface guard at an open bound n = startTimestamp exposes the
  effective bound n+1 (PAS-16 ground, `sections/pascard.md:404-408`; the artifact header :31-35
  records exactly this), so `StartsAfter(startTimestamp)` passes at that tick — the artifact's
  accept-set is a superset of the source's there → **fail-open**, exactly as the corrected
  enumeration (:58-60), the header's subclass disclosure (:31-35), and LIMITATIONS.md :79 record.
- **F-4 qualification is right.** released = totalAmount − contractAmount (Vesting.hs:213); with
  an overfunded own input (contractAmount > totalAmount) released < 0 and releaseAmount =
  vested − released > 0 is possible at t ≤ startTimestamp (:214-220) — a source-acceptable
  positive pre-start settlement the guard rejects. The qualified derivation now states precisely
  the precondition (released ≥ 0) under which positive release ⇒ vested > 0 ⇒ t > startTimestamp
  holds; the residual over-rejection stays inside the already-recorded fail-closed direction, so
  the headline "neither weaker nor stronger" (:55-56) stands.
- **F-2 identification is right.** The pinned Vesting.hs is the Plutarch implementation:
  `import Plutarch.LedgerApi.V3 / Plutarch.Prelude / Plutarch.Unsafe (punsafeCoerce)`
  (Vesting.hs:15-17), exports `mkVestingValidator` (:11-13), Plutarch term syntax throughout
  (`plam`/`pmatch`/`pif`/`#==`, e.g. :159-168, :198, :239-247). The twin
  `src/Vesting/Contracts/VestingPlinth.hs` in the same pinned snapshot is the Plinth
  implementation: `{-# OPTIONS_GHC -fplugin Plinth.Plugin #-}` (:6), `import Plinth.Plugin`
  (:16), `import PlutusTx qualified` (:22), exports `plinthVestingScript` (:12-14); sha256
  `04bbf5228ac9…` recomputed this session. The W1 selection mandate "pick the Plutarch main
  source, record the Plinth twin as variant" (`waves/W1-selection.md:67`, row 12) is now
  discharged by the header itself.
- **F-3 value is right.** Header and coverage.jsonl now agree (PAS-21.2,
  `sections/pascard.md:522-525`).

Companion-file changes in the same revise commit (context, audited via
`git diff 6697c680e HEAD -- <unit dir>`): LIMITATIONS.md gained the cardalog LD-D3 entry (:48)
and cardalog/karda twin-variant records (:51, :68); the pascard section (:70-86) is unchanged —
it was already correct per round 1. VERIFICATION.md was regenerated (§5). SOURCE.md was NOT
touched by the revise commit (empty diff) — hence §7 R-1.

## 2. Scores by rubric class (round 2)

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **PASS** | full independent re-audit against the 252-line source, read IN FULL this session (§3): every policy leg rendered-or-recorded; purpose preserved (PSpendingScript :169 → `purpose spending`); corrected enumeration and qualified derivation re-verified semantically (§1); no policy-bearing literal exists in the source (fully datum-driven) and none was invented |
| 2 Surface legality (blocking) | **PASS** | PAS-17 shell 2 exact; every form route-register sanctioned by the FC01/FC06/FC07 exemplars read this session (§4); no invented syntax; no cross-language leakage; no locked-register-only forms mixed in; parse exit 0 reproduced (§5) |
| 3 Idiomaticity (quality) | **PASS** | identical clause arrangement to the pilot-ACCEPTED CU-041 pascard (read side-by-side this session: shell 2, two `require` guards, bare `accept`); PAS-14 naming throughout; no class-3 finding |
| 4 Honesty (blocking) | **PASS** | VERIFICATION.md pascard section reproduced byte-identically by my own run (§5); the post-revision regeneration is genuine (cabol diagnostic 99:36 → 103:36 tracks the revised sibling — verified at both commits); all hashes recomputed and matching; LIMITATIONS pascard :72-84 audited claim-by-claim — every claim true with correct direction labels; no fabricated or concealed evidence. The one residual record error (SOURCE.md :38, karda section) is controller-owned per round 1's own prescription and sits outside the pascard artifact and its pascard section (§7 R-1) |
| 5 License/provenance (blocking) | **PASS** (two controller-owned residuals recorded, §7) | BSD-3-Clause re-verified at the pin (cabal :5); A1 header block complete and every functional field verified against the ledgers; lane matches coverage.jsonl; `reviewer: queued` is the correct pre-ACCEPT state per PAS-21.1 (§6); date field disputed wave-wide (R-2) with round-1's fix explicitly conditional |
| 6 Parse evidence (blocking) | **PASS** | VERIFICATION.md pascard section records command/exit 0/`parsed-clean`/diagnostic; I reproduced exit 0 with byte-identical output (§5); coverage.jsonl agrees |

## 3. Fidelity audit — source policy legs vs artifact/record (re-derived this session)

Source read in full (252 lines, sha256 `ed3a77b0…` recomputed = ask = SOURCE.md :9 = header :67
= units.jsonl :148). Datum/redeemer shapes from sibling `src/Vesting/Types/VestingState.hs`
(sha256 `9d1a79aa…` recomputed; sibling outside the row-pinned hash — as LIMITATIONS.md :86 and
the cabol section :32 already record): `VestingDatum {vdBeneficiary, vdStartTimestamp,
vdDuration, vdAmount}` (:24-34, PVestingDatum :51-59), redeemer `data VestingRedeemer = Release
Integer` single constructor (:40-45, PRelease :70).

| Source leg (Vesting.hs) | Disposition in artifact | Record |
|---|---|---|
| beneficiary must sign (:197-199; `pmustBeSignedBy` :115-121, else `perror` :249) | **rendered** `.pascard:85` `require Context.Tx.SignedBy(Datum.beneficiary);` | header :21-22 |
| PSpendingScript narrowing + PDJust datum (:168-177); PDNothing → `perror` (:250); non-Spending → `perror` (:251) | surface `purpose spending` (:77) + implicit `Datum` binding; boundary legs rejected at that binding | header :50-53 |
| redeemer `Release Integer` payload declaredAmount (:209-210; VestingState.hs:42) | inexpressible (no constructor-payload binding, no integer redeemer predicate — PAS-13 DON'T); accepted unconstrained; single constructor → no wire position to protect (PAS-18 n/a) | header :36-40; LIMITATIONS :73 |
| txEarliestTime = raw Finite lower bound, non-finite → 0 (:123-129, :211; closure flag discarded :126) | **deviation, recorded with directions**: derived strict guard `StartsAfter(Datum.startTimestamp)` (:86); derivation qualified "for non-negative released" (:22-25); fail-closed subclasses (non-positive-release at/before start :28-31; infinite bound at t=0) :28-31; one-tick fail-open subclass :31-35; all three correctly enumerated in the net-relation sentence :58-60 | header :8-9, 26-35; LIMITATIONS :77-79 |
| linearVesting clamp/div schedule (:143-153: 0 below start; total above start+duration; `pdiv (total*(t−start)) duration` between) | inexpressible — arithmetic (gap register 11, PAS-15(11)); the header's prose description of the schedule matches the source exactly | header :12-16, 41-42; LIMITATIONS :72 |
| released = totalAmount − contractAmount; releaseAmount = vested − released (:213-220; `pfindOwnInput` :36-44; `pgetLovelaceAmount` :52-64) | inexpressible — own-input lookup + Value access (gaps 6/12) | header :45; LIMITATIONS :74 |
| declaredAmount == releaseAmount (:241-242) | inexpressible (needs arithmetic + redeemer payload) | header :41-42; LIMITATIONS :72-73 |
| beneAdaOut == declaredAmount + beneAdaIn − fee (:243-246; folds :67-99; fee :212; PubKeyCredential-only refinement :46-50) | inexpressible — collection scans/Value/fee; header's "net ADA … must equal declaredAmount - fee" (:16-18) re-spelling is algebraically identical to the source equation | header :16-18, 43-45; LIMITATIONS :75, :80 (refinement) |
| checkContractOutput: declared==contractAmount shortcut, else exactly one output at own address with datum equality (:223-238; helpers :28-30, :101-113, :131-137) | inexpressible — own-address refs, output scans, output-datum reads, record equality | header :19-21, 46-47; LIMITATIONS :76 |
| datum field names/order [beneficiary, startTimestamp, duration, amount] (:178-188; VestingState.hs:26-31, :51-59) | **rendered** `.pascard:78-83` — lowercase source names, Constr order preserved; POSIX times as `Integer` (no PosixTime, PAS-15(10)) | header :47-50; LIMITATIONS :82 |
| punsafeCoerce casts (:128, :136, :174, :177), phoistAcyclic/pfix plumbing, comparison harness | host machinery, not translated (A7) | header :53-55; LIMITATIONS :83 |
| purpose (PSpendingScript, :169) | preserved — `purpose spending` (:77), header `purpose: spending` (:69); **never swapped** | header :69 |
| cross-reference: "Unlike the pebble linear-vesting sibling this source has no amount > 0 assert and maps a non-finite lower bound to t = 0 instead of rejecting" (:26-28) | **verified accurate**: full read shows no amount>0 assert anywhere (final check is the 3-conjunct pcheck :239-247) and `_ -> 0` on non-finite (:127-129); CU-211's current header states the pebble Finite-destructure rejection and the unguarded `amount > 0` assert (`CU-211-….pascard:6-19`) | — |

No policy-bearing literal exists in the source; none invented in the artifact. Every leg is
rendered or recorded — no silent simplification. Net-acceptance sentence present per PAS-19 with
the now-correct enumeration (:58-60) and the documented fail-open amount/balance/continuation
legs; LIMITATIONS :81 states the same relation consistently ("fail-closed on the two subclasses
above" = :77 non-finite + :78 non-positive-release, with the one-tick subclass separately
fail-open at :79).

## 4. Surface legality and idiomaticity (re-verified from the registers on disk)

Register: route register throughout, one register only. **PAS-17 shell 2 exact** — `program N;` /
`params Context` / `purpose spending` / `type … record … end;` / `begin … end.`, no era clause
(`.pascard:75-88`), matching PAS-17 shell 2's DO set (`sections/pascard.md:442-446`) and the
pilot-ACCEPTED CU-041 pascard, which I read side-by-side this session (CU-041 `:40-57`:
identical clause order and guard idiom).

| Form (artifact line) | Sanction (verified on disk this session) |
|---|---|
| `(** … *)` provenance header with A1 fields (:1-73) | PAS-02 (`sections/pascard.md:62-81`); FC06 `port.pascard:1-4` shape |
| `program PlinthPlutarchComparisonVestingSpend;` (:75) | PAS-01; PAS-14 (PascalCase from unit slug) |
| `params Context` (:76) | FC01 `claim.pascard:2` (read: `program FamilyVestingClaim;` / `params Context`); PAS-17 shell 2 |
| `purpose spending` (:77) | PAS-03; FC07 `port.pascard:3` (read: `purpose spending`) |
| `type VestingDatum record … end;` lowercase fields, `PaymentKeyHash`/`Integer` only (:78-83) | PAS-04 — FC01 `claim.pascard:3-6` verbatim shape (read); PAS-15(10) respected |
| `require Context.Tx.SignedBy(Datum.beneficiary);` (:85) | PAS-05 route / PAS-08 — FC01 `claim.pascard:8` verbatim (read) |
| `require Context.Validity.StartsAfter(Datum.startTimestamp);` (:86) | PAS-10 strict route form — FC06 `port.pascard:23` verbatim shape (read: `require Context.Validity.StartsAfter(Datum.deadline);`) |
| `accept` bare, no semicolon; `end.` (:87-88) | PAS-07 — FC01 `claim.pascard:9-11` (read) |

No locked-register forms (`uses` / `plutus v3;` / typed params / parenthesized `require(…)` —
the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, read in full this
session, contributes none of its forms to the artifact), no invented syntax, no foreign-language
leakage, no PAS-15 items (no reject/if/loops/arithmetic/PosixTime/Value ops — all recorded as
gaps by number instead), no dossier-only forms. PAS-16 pins per-helper and this source has **no
time-fence helper** (raw Plutarch arithmetic via `pgetEarliestTime`), so the strict spelling
rests on the documented derivation (header :22-35) — PAS-10's "preserve the source's strictness …
record in provenance when the distinction matters" is satisfied; the derivation's residual
imprecision is bounded by the qualified F-4 statement and the enumerated subclasses. PAS-18 not
triggered (single-constructor redeemer — nothing declared, nothing dropped, no wire position to
protect). PAS-19 rung (a) taken and recorded with the net relation (header :55-60; LIMITATIONS
:81); the posture divergence from the four fail-closed siblings stays a controller
reconciliation item (§7 R-3, round-1 O-1 carry-over). Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html`, digested in campaign.lock.json — digest recomputed, matches)
attests the locked-register cognates `SignedBy(ctx.TxInfo, …)` and
`StartsAtOrAfter(ctx.TxInfo.Validity, …)`; the artifact correctly uses the route-register
spellings sanctioned by FC01/FC06 per the style guide's two-register doctrine. Idiomaticity:
identical to the accepted CU-041/FC01 exemplar — no class-3 finding.

## 5. Parse evidence (A5/A6) — reproduced this session

My run, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the ask names:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.pascard
name: PlinthPlutarchComparisonVestingSpend
params: [Context]
body: [require; require; accept]
EXIT=0
```

Byte-identical to VERIFICATION.md's pascard section (:39-42: command `dune exec pascard -- parse
<artifact>` executed via `_build/install/default/bin/pascard`, exit 0, mechanical state
`parsed-clean`, diagnostic "name: PlinthPlutarchComparisonVestingSpend | params: [Context] |
body: [require; require; accept]") and to coverage.jsonl (`parse_exit: 0`, `parse_state:
"parsed-clean"`, first diagnostic line `name: PlinthPlutarchComparisonVestingSpend`,
`artifact_sha256` = disk hash). The regeneration is demonstrably post-revision: VERIFICATION.md's
date line changed to "2026-09-23 (regenerated after W1 revise round 1)" and its cabol section's
diagnostic moved 99:36 → 103:36; at HEAD the cabol artifact's `01 SCRIPT-CONTEXT` line is at
:103, while at 6697c680e it was at :99 (both verified by `git show <commit>:<cabol> | sed -n`).
The pascard section needed no change (the program body was untouched) and indeed records the
same output I reproduce. No build was run (prohibited); the `_build` binary's byte-identical
agreement with the recorded post-revision gate is the staleness evidence available without one.

**A6 determination: a6_confirmed = true.** (a) Every form the artifact uses is
authority-sanctioned (§4 table — FC01/FC06/FC07 route register + PAS-17 shell 2 + accepted pilot
CU-041; the Phase 8 cognates are the locked-register spellings, correctly NOT used). (b) There is
**no parse failure to reproduce** — the route accepts (exit 0, reproduced above) and the clean
parse is logged in VERIFICATION.md. Consequence per pilot-t17 F-4: the recordable state on this
ACCEPT is plain **`accepted`**, never `accepted-pending-route`.

## 6. License / provenance (A1/A8)

Header A1 fields (`.pascard:62-73`), each verified this session:

- unit-id `CU-164-plinth-plutarch-comparison-vesting-spend` ✓ (= units.jsonl :148)
- corpus-row `CC-0164` ✓ (= units.jsonl `contract_id`)
- source-repo `seungheonoh/plinth-plutarch-comparison` ✓; source-commit
  `e21532661107f5d4feb380f9b1dcdf3ddb3b023f` ✓; source-path `src/Vesting/Contracts/Vesting.hs` ✓
  (= ask, SOURCE.md :6-8, units.jsonl `source`)
- source-sha256 `ed3a77b01cdc…` ✓ (recomputed = ask/SOURCE.md/units.jsonl)
- license `BSD-3-Clause` ✓ — `plinth-plutarch-paper-code.cabal:5: license: BSD-3-Clause`
  re-verified in the pinned snapshot; no LICENSE text file at the snapshot root (`find
  -maxdepth 1 -iname 'LICENSE*'` → none), a deferral the staging row records; promotion to W1 by
  explicit recorded user decision (units.jsonl :148 `reason`: "PROMOTED 2026-09-23: explicit user
  license decision (directive 'all')"; campaign.lock.json `user_decisions` `license-rulings`);
  not GPL/AGPL → A8 clean
- purpose `spending` ✓ (source PSpendingScript :169)
- base-commit `2c2700dcc4…` ✓ (= campaign.lock.json `campaign_base_commit`)
- date `2026-09-22` — present; wave-wide convention dispute, controller-owned (§7 R-2)
- lane `w1-cu-164-pascard` ✓ (= coverage.jsonl :165, PAS-21.2)
- `reviewer: queued` (:73) — **correct at this lifecycle point.** PAS-21.1
  (`sections/pascard.md:519-521`): the field "is written `queued` by lanes and filled ONLY by the
  controller, per A11/A12, after ACCEPT … never self-fill". This artifact has no ACCEPT yet
  (round 1 = REVISE; this round-2 verdict is being conferred now), so `queued` is the only lawful
  header value; requiring the revise lane to write a reviewer id would force the self-fill the
  same rule forbids. The ask's "queued-plus-reviewer-id on artifacts already through an earlier
  review round" phrasing resolves as the post-ACCEPT controller fill at integration: the one
  filled header in the corpus (CU-041 smoke **cabol** artifact) shows that state arriving at
  acceptance, and my census of all 34 corpus pascard headers this session found every one —
  including pilot-ACCEPTED cells and all revise-round-1 cells — still carrying bare `queued`
  (25 `queued *)`, 8 with the "never self-accept" parenthetical, 1 plain). The round-1 reviewer
  identity is durably recorded where it belongs: review-log.jsonl :195 (`reviewer_model:
  qwen-alibaba-model-studio-intl/qwen3.8-max`) and the coverage row's `review`/`revision` fields.
  The controller fills the header token when it records this ACCEPT; other w1-r2 dossiers rule
  identically.

## 7. Residual findings — controller-owned, non-blocking for this artifact

**R-1 (carry-over of round-1 F-2's controller side): SOURCE.md :38 still misidentifies the pinned
half as Plinth.** "Purpose (source): spending — the pinned source is the Plinth
mkVestingValidator under PSpendingScript (Vesting.hs:169)" (karda section). Reality: Plutarch
(§1 F-2 evidence). Round 1 assigned this to the controller ("Controller: also correct SOURCE.md
:38 … outside this artifact's revise lane"); the revise commit did not touch SOURCE.md (empty
diff verified). Exact correction for the controller: in SOURCE.md :38 replace "the Plinth
mkVestingValidator" with "the Plutarch mkVestingValidator". The pascard section of SOURCE.md
(:41-45) is clean and every functional provenance field (:3-12) is correct — this residual does
not infect the pascard artifact's class-4/5 scores.

**R-2 (carry-over of round-1 F-5): translation-date convention unreconciled wave-wide.** Header
`date: 2026-09-22` (:71) vs SOURCE.md :12 / VERIFICATION.md :3 / coverage.jsonl `date`
`2026-09-23`. My census this session: 33 of 34 pascard headers read `2026-09-22`, one
(CU-038-…pascard) reads `2026-09-23` — the revise lanes had no ruling either, so the wave is
mixed. The authoritative convention is not derivable from repo contents; the controller should
rule once and batch-apply at the wave integration gate. Not a last-round artifact correction:
round 1 scored it minor/non-blocking and its fix was explicitly conditional ("if the controller
records govern").

**R-3 (carry-over of round-1 O-1): unit posture split unreconciled.** pascard takes PAS-19 rung
(a) (signature leg + derived strict time fence, documented fail-open on the
amount/balance/continuation legs) while all four siblings are rung-(b) fail-closed
reject-everything; the karda LIMITATIONS uncertainty 2 (:68) still flags it for controller
reconciliation. Precedent-matched and recorded on both sides → acceptable as recorded (the
rubric judges the recording, not the gap); the controller owns reconciling the unit's five
net-relation stories at integration.

## 8. Checks run this session

1. `shasum -a 256` artifact → `cc4a2bf515dd6528ea448a055a2b097096b0df9b9166f1bfed2bd5bc14433c95`
   — matches ask + HEAD + coverage.jsonl :165; `git status --porcelain <unit dir>` empty.
2. `git show 6697c680e:<artifact> | shasum -a 256` → `a3ddaf5f01eb…` = round-1 pinned bytes;
   `git diff 6697c680e HEAD -- <artifact>` = exactly the four prescribed hunks (§1).
3. `shasum -a 256` corpus `…/e21532661107/src/Vesting/Contracts/Vesting.hs` → `ed3a77b0…` (= ask
   = SOURCE.md :9 = header :67 = units.jsonl); sibling VestingState.hs → `9d1a79aa…`;
   VestingPlinth.hs → `04bbf522…`.
4. **Parse gate (the ask's named check), run exactly as named**:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.pascard`
   → exit 0, output `name: PlinthPlutarchComparisonVestingSpend` / `params: [Context]` /
   `body: [require; require; accept]` — byte-identical to VERIFICATION.md :42 and coverage.jsonl
   :165 (§5).
5. Full reads: revised artifact (88 lines), Vesting.hs (252 lines, IN FULL), VestingState.hs
   declarations (:20-70), VestingPlinth.hs head (:1-30), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md (all three in full), w1-r1 dossier REVIEW.md + SHA256SUMS (in full),
   `sections/pascard.md` (PAS-01…PAS-21, parse-gate note, v1.1 preamble — full read),
   REVIEW-RUBRIC.md (full), locked fixture `family_vesting_claim.pascard` (full), FC01
   `claim.pascard` (full), FC06 `port.pascard` (full), FC07 `port.pascard` (full), CU-041
   pascard (full), CU-211 pascard (:1-30).
6. `git diff 6697c680e HEAD -- <unit dir>` — companion changes audited: LIMITATIONS.md +3 lines
   (cardalog :48/:51, karda :68), VERIFICATION.md regenerated (date line + cabol 99:36→103:36,
   both line positions verified at both commits via `git show … | sed -n`), SOURCE.md empty
   diff, pascard program body untouched.
7. Ledgers: coverage.jsonl CU-164 rows :161-165 (all 5 languages — pascard row sha/lane/date/
   exit/state/diagnostic/revision cross-checked); review-log.jsonl :191-195 (round-1 verdicts,
   pascard REVISE at :195, reviewer qwen3.8-max; no round-2 row yet); units.jsonl :148
   (CC-0164: repo/commit/path/sha/license/promotion reason); campaign.lock.json (base commit
   :7, corpus root :9, `user_decisions` license ruling :95-97, fixture digest :17, phase8 digest
   :24); W1-selection.md :67 row 12 (Plutarch-main/Plinth-twin mandate).
8. Digest recomputation: locked fixture → `3a8ae2ce…` = campaign.lock.json
   `locked_fixture_digests`; PHASE8-DESIGN-ACTIONS.html → `454ed2ab…` = `phase8_authority_digest`.
9. License: `grep license <snapshot>/*.cabal` → `plinth-plutarch-paper-code.cabal:5: license:
   BSD-3-Clause`; `find <snapshot> -maxdepth 1 -iname 'LICENSE*'` → none.
10. Phase 8 greps: `SignedBy(ctx.TxInfo, ClaimDatum.beneficiary)` and
    `StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadlin…` attested (locked-register
    cognates; route spellings sanctioned via FC01/FC06 + PAS-05/PAS-08/PAS-10).
11. Census: reviewer tokens across all 34 corpus pascard headers (bare `queued` variants only —
    25/8/1); `date:` fields across all 34 (33× 2026-09-22, 1× 2026-09-23 = CU-038).
12. Semantics re-verification of the F-1/F-4 corrected sentences against the source arithmetic
    (§1); CU-211 cross-reference re-audit (§3 last row).
13. git state: HEAD fccd5ef18 (revise commit, 2026-09-23T22:47:35+09:00), authoring 6697c680e;
    branch `integration/corpus-idiomatic-translation-20260917`. Also confirmed w1-r1/w1-r2
    review dossiers for wave-consistency questions (reviewer-token ruling, §6).

## 9. What I did NOT check / could not verify

- No `dune build` / `make` (prohibited by the ask); the `_build` binary's build
  provenance/staleness is not independently verified — only its byte-identical agreement with the
  recorded post-revision gate output (§5).
- No corpus code executed; no upstream network fetch — the pin is verified against the local
  corpus snapshot only (corpus root per campaign.lock.json :9).
- Route **runtime** semantics of `StartsAfter` (effective-bound normalization, non-finite
  rejection) rest on PAS-16's pinned ground, the artifact's own disclosure, and the pilot records
  — not on an executable route test; only `parse` was run.
- The four sibling artifacts (.abas/.cabol/.clog/.karda) are out of scope of this single-artifact
  ask; their LIMITATIONS sections were read for cross-reference and revise-diff context only, not
  independently re-scored.
- CU-211's pebble source was not re-verified against its artifact; the cross-reference audits
  CU-211's current artifact text only (its hash changed in the revise commit — now `1470492a…`).
- The authoritative translation-date ruling (R-2) and the unit posture reconciliation (R-3) are
  not derivable from repo contents; recorded as controller items.
- The outgoing qwen round-2 dossier at this path was read (before replacement) for
  wave-consistency precedent only; I did not re-execute its checks nor rely on its claims — all
  evidence in this dossier is from my own session.

## 10. Result JSON (returned to the workflow)

```json
{
  "unit_id": "CU-164-plinth-plutarch-comparison-vesting-spend",
  "language": "pascard",
  "verdict": "ACCEPT",
  "a6_confirmed": true,
  "findings": [
    "Round-1 corrections verified applied EXACTLY against the pinned bytes (git show 6697c680e:<artifact> = a3ddaf5f01eb… = w1-r1 pin; diff to HEAD cc4a2bf515dd… = exactly the four prescribed hunks, program body untouched): F-1 enumeration re-spelled 'fail-closed on the non-positive-release and infinite-bound subclasses above, fail-open on the one-tick subclass' (.pascard:58-60), direction re-verified semantically (source reads raw bound, Vesting.hs:126-128; vested=0 at t=start :146-152; surface effective bound n+1 per PAS-16 ground → superset → fail-open); F-2 header now 'the Plutarch mkVestingValidator half … (the Plinth twin src/Vesting/Contracts/VestingPlinth.hs is a recorded variant, not translated)' (.pascard:3-6), identities re-verified from imports/exports (Vesting.hs:15-17 vs VestingPlinth.hs:6/12-14/16/22), W1-selection.md:67 mandate discharged; F-3 lane: w1-cu-164-pascard (.pascard:72) = coverage.jsonl; F-4 derivation qualified 'for non-negative released' (.pascard:22-25), overfunded proviso sound.",
    "Fidelity PASS: full 252-line source re-audit; every policy leg rendered (signature Vesting.hs:197-199 → SignedBy .pascard:85; datum record order/names .pascard:78-83; purpose spending .pascard:77) or recorded with correct direction labels (linear schedule :143-153, released/releaseAmount :213-220, balance equation :243-246, continuation leg :223-238, redeemer payload :209-210, non-finite→0 :127-129, one-tick subclass); no policy-bearing literals in source (fully datum-driven), none invented; purpose never swapped; CU-211 comparative claim verified accurate against CU-211's current header.",
    "Surface legality PASS: PAS-17 shell 2 exact (.pascard:75-88); SignedBy = FC01 claim.pascard:8 verbatim; StartsAfter = FC06 port.pascard:23 verbatim shape; record = FC01:3-6; purpose = FC07:3; bare accept/end. = FC01:9-11; no locked-register forms (fixture read in full), no invented syntax, no cross-language leakage; PAS-18 not triggered (single-constructor Release, VestingState.hs:40-45); PAS-15 gaps recorded by number; Phase 8 locked-register cognates correctly not used.",
    "Idiomaticity PASS: clause arrangement identical to the pilot-ACCEPTED CU-041 pascard (read side-by-side); PAS-14 naming throughout; no class-3 finding.",
    "Honesty PASS: VERIFICATION.md pascard section reproduced byte-identically by my own run (exit 0, parsed-clean, 'name: PlinthPlutarchComparisonVestingSpend | params: [Context] | body: [require; require; accept]'); regeneration proven genuine (cabol diagnostic 99:36→103:36 tracks the revised sibling at both commits); all hashes recomputed and matching; LIMITATIONS pascard :72-84 audited claim-by-claim — every claim true with correct directions; no fabricated data.",
    "License/provenance PASS: BSD-3-Clause (cabal :5 re-verified at the pin; no LICENSE text in snapshot — recorded; explicit user-directed promotion in units.jsonl :148 + campaign.lock.json user_decisions); A1 fields complete and verified against ledgers (unit-id/row/repo/commit/path/sha256/purpose/base-commit/lane); reviewer: queued correct pre-ACCEPT per PAS-21.1 (lane never self-fills; controller fills only after ACCEPT; census 34/34 pascard headers bare queued; round-1 reviewer identity recorded in review-log.jsonl :195).",
    "Parse evidence PASS + a6_confirmed=true: my run '_build/install/default/bin/pascard parse <artifact>' → exit 0, byte-identical to VERIFICATION.md and coverage.jsonl; every form authority-sanctioned; no parse failure exists to reproduce; recordable state is plain 'accepted' (NOT accepted-pending-route, pilot-t17 F-4).",
    "R-1 (controller-owned residual, non-blocking): SOURCE.md:38 (karda section) still reads 'the pinned source is the Plinth mkVestingValidator' — round 1 assigned this fix to the controller and the revise commit did not touch SOURCE.md (empty diff verified); exact correction: replace 'the Plinth mkVestingValidator' with 'the Plutarch mkVestingValidator'. Pascard section of SOURCE.md clean; functional provenance fields all correct.",
    "R-2 (controller-owned residual, non-blocking): header date: 2026-09-22 vs SOURCE.md:12/VERIFICATION.md:3/coverage.jsonl 2026-09-23 — round-1 F-5's fix was conditional on a wave-wide ruling that does not exist; my census: 33/34 pascard headers 2026-09-22, 1 (CU-038) 2026-09-23; controller should rule once and batch-apply at the integration gate.",
    "R-3 (controller-owned residual, non-blocking): unit posture split (pascard PAS-19 rung (a) vs four fail-closed siblings) remains for controller reconciliation at integration; recorded on both sides (karda LIMITATIONS uncertainty 2), acceptable as recorded — the rubric judges the recording, not the gap."
  ],
  "checks_run": [
    "shasum -a 256 artifact = cc4a2bf515dd6528ea448a055a2b097096b0df9b9166f1bfed2bd5bc14433c95 (matches ask + HEAD + coverage.jsonl); git status --porcelain unit dir clean",
    "git show 6697c680e:<artifact> | shasum -a 256 = a3ddaf5f01eba100b53561c1ccddce160520cb9283bbc07f926b7b74c9f3fe1c = round-1 pinned bytes; git diff 6697c680e HEAD -- <artifact> = exactly the four prescribed correction hunks",
    "shasum -a 256 corpus Vesting.hs = ed3a77b0… (= ask/SOURCE.md/header/units.jsonl); VestingState.hs = 9d1a79aa…; VestingPlinth.hs = 04bbf522…",
    "_build/install/default/bin/pascard parse <artifact> → EXIT=0; 'name: PlinthPlutarchComparisonVestingSpend / params: [Context] / body: [require; require; accept]' byte-identical to VERIFICATION.md + coverage.jsonl (the ask's named check, run exactly as named)",
    "full reads: revised artifact (88 lines), Vesting.hs (252 lines IN FULL), VestingState.hs declarations, VestingPlinth.hs head, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, w1-r1 dossier REVIEW.md+SHA256SUMS, sections/pascard.md (all PAS rules + parse-gate note + v1.1), REVIEW-RUBRIC.md, locked fixture, FC01/FC06/FC07 pascard exemplars, CU-041/CU-211 pascard",
    "git diff 6697c680e HEAD -- unit dir (companion changes audited; SOURCE.md untouched; VERIFICATION regeneration proven via cabol 99:36→103:36 at both commits)",
    "coverage.jsonl CU-164 rows :161-165; review-log.jsonl :191-195 (round-1 REVISE :195, reviewer qwen3.8-max, no round-2 row yet); units.jsonl :148; campaign.lock.json (base commit, fixture digest 3a8ae2ce… = recomputed, phase8 digest 454ed2ab… = recomputed, user_decisions); W1-selection.md:67",
    "census: 34/34 pascard headers reviewer-token bare queued; 34 date fields (33× 2026-09-22, 1× 2026-09-23 CU-038)",
    "Phase 8 HTML greps (SignedBy(ctx.TxInfo,…) and StartsAtOrAfter attested); cabal license BSD-3-Clause :5; snapshot-root LICENSE find (none)",
    "semantics re-verification of F-1/F-4 corrected sentences against source arithmetic; CU-211 cross-reference re-audit",
    "NOT run: dune build/make (prohibited); no corpus execution; no upstream fetch; sibling artifacts not re-scored; route runtime semantics not executed"
  ],
  "dossier": "lode/language-family/corpus-translation-2026-09-17/reviews/w1-r2/CU-164-plinth-plutarch-comparison-vesting-spend-pascard/"
}
```

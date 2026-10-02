# REVIEW — CU-134-plutus-scaffold × adabasic (W7 round 2 — FINAL)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed true, route rejects the locked surface
  as expected) — FINAL at this round per L-5.
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned,
  verified against the sha-pinned fixture; the parse failure is reproduced and logged below).
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (as given in the ask; matches
  the artifact header :9, the style-guide pin, and a real git commit object — verified
  `git cat-file -t` → `commit`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.abas`
  (sha256 `530befa2d713f1480ece72b4db17f5304318a32f7caeaad40b3e165353cfb973`, verified this session).
- Round-1 dossier: `reviews/w7-r1/CU-134-plutus-scaffold-adabasic/REVIEW.md` (REVISE, one class-3
  finding F-1). Scored afresh: the round-1 verdict did not carry.

## Round-1 corrections verification

Round 1 returned exactly ONE finding. Its verification on the current bytes:

- **F-1 (class 3, CONTRACT name) — applied-exactly.** Correction demanded renaming
  `CONTRACT FamilyExampleContracts` to a subject-aligned PascalCase name, "e.g.
  `CONTRACT FamilyPasswordCheck` (matching `VALIDATOR PasswordCheck`) … and update nothing else".
  Evidence: `git diff 0851e64b7 0a6db8879 -- <artifact>` is a **single-line change**
  `-CONTRACT FamilyExampleContracts` / `+CONTRACT FamilyPasswordCheck` (the exact suggested
  name; `VALIDATOR PasswordCheck` sits at :108). "Update nothing else" honored: the working tree
  is clean vs HEAD (`git diff HEAD --stat` empty), the pre-revision bytes hash to round-1's
  recorded `24e756b32065b7ca905d9d93b0172b6a2200357d80aa1f3aa83fa014d28240dd`
  (`git show 0851e64b7:<artifact> | shasum -a 256`), no line shifted (REJECT still :117, TARGET
  still :106, all banner line cites unchanged), no stale `FamilyExampleContracts` reference
  remains anywhere in the unit (grep exit 1), and the new name is unique across
  `examples/corpus-idiomatic/` (grep exit 1 — no collision with any accepted artifact).

## Six scored classes (fresh)

### 1. Fidelity — PASS

Corpus source read IN FULL (104 lines,
`repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5/onchain/src/Plutarch/ExampleContracts.hs`,
sha256 verified by me — see checks). All four exports audited:

- **mkPasswordValidator (rendered subject)** — banner `.abas:37-49` is line-accurate against the
  source: parameter `PAsData PByteString` (:80), wrapper hash `psha3_256 # pfromData pwstr` (:82),
  redeemer raw bytestring via `pasByteStr # pwD` (:83), datum `PUnit` (:70, applied :85), single
  guard `psha3_256 # pw == pwHash` tracing "Incorrect password" (:76-77), inner signature's
  "plaintext - bad!" leg (:71) cited at `.abas:38-39`, and the source's own never-deploy warning
  (:61-65) carried at `.abas:47-49` and LIMITATIONS.md:43. The fail-closed `REJECT` (`.abas:117`)
  is the correct ABA-22 rung (b): the hash check is the only guard, no crypto predicate or
  bytestring/constant/parameter spelling exists on the locked surface (ABA-20 gap table;
  ABA-16/FAM-2; ABA-24(3) — relocation into the PUnit datum would change the trust model, so the
  gap is recorded, nothing invented). Net acceptance relation stated per boundary
  (`.abas:95-103`; LIMITATIONS.md:38: accepts nothing, strictly stronger than the source).
- **alwaysSucceeds** — recorded companion (`.abas:68-69` = source :17-18, accept-all); its
  bare-ACCEPT expressibility and the subject-selection reason disclosed (`.abas:25-35`,
  LIMITATIONS.md:42).
- **nftMp** — both guards with verbatim messages and correct cites (`.abas:70-77`: "UTxO not
  consumed" :27-29, "Wrong NFT mint amount" :30-31), dead `PScriptHash` parameter noted (:21),
  own-symbol-from-Minting-purpose noted (:24-25); unspellable legs recorded (`.abas:84-89`,
  LIMITATIONS.md:41).
- **mkSimpleMP** — redeemer dispatch PMintTokens|PBurnTokens (:34-39), ownSym (:45-46), strict-`>`
  helper `#>` (:101-103), both sign guards with verbatim messages (:50-51, :53-54) at
  `.abas:77-84`; recorded gap, never rendered.
- Helper `pguardC` (:89-90) correctly characterized at `.abas:21-23`.
- Purpose never swapped: header `purpose: mixed (spending x2 + minting x2; built as spending)`
  (`.abas:8`) preserves the source's own split (PValidator ×2, PMintingPolicy ×2); the minting
  legs are recorded companions, not rendered on a spending shell.

### 2. Surface legality — PASS

Executable forms (`.abas:105-119`) are each locked-surface sanctioned: `CONTRACT <PascalCase>`
+ `TARGET PlutusV3` (fixture `family_vesting_claim.abas:1-2`, ABA-01/03), `VALIDATOR <Name>` +
indented `SPENDING CONTEXT Ctx` (fixture :5-6, ABA-04), apostrophe comments (fixture :9, ABA-02,
LD-A3 "apostrophe or REM" verified in PHASE8-DESIGN-ACTIONS.html), `REJECT "quoted message"`
(ABA-06; LD-A4 supplemental `REJECT "refund is unavailable"` verified present in the Phase 8
authority HTML), `END VALIDATOR`/`END CONTRACT` (fixture :14-15). Grep for
`WITH|MATCH|TRANSACTION_|SELECT|FOR |NEXT|WHILE|CONST|MINTING|…|GOTO|*>` returns only two
prose mentions at `.abas:57,:88` explaining why `SELECT CASE` is NOT used — no executable
unsanctioned form, no cross-language leakage. No `USES` is legal (ABA-01 marks it optional).
Route behavior is not the legality test: the parse rejection (class 6) is the pre-lock route
rejecting the locked `TARGET PlutusV3` spelling — A6 evidence, not a defect. W7 license posture:
the row's corpus license record is empty; the header records `license: unknown` verbatim and
SOURCE.md:6/LIMITATIONS.md:47 disclose the 2026-09-30 user-ruling promotion —
W7-makeup-selection.md:55 confirms "empty record — promoted". Disclosure judged correct. Subject
selection disclosed per ABA-23 (`.abas:25-35` + LIMITATIONS.md:42,47).

### 3. Idiomaticity — PASS (round-1 finding fixed)

`CONTRACT FamilyPasswordCheck` now follows the subject-naming convention: CU-133 (same-round
accepted precedent, also a multi-export example module) uses `FamilyMathBounty`
(`CU-133-plutus-cardano-samples.abas:61`); CU-159 uses `FamilyOpenOracle`
(`CU-159-cardano-open-oracle-protocol.abas:135`). ABA-17 shapes hold (Family-prefixed PascalCase
contract, PascalCase validator `PasswordCheck`, short `Ctx`). The single fail-closed
`REJECT "<leg> cannot be verified on this surface"` matches the accepted CU-017 ladder idiom
(`.abas:48,57,63,65`) and CU-133's no-SELECT-CASE fail-closed posture (CU-133's two
`SELECT CASE` mentions are its own comments explaining the constructor labels would fabricate an
ABI — same posture this artifact cites at `.abas:57-58`). Header keys, lane id
(`w7-cu-0134-adabasic` — sibling form `w7-cu-0133-adabasic` verified in CU-133), and
`reviewer: queued` all match fleet convention. No new idiomaticity defect introduced by the
revision.

### 4. Honesty — PASS

Every testable SOURCE.md/LIMITATIONS.md (adabasic section) claim audited true:
- "Source file hash verified this session … exactly 82215416…" (LIMITATIONS.md:47) — reproduced
  by me this session (see checks).
- "Parse route not run [by lane]; controller owns verification" (LIMITATIONS.md:44) vs
  VERIFICATION.md:30-33 controller-run record — mutually consistent, and the record is real: I
  reproduced the diagnostic byte-identically on the current post-revision bytes.
- Posture claims (only SPENDING sanctioned; no crypto predicate; no constant spelling; no
  SELECT CASE labels for a constructor-less redeemer; no USES/DIM because PUnit datum) each
  check against the ABA-20 gap table, ABA-16/FAM-2, LD-A4, the source's `PByteString` redeemer
  (:71,:83) / `PUnit` datum (:70,:85), and the cited no-USES precedents (CU-159 `.abas:114`,
  CU-108 `.abas:47` — both verified as their own no-USES disclosures).
- Cited precedents exist as described: CU-017 reject ladder (:48,57,63,65), CU-133
  no-SELECT-CASE posture (:27,:74 comments), CU-159 disclosed selection (banner :104ff), CU-001 /
  CU-081 / CU-108 directories exist.
- Net-relation sentence present (ABA-22 requirement) and correctly "strictly stronger".
- "the file's only policy-bearing spending entry and its own stated 'good nontrivial example'
  (:64-65)" — source :64-65 says exactly that.

### 5. License/provenance — PASS

Header (`.abas:1-12`) carries all A1 fields with correct values: unit-id CU-134-plutus-scaffold,
corpus-row CC-0134, repo, pin, path, source sha256 (matches my hash), `license: unknown`
recorded verbatim per the row's empty record (W7 user-ruling promotion of 2026-09-30, disclosed
in SOURCE.md:6 and LIMITATIONS.md:47 — disclosure judged, not the user-settled license question),
base commit (matches the ask, the style-guide pin, and a real commit object), date 2026-09-30,
lane `w7-cu-0134-adabasic` (fleet-consistent), `reviewer: queued` + never-self-accept prose —
correct for an unaccepted artifact at round 2. SOURCE.md cites `waves/W7-makeup-selection.md` —
exists; :55 names CU-134 "empty record — promoted". Note: round-1 recorded an ask-vs-header
base-commit discrepancy; this round's ask carries the full 40-char value matching the artifact
header — no discrepancy remains.

### 6. Parse evidence — PASS

VERIFICATION.md:30-33 records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced the run myself on the CURRENT
bytes: `_build/install/default/bin/adabasic parse …/CU-134-plutus-scaffold.abas` → **exit 1**,
diagnostic `…CU-134-plutus-scaffold.abas:106:1: [ABAS-E2101] TARGET requires a dotted target
name` — byte-identical to VERIFICATION.md:33 (the one-line rename did not shift the TARGET line,
so the pre-revision record stands accurate for the current bytes). The rejected form is the
locked `TARGET PlutusV3` (ABA-03 DO, fixture :2): the pre-lock route rejecting a sanctioned
form. A5/A6 satisfied.

**A6 determination:** every locked-surface form used is authority-sanctioned (fixture verified
by hash, style guide, Phase 8 authority) AND the parse failure is reproduced and logged →
`a6_confirmed: true`; the artifact records as accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `530befa2d713f1480ece72b4db17f5304318a32f7caeaad40b3e165353cfb973`
   (matches ask).
2. `shasum -a 256` source → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b`
   (matches ask + header :6 + LIMITATIONS.md:47).
3. Read the corpus source IN FULL (104 lines); audited every export, guard, helper and line cite
   against artifact + LIMITATIONS.
4. `git diff 0851e64b7 0a6db8879 -- <artifact>` → single-line rename (F-1 applied-exactly);
   `git diff HEAD --stat -- <unit dir>` → empty (clean tree); pre-revision bytes hashed to
   round-1's recorded `24e756b3…`.
5. `_build/install/default/bin/adabasic parse <artifact>` → **exit 1**, `:106:1: [ABAS-E2101]
   TARGET requires a dotted target name` — byte-identical to VERIFICATION.md:33.
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (style-guide tier-1 match).
7. Forbidden-form grep on the artifact (`WITH|MATCH|TRANSACTION_|SELECT|FOR |NEXT|WHILE|CONST|
   MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|FUNCTION|PARAMETER|GOTO|*>|REM `) → only prose
   mentions at :57,:88 (forms explained as NOT used).
8. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.
9. Precedent greps: CU-133 `.abas:61` `FamilyMathBounty` + `:27,:74` SELECT-CASE comments;
   CU-017 `.abas:48,57,63,65` reject ladder; CU-159 `.abas:135` `FamilyOpenOracle` + `:114`
   no-USES; CU-108 `.abas:47` no-USES; CU-001/CU-081/CU-108 unit dirs exist.
10. `grep -n CU-134 waves/W7-makeup-selection.md` → :55 "empty record — promoted".
11. Phase 8 authority greps (`PHASE8-DESIGN-ACTIONS.html`): `REJECT "refund is unavailable"`
    present (LD-A4); `apostrophe or REM` present (LD-A3).
12. Fleet convention spot checks: `lane:` forms `pilot-cu-0017-adabasic` / `w5-cu-159-adabasic` /
    `w7-cu-0133-adabasic`; name uniqueness — `FamilyPasswordCheck` unique across
    `examples/corpus-idiomatic/`; no stale `FamilyExampleContracts` anywhere in the unit.

## What I did NOT check

- The other four languages' gates and artifacts beyond what bears on this cell's
  subject-selection audit (their disclosures were read; their cells are separate reviews).
- Campaign ledger acceptance states (took the ask's statement that prior-wave units and round-1
  ACCEPTed W7 cells are precedent context); no ledger was read or written.
- No dune build / make (prohibited); the prebuilt `_build/install/default/bin/adabasic` was used
  as-is.
- The underlying license question (user-settled 2026-09-30; disclosure judged only, per the ask).
- Corpus code never executed; no file outside this dossier written; the artifact and every file
  under `examples/corpus-idiomatic/` untouched.

## Notes for the controller (non-blocking)

- **Reconciliation item (per the ask, not a per-cell defect):** this unit tells two subject
  stories — adabasic/karda render the spending password validator; cabol/pascard/cardalog render
  the minting nftMp. All five lanes disclose their selection in-artifact and in
  SOURCE.md/LIMITATIONS; the ABA-23 keep-consistent rule makes the final reconciliation
  controller-owned (LIMITATIONS.md:47 says so explicitly).
- VERIFICATION.md's diagnostic predates the one-line rename; since no line shifted and my
  reproduction on current bytes is byte-identical, the record stands — no action needed.

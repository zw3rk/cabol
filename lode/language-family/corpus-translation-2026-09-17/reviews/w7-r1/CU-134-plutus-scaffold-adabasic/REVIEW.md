# REVIEW — CU-134-plutus-scaffold × adabasic (W7 round 1)

- **Verdict: REVISE** (one class-3 idiomaticity correction; classes 1/2/4/5/6 clean)
- **a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced and logged)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c36f` (as given in the ask; the pinned
  header value in the artifact is `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — the artifact's own
  bytes were used throughout).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.abas`

## Six scored classes

### 1. Fidelity — PASS

Source read in full (104 lines,
`repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5/onchain/src/Plutarch/ExampleContracts.hs`).
All four exports audited:

- **mkPasswordValidator (rendered subject)** — artifact banner `.abas:37-49` is line-accurate
  against the source: parameter `PAsData PByteString` (:80), wrapper hash `psha3_256 # pfromData pwstr`
  (:82), redeemer raw bytestring via `pasByteStr # pwD` (:83), datum `PUnit` (:70, applied :85),
  single guard `psha3_256 # pw == pwHash` tracing "Incorrect password" (:76-77), and the source's
  own never-deploy warning (:61-65) carried at `.abas:47-49` and LIMITATIONS.md:43. The fail-closed
  `REJECT` (`.abas:117`) is the correct ABA-22 rung (b): the hash check is the only guard, and no
  crypto predicate / bytestring literal / parameter construct exists on the locked surface
  (ABA-20 gap table; ABA-16/FAM-2; ABA-24(3)). Net acceptance relation stated per boundary
  (`.abas:95-103`; LIMITATIONS.md:38: "accepts nothing, strictly stronger than the source").
- **alwaysSucceeds** — recorded companion (`.abas:68-69`); its bare-ACCEPT expressibility and the
  subject-selection reason are disclosed (`.abas:26-33`, LIMITATIONS.md:42).
- **nftMp** — both guards mapped with messages and lines (`.abas:70-76`: "UTxO not consumed" :27-29,
  "Wrong NFT mint amount" :30-31), the dead `PScriptHash` parameter noted (:21), own-symbol-from-purpose
  noted (:24-25); unspellable legs recorded (`.abas:84-89`, LIMITATIONS.md:41: ABA-08/ABA-13/ABA-20).
- **mkSimpleMP** — redeemer dispatch PMintTokens|PBurnTokens (:34-39), ownSym (:45-46), strict-`>`
  helper (:101-103) and both sign guards with verbatim messages (`.abas:77-84`); recorded gap,
  never purpose-swapped (LIMITATIONS.md:37).
- Purpose never swapped: header `purpose: mixed (spending x2 + minting x2; built as spending)`
  (`.abas:8`) preserves the source's own purpose split; the minting legs are recorded gaps, not
  rendered on a spending shell.

### 2. Surface legality — PASS

Every executable form in the artifact is locked-surface sanctioned:
`CONTRACT`/`TARGET PlutusV3` (fixture `family_vesting_claim.abas:1-2`, ABA-03), `VALIDATOR` +
indented `SPENDING CONTEXT Ctx` (fixture :5-6, ABA-04), apostrophe comments (fixture :9, ABA-02),
`REJECT "quoted message"` (ABA-06 / LD-A4 supplemental), `END VALIDATOR`/`END CONTRACT`
(fixture :14-15). No `WITH`, `MATCH`, `TRANSACTION_*`, `SELECT CASE`, loop, `CONST`, `MINTING`, or
cross-language leakage anywhere in the file. The route rejection (below) is the pre-lock route
rejecting the locked `TARGET PlutusV3` spelling — A6 evidence, not a defect. Subject selection is
disclosed per ABA-23 (`.abas:25-35` + LIMITATIONS.md:42,47).

### 3. Idiomaticity — ONE FINDING (drives REVISE)

**F-1 (class 3): `CONTRACT FamilyExampleContracts` names the source module, not the rendered
subject** (`.abas:105`). The campaign convention — verified by surveying every accepted `.abas` —
is that when a specific subject is rendered from a multi-export source, the CONTRACT name names
that subject: CU-133 (closest precedent, also a multi-export example module) uses
`FamilyMathBounty` (`CU-133-plutus-cardano-samples.abas:61`); `FamilyProgrammableLogicBase` renders
when only the base spend of three validators renders; `FamilyRewardVotes` for dual spend entries.
The fleet grep `Family(Sample|Example|Scaffold|Template)` returns exactly one hit — this artifact.
The banner itself declares "this artifact renders the password validator" (`.abas:26-27`), so the
contract name contradicts the artifact's own subject declaration, and no justification for the
module-level name is recorded in the banner or LIMITATIONS. The karda sibling in the same unit names
its datum module "for the rendered subject" (`CU-134-plutus-scaffold.karda:75`).
**Correction:** rename to a subject-aligned PascalCase name, e.g. `CONTRACT FamilyPasswordCheck`
(matching `VALIDATOR PasswordCheck`) or family-qualified `FamilyScaffoldPasswordCheck`, and update
nothing else — the name is the sole defect.

Everything else reads like the accepted fail-closed family: single `REJECT "<leg> cannot be
verified on this surface"` matches the accepted CU-133 (`.abas:79`) / CU-159 (`.abas:144`) /
CU-017 ladder idiom; header keys, lane id (`w7-cu-0134-adabasic`), and `reviewer: queued` line all
match fleet convention (125 bare / 29 parenthesized forms in accepted artifacts).

### 4. Honesty — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) audited true:
- "Source file hash verified this session … exactly 82215416…" (LIMITATIONS.md:47) — reproduced: see checks.
- "Parse route not run [by lane]; controller owns verification" (LIMITATIONS.md:44) vs
  VERIFICATION.md:30-33 controller-run record — mutually consistent, and the record itself is real
  (reproduced byte-identical diagnostic).
- Posture claims (only SPENDING sanctioned; no crypto predicate; no parameter/const spelling; no
  SELECT CASE labels for a constructor-less redeemer; no USES/DIM because PUnit datum) each check
  against the ABA-20 gap table, ABA-16/FAM-2, LD-A4, and the source's `PByteString` redeemer (:71,:83).
- Cited precedents exist as described: CU-017 reject ladder (`.abas:48,57,63,65`), CU-133
  no-SELECT-CASE fail-closed (`.abas:61-81`), CU-159 disclosed selection (`.abas:138-145`).
- Net-relation sentence present (ABA-22 requirement), correctly "strictly stronger".

### 5. License/provenance — PASS

Header carries all A1 fields with correct values: row id CC-0134, repo, pin, path, source sha256
(matches my hash), `license: unknown` recorded verbatim per the row's empty record (W7 user-ruling
promotion of 2026-09-30, disclosed in SOURCE.md:6 and LIMITATIONS.md:47 — disclosure judged, not
the user-settled license question), base commit, date 2026-09-30, lane `w7-cu-0134-adabasic`
(unit-slug form, fleet-consistent). `reviewer: queued` is correct for a first-round artifact.
SOURCE.md cites `waves/W7-makeup-selection.md` — exists and names CU-134 at :55 ("empty record —
promoted").

### 6. Parse evidence — PASS

VERIFICATION.md:30-33 records command, exit 1, mechanical state `parse-rejected-route-prelock`,
and diagnostic — I reproduced the run exactly (below). The rejected form is the locked `TARGET
PlutusV3` (ABA-03), i.e. the pre-lock route rejecting a sanctioned form: A5/A6 satisfied.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `24e756b32065b7ca905d9d93b0172b6a2200357d80aa1f3aa83fa014d28240dd` (matches ask).
2. `shasum -a 256` source → `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` (matches ask + LIMITATIONS.md:47).
3. Read the corpus source in full (104 lines); audited every literal/branch/operator against artifact + LIMITATIONS.
4. `_build/install/default/bin/adabasic parse …/CU-134-plutus-scaffold.abas` → **exit 1**,
   diagnostic `…CU-134-plutus-scaffold.abas:106:1: [ABAS-E2101] TARGET requires a dotted target name`
   — byte-identical to VERIFICATION.md:33.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` (matches style-guide tier 1).
6. Header-convention survey (`grep '^' purpose:/lane:/reviewer:` across all accepted `.abas`) — in-family.
7. CONTRACT-name survey (every accepted `.abas`) — subject-naming convention; sole module-named outlier is this artifact (F-1).
8. Precedent verification greps in CU-017/CU-133/CU-159/CU-001/CU-108 accepted artifacts — all as cited.
9. `waves/W7-makeup-selection.md` exists; :55 names CU-134 "empty record — promoted".

## Not checked

- The other four languages' gates and artifacts beyond what bears on this cell's subject-selection
  audit (their disclosures were read; their cells are separate reviews).
- Campaign ledger acceptance states directly (took the ask's statement that prior-wave units are
  accepted precedent context); no ledger was read or written.
- No dune build / make (prohibited); the prebuilt `_build/install/default/bin/adabasic` was used as-is.
- The underlying license question (user-settled 2026-09-30; disclosure judged only, per the ask).
- Corpus code never executed; no file outside this dossier written.

## Notes for the controller (non-blocking)

- **Reconciliation item (per the ask, not a per-cell defect):** this unit tells two subject stories —
  adabasic/karda render the spending password validator; cabol/pascard/cardalog render the minting
  nftMp. All five lanes disclose their selection in-artifact and in SOURCE.md/LIMITATIONS; the
  ABA-23 keep-consistent rule makes the final reconciliation controller-owned (LIMITATIONS.md:47
  says so explicitly).
- Once F-1's rename lands in a fresh revise lane, this artifact is accepted-pending-route material
  (a6_confirmed true, route rejects the locked surface as expected).

# REVIEW — CU-157-anastasia-yield-farming × adabasic (W4, round 1)

**Verdict: REVISE** — one exact correction (F-1: the artifact's header and DIM
narrative claim the source reads the farm datum "in every branch"; the source's
AddRewards branch never receives the datum). The artifact's enforced content
(fail-closed ladder), surface, provenance and parse evidence all stand.
**A6 determination: CONFIRMED (a6_confirmed = true)** — every locked-surface
form used is fixture/authority-sanctioned (§2), and the pre-lock parse
rejection is reproduced by me and matches the logged record byte-for-byte (§6).

- Unit: CU-157-anastasia-yield-farming (corpus row CC-0157, Anastasia yield
  farming, canonical use case "Yield farming / rewards", MIT — manifest row and
  repo LICENSE both verified)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas` (122 lines, read in full)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); not the author lane
- Review date: 2026-09-28; campaign plan T-21, W4 review round 1
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  present: `git cat-file -t` → commit, subject `review(stage0): accept finite
  R4 exit correction`)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is
  round 1; no prior CU-157 adabasic dossier exists under `reviews/`)
- Translator self-report: not seen, not requested, not reconstructed (bias
  control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited
  against reality; nothing in them was credited as proof.

---

## 0. Hashes (verified by me, this session)

```
$ shasum -a 256 \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas \
    /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/yieldfarming/ec10ce6bbf1c/src/YieldFarming.hs \
    test/family/locked_fc01/family_vesting_claim.abas
458662132fed1fe64ed727f800cecfc00fbd4ea19f17fab270b7b719d6cfb25f  …CU-157-….abas
e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08  …YieldFarming.hs
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
```

Artifact and source match the pins in the ask, the artifact header (:6) and
SOURCE.md:9. The locked fixture hash matches the style-guide pin
(`sections/adabasic.md:9`). Source of record read in full (YieldFarming.hs,
190 lines). Repo LICENSE at the pin is MIT ("MIT License — Copyright (c) 2023
Anastasia Labs").

## 1. Fidelity (blocking) — PASS

The source is a Plutarch spending validator `pvalidateYieldFarmW` (:183-189)
parameterized by batcherCS/batcherTN, dispatching a three-constructor indexed
redeemer — Terminate=0 / HarvestRewards{ownIndex}=1 / AddRewards{ownIndex,
authIndex}=2 (:80-91, :177-182) — over datum `YieldFarmingDatum {owner ::
Address, lpCS, lpTN}` (:49-53). Every policy-bearing element is either traced
to an expressible boundary or recorded as a gap in `LIMITATIONS.md` (adabasic
section, :43-53), each entry carrying source lines I re-verified by printing
every cited region:

| Source element | Disposition | Record |
|---|---|---|
| Terminate signer leg: owner credential must be `PPubKeyCredential` with hash in signatories; script credential fails (:129-134, :133 incomplete `pmatchC`) | GAP (no address→credential projection), arm fails closed; owed policy stated in comment :93-97 | LIMITATIONS :44 |
| Harvest: own input via `ptryOwnInput` outRef scan (:109-117, :142-144), output at ownIndex (:145), same address + byte-identical datum (:153), owner-signs (:149-152) | GAP (no input/output access, no iteration, no credential projection), arm fails closed; owed policy stated :100-104 | LIMITATIONS :45-48 |
| AddRewards: correctIdx outRef equality (:164, :171), datum/address preserved + strict value `<` + unique-token count ≤ 5 (:172, `pcountOfUniqueTokens` :37-47), batcher `pvalueOf == 1` at authTokenIndex (:173) | GAP (no indexed reads, no value predicates, no counting), arm fails closed; owed policy stated :107-113 | LIMITATIONS :45-48 |
| Redeemer payload fields ownIndex/authIndex | GAP — bare `SELECT CASE` variant selection only (ABA-20 row 2); CASE labels are the exact source constructor names | LIMITATIONS :49 |
| Validator parameters batcherCS/batcherTN (:183-184) | GAP — not relocated into the datum (ABA-24(3) default set aside: every consuming leg is inexpressible; no CONST spelling exists, ABA-16/FAM-2), disclosed in artifact :56-60 and LIMITATIONS :43 | Same deviation-with-justification posture as accepted CU-010 (review §1: "CU-113 … same posture") — not a finding |
| Datum decode boundary → `DIM FarmState AS YieldFarmingDatum = Ctx.Datum` (:89) | Expressible shell; accurate for Terminate (:133) and Harvest (:146) — see F-1 for the AddRewards narrative | LIMITATIONS :53 schema stand-in |
| Dead helper `pheadSingleton` (:124-127) | Not translated — verified dead: `grep -n pheadSingleton` over the source returns only :124-125 (definition); no call sites | LIMITATIONS :51 |
| `lpCS`/`lpTN` never dereferenced (bound :146, zero policy reads) | Kept in stand-in schema for shape fidelity; disclosed | LIMITATIONS :53 |
| Owner kept Address-typed (not flattened to PaymentKeyHash) | Judgment call disclosed with verified grounding: CU-147's flattening applied to a genuinely `PaymentPubKeyHash`-typed field — I verified `ucAddress :: PaymentPubKeyHash` at Prism `StateMachine.hs:51` in the pinned corpus; this source's owner is `Address` and both signer legs fail on script credentials (:133, :150-152) | LIMITATIONS :53 |

- Net acceptance relation stated and accurate: "artifact accepts nothing;
  strictly stronger than the source (fail-closed, ABA-22 rung b); must not be
  deployed in the source's place" (LIMITATIONS :50, artifact :62-71) — verified
  against the statement inventory: every arm plus `CASE ELSE` is a `REJECT`
  (§2), so nothing is accepted.
- Purpose never swapped: the artifact records `purpose: spending` (:8) and the
  source of record is a spending validator only (PValidator, :183; both purpose
  matches in the body are `PSpending`, :142/:166). The corpus manifest row's
  "Script purpose: Spending + minting" is broader than the pinned repo: I
  grepped every `.hs` file at `ec10ce6bbf1c` for mint occurrences — zero hits;
  `app/Main.hs` compiles only `pvalidateYieldFarmW`. No minting policy exists
  to translate or drop, so the ask's dual-purpose recording rule is not
  triggered (it governs dual-purpose *sources*). Non-blocking observation O-1
  below records the missing row-label note.
- Posture per leg: ABA-22 rung (b) with the authorization rationale stated
  ("accepting would authorize an unverified farm transition", :62-64) — the
  CU-017 DO ladder shape (one `REJECT` message per inexpressible leg).

## 2. Surface legality (blocking) — PASS

Complete statement inventory (all non-comment, non-blank lines, :81-122): 17
statements — `CONTRACT FamilyAnastasiaYieldFarming` / `TARGET PlutusV3` /
`USES YieldFarmingDatumV1` / `VALIDATOR YieldFarm` / `SPENDING CONTEXT Ctx` /
`DIM FarmState AS YieldFarmingDatum = Ctx.Datum` / `SELECT CASE REDEEMER` /
`CASE Terminate|HarvestRewards|AddRewards` + `CASE ELSE` / four
`REJECT "…"` / `END SELECT` / `END VALIDATOR` / `END CONTRACT`. Each is
sanctioned:

- `TARGET PlutusV3`, `USES <module>`, `CONTRACT … END CONTRACT`,
  `VALIDATOR` + indented `SPENDING CONTEXT Ctx` + `END VALIDATOR`,
  `DIM … AS … = Ctx.Datum` — locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1-7,14-15` (ABA-01/03/04/07);
  each form also grepped directly in the Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html`: `TARGET PlutusV3` ×4, `SPENDING CONTEXT Ctx`
  ×3, `USES VestingDatumV1` ×3, `DIM ClaimDatum AS VestingDatum = Ctx.Datum`
  ×2.
- `SELECT CASE REDEEMER` / `CASE <label>` / `CASE ELSE` / `END SELECT` /
  `REJECT "…"` — LD-A4 supplemental example, grep-attested in the authority
  (`SELECT CASE REDEEMER` ×1, `CASE ELSE` ×2, `END SELECT` ×1,
  `REJECT "unsupported redeemer"` ×1 — the CASE-ELSE message is
  authority-verbatim — and `REJECT "refund is unavailable"` ×1); ABA-06/ABA-12.
  The module-name → type-name pattern (`YieldFarmingDatumV1` →
  `YieldFarmingDatum`) mirrors the fixture's `VestingDatumV1` → `VestingDatum`.
- `USES YieldFarmingDatumV1` stand-in module: no schema product resolves at
  this base (verified: no `YieldFarmingDatum` occurrence anywhere in `src/`,
  `test/`, `examples/` outside this unit — nor does the fixture's own
  `VestingDatumV1` resolve in `src/`); the campaign stand-in convention
  (`<Name>V1`) is uniform — I surveyed `USES` lines across all 100 `.abas`
  artifacts (50+ distinct `*V1` stand-ins) — and is disclosed in the
  artifact's schema note :73-79. Accepted precedents CU-017 (`EscrowDatumV1`,
  r1 ACCEPT) and CU-110 (`PoolDatumV1`, W4-r1 ACCEPT).
- No pre-lock or invented forms: a grep sweep for dotted TARGET, `WITH`,
  `MATCH`/`WHEN`, `TRANSACTION_*`, `MINTING|CERTIFYING|REWARDING|VOTING|
PROPOSING` context lines, `CONST`, `FUNCTION`, `FOR EACH`/`WHILE`/`DO`, `GOTO`,
  `REM`, `*>`, `%`, `//` returned zero hits outside comments. The only context
  projection used in a statement is `Ctx.Datum` (the fixture's own); the single
  `Ctx.Signers` occurrence is inside a comment (:95). Not a FC04 case:
  spending-only artifact, no mint forms, no pragma composition.
- Byte hygiene: 0 tabs, 0 non-ASCII bytes (`LC_ALL=C grep -c '[^ -~]'` → 0),
  0 CRLF, 0 trailing whitespace, one statement per line, 4/8/12-space indent
  ladder (ABA-18). Only >78-column line is the sha256 pin (:6, 81 chars) —
  campaign-universal.
- The route's rejection is at the locked `TARGET PlutusV3` spelling (:82) —
  the fixture's own spelling (fixture :2); the pre-lock route demands a dotted
  target (E2101). Per campaign law this is evidence, not a defect.

## 3. Idiomaticity (quality) — ONE FINDING (F-1)

Structure, naming and layout read as the canonical house style: the CU-017 /
CU-110 shape — `Family<Unit><Phrase>` contract (`FamilyAnastasiaYieldFarming`),
one PascalCase validator (`YieldFarm`), `Ctx`, `FarmState`, PascalCase datum
fields (`Owner`, `LpCs`, `LpTn` vs source `owner`/`lpCS`/`lpTN`, per fixture
`Beneficiary`/`Deadline`), one distinct lowercase `REJECT` message per
inexpressible leg plus the authority-verbatim `"unsupported redeemer"` CASE
ELSE, SELECT at 4 / CASE at 8 / bodies at 12 — same as CU-017 :37-66 and
CU-110 :84-108. Provenance block keys, order and lowercase spelling match the
convention uniform across all 100 `.abas` artifacts; lane id
`w4-cu-0157-adabasic` follows the `wN-cu-NNNN-adabasic` convention (surveyed:
pilot ×10, w1 ×24, w2 ×24, w3 ×24, w4 ×18). The long provenance/rationale
comment block matches the accepted dual-inexpressible house pattern (CU-110,
CU-130). F-1 below is the one record-precision defect; no other
non-idiomatic-but-legal construct found.

## 4. Honesty (blocking) — PASS

Every testable claim audited against reality:

- sha pins true (§0); `purpose: spending` true; "this validator accepts
  nothing" true (statement inventory: all four paths are REJECT); "strictly
  stronger … must not be deployed in the source's place" true.
- Every source-line citation in the artifact's comment block was checked
  against the regions printed from the file I read in full (:37-47, :49-53,
  :80-91, :86-91, :109-117, :124-127, :129-134, :133, :136-154, :142, :145,
  :146, :149-152, :150-152, :153, :156-175, :164, :166, :171, :172, :173,
  :177-182, :183-189) — all accurate except the one F-1 narrative claim.
- LIMITATIONS adabasic claims all verified: batcher-parameter gap and
  no-relocation rationale (:43); credential-projection gap (:44);
  input/output/index/iteration gaps (:45); out-ref projection (:46); value
  predicates (:47); raw datum equality (:48); redeemer payload unbindable
  (:49); net relation (:50); pheadSingleton dead code (:51 — verified, no call
  sites); Address-typed owner rationale + CU-147 grounding (:53 — verified at
  Prism `StateMachine.hs:51`); "parse route NOT run by this lane" (:53) is an
  honest not-run disclosure consistent with the controller-owned
  VERIFICATION.md, which I reproduced (§6).
- The one inaccuracy (F-1) over-states the *source's* datum-read structure for
  one leg — it does not over-state the artifact's own fidelity (nothing is
  claimed to be enforced beyond the boundary; the net-relation sentence is
  true), so it is not a class-4 REJECT. It is a repairable record defect,
  exactly the calibration of the same-wave CU-130 precedent
  (`reviews/w4-r1/CU-130-…-adabasic/REVIEW.md` F-1: "over-states the *source's*
  conjunct structure for one leg … not a class-4 REJECT; … repairable record
  defect") — REVISE with an exact correction, for campaign consistency.
- No fabricated verification data: VERIFICATION.md's adabasic diagnostic
  matches my own run byte-for-byte (§6).

## 5. License/provenance (blocking) — PASS

Header carries all A1 fields with correct values: unit-id CU-157 (:1),
corpus-row CC-0157 (:2 — manifest verified: "Anastasia yield farming",
"Yield farming / rewards"), source-repo Anastasia-Labs/yieldfarming (:3),
source-commit ec10ce6bbf1c20338c6b786555319aa51fb042e4 (:4 — snapshot path
verified), source-path src/YieldFarming.hs (:5), source-sha256 (:6 — verified),
license MIT (:7 — repo LICENSE verified at the pin; no GPL/AGPL hygiene issue),
purpose spending (:8), base-commit 2c2700dcc… (:9 — verified present), date
2026-09-28 (:10), lane `w4-cu-0157-adabasic` (:11 — campaign convention),
`reviewer: queued` (:12 — correct for a first-round artifact per ABA-24(1):
no earlier CU-157 adabasic review exists; filled only by the controller after
ACCEPT). SOURCE.md is consistent with the header (adabasic section :29-33).

## 6. Parse evidence (blocking) — PASS (A6 confirmed)

Command run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas:82:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Exit 1, diagnostic at 82:1 (`TARGET PlutusV3` — the locked spelling the
pre-lock route rejects, exactly as the style guide's verification protocol
predicts for locked-surface artifacts at this base; the ask's stated first
diagnostic line matches). VERIFICATION.md :23-28 records exit 1, mechanical
state `parse-rejected-route-prelock`, and this same diagnostic line — **my
reproduction matches the on-disk record byte-for-byte.** Since every form is
sanctioned (§2) and the rejection is reproduced and logged, A6 is confirmed:
`accepted-pending-route` is in order once F-1 is corrected.

---

## Findings

### F-1 (REVISE, class 3 record precision; rubric classes 1/4 unaffected) — "reads the datum in every branch" is false for AddRewards

Two places in the artifact assert that the source decodes the farm datum on
every path:

- header :41-44: "The source reads the datum in every branch through the typed
  PYieldFarmDatum, so the DIM below is that boundary: a missing or malformed
  datum rejects before any policy."
- DIM comment :87-88: "Decode the farm datum once, as every source branch
  does; a missing or malformed datum rejects here, in every action."

Reality in the source: `pvalidateYieldFarm` passes the datum to Terminate
(:179, read at :133) and Harvest (:182, fields decoded at :146) but **not** to
AddRewards — `paddYieldFarmRewards` takes no datum argument (:156-157) and is
called without one (:180-181); its `ownInput.datum #== ownOutput.datum`
comparison (:172) reads the *tx-out* OutputDatum fields, never the validator's
datum argument. So for an AddRewards spend the source never forces the datum:
a malformed datum does **not** reject before that policy — the claim
over-states the source's decode boundary for one leg, and correspondingly
mis-derives the justification for placing the eager `DIM` before the dispatch
(the artifact's DIM *does* reject malformed datums on AddRewards — an
acceptance-neutral tightening only because that arm fails closed regardless;
it is covered by the recorded "accepts nothing / strictly stronger" net
relation, not by the "every branch" premise).

Calibration: identical category to the same-wave CU-130 F-1 (header narrative
over-stating the source's structure for one leg; enforced content unaffected)
— REVISE with an exact correction there, REVISE here.

**Exact corrections (comment/record wording only; enforced content, surface,
provenance and parse evidence stand):**

1. Artifact :40-44, replace the second and third sentence with, e.g.:
   "Terminate reads datum.owner (:133) and Harvest decodes all three fields
   (:146), so for those branches the DIM below is the source's decode
   boundary: a missing or malformed datum rejects before any policy.
   AddRewards never receives the datum (:156-157, :180-181); the eager DIM is
   an acceptance-neutral tightening there because the arm fails closed
   regardless. Every policy leg is inexpressible."
2. Artifact :87-88, replace with, e.g.: "Decode the farm datum once; Terminate
   and Harvest decode it in the source (:133, :146) and a missing or
   malformed datum rejects here — for AddRewards (:180-181) this is a
   fail-closed tightening, not a source boundary."
3. Add one LIMITATIONS.md adabasic bullet recording the deviation: "Eager DIM
   datum decode before dispatch: for AddRewards the source never reads the
   datum (:156-157, :180-181) — the artifact rejects malformed datums there
   where the source would not; acceptance-neutral under the fail-closed
   posture (net relation unchanged: accepts nothing)."

### O-1 (observation, non-blocking, for the controller) — corpus-row purpose label broader than the pinned repo

Manifest row CC-0157 reads "Script purpose: Spending + minting", but the
pinned repo contains no minting policy: `grep -rn -i mint` over every `.hs`
file at `ec10ce6bbf1c` returns nothing, and `app/Main.hs` compiles only
`pvalidateYieldFarmW`. The artifact's `purpose: spending` is accurate for the
source of record, no minting policy was dropped, and all five unit artifacts
record spending — so no purpose swap and no dual-purpose recording duty is
triggered (that rule governs dual-purpose *sources*, cf. CU-0010 whose source
genuinely had a mint endpoint and recorded the gap). The CU-084 precedent
records row-vs-file purpose divergences in LIMITATIONS; the adabasic section
here does not mention it (the karda sibling records the purpose-fidelity
reasoning in its header). Recommended, not required: a one-line LIMITATIONS
note that the row's minting half has no on-chain referent at this pin.

---

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` of the artifact, the pinned source, and the locked fixture
   (§0; all match the pins — artifact 4586…, source e088…, fixture 964b…).
2. `_build/install/default/bin/adabasic parse <artifact>` — exit 1, diagnostic
   `…abas:82:1: [ABAS-E2101] TARGET requires a dotted target name` (§6;
   matches VERIFICATION.md byte-for-byte).
3. `git cat-file -t 2c2700dcc…` → commit; `git log --oneline -1` → subject
   verified.
4. Phase 8 authority grep (`PHASE8-DESIGN-ACTIONS.html`) for each form used:
   `TARGET PlutusV3` ×4, `SPENDING CONTEXT Ctx` ×3, `SELECT CASE REDEEMER` ×1,
   `CASE ELSE` ×2, `END SELECT` ×1, `REJECT "unsupported redeemer"` ×1,
   `REJECT "refund is unavailable"` ×1, `USES VestingDatumV1` ×3,
   `DIM ClaimDatum AS VestingDatum = Ctx.Datum` ×2 (§2).
5. Read the source of record in full; printed and checked every cited line
   region (§1, §4); `grep -n pheadSingleton` → definition only, no call sites;
   `grep -rn -i mint` over the pinned repo → zero hits; repo LICENSE read (MIT).
6. Corpus manifest lookups (contracts.jsonl / contract-source-map.jsonl /
   contract-files.jsonl) for CC-0157 — row id, name, use case, purpose label,
   repo, pin (§1, O-1).
7. Artifact sweeps: statement inventory; pre-lock/invented-form grep (zero
   hits); tabs 0; non-ASCII 0; CRLF 0; trailing whitespace 0; >78-column lines
   (only the sha256 pin); `Ctx.*` projections used (statements: `Ctx.Datum`
   only; `Ctx.Signers` in a comment).
8. Convention surveys across all 100 campaign `.abas` artifacts: lane ids
   (`wN-cu-NNNN-adabasic` universal; pilot ids retired), `USES <Name>V1`
   stand-ins (50+), reviewer field values (87 `queued`, 13 queued-with-note).
9. Precedent reads: CU-017 `.abas` in full (ABA-22 DO ladder); CU-110 `.abas`
   in full + its W4-r1 ACCEPT review; CU-130 W4-r1 REVISE review (F-1
   calibration); CU-084 LIMITATIONS :29,:51 (row-purpose disclosure); CU-010
   W4-r1 ACCEPT review (parameter no-relocation + dual-purpose gap recording);
   FC05 `port.abas` (pre-lock surface, for the DON'T contrast); locked fixture
   in full.
10. CU-147 grounding check: `IntersectMBO/plutus-apps/dbafa0ffdc1b/…/Prism/
    StateMachine.hs:51` → `ucAddress :: PaymentPubKeyHash` — the LIMITATIONS
    citation is accurate.

## What I did NOT check

- I did not run `dune build` / `make` or any route other than the prebuilt
  `_build/install/default/bin/adabasic parse` the ask names (forbidden; and
  not needed — the binary existed and ran).
- I did not execute or type-check the artifact against a schema product: no
  `YieldFarmingDatumV1` schema resolves at this base (verified absent), so
  `USES` resolution behavior is untested by me; per campaign law the locked
  surface is judged by sanction (§2), not by route acceptance.
- I did not verify the karda/cardalog/cabol/pascard siblings' content (other
  lanes' reviews); I read only their headers'/LIMITATIONS' purpose statements
  for the O-1 cross-check.
- I did not credit any SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim as
  proof; each was independently re-derived as described above.
- SOURCE.md's campaign-level "90/90 provenance_ok" census figure is a
  controller claim about all lanes; I verified only this unit's pins.

## Verdict

**REVISE — round 1 of ≤2.** Exact corrections: F-1 items 1-3 (comment and
LIMITATIONS wording only). On application of F-1, this artifact is ACCEPT
material with `accepted-pending-route` recording (a6_confirmed is already
true: forms sanctioned §2, rejection reproduced and logged §6). The enforced
content (fail-closed ladder), surface legality, provenance and parse evidence
all stand as-is; nothing in the enforced content needs to change.

Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), 2026-09-28.

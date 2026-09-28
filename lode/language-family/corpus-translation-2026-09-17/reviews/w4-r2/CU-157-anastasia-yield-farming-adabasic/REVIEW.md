# REVIEW — CU-157-anastasia-yield-farming × adabasic (W4, round 2 — FINAL)

**Verdict: ACCEPT (accepted-pending-route).** The single round-1 finding F-1
was applied exactly in all three places; the revision touched only comment and
record wording (git-verified), so the enforced content round 1 approved is
byte-identical; the artifact re-scores PASS on all six rubric classes with
fresh eyes and no new defect found. **A6 determination: CONFIRMED
(a6_confirmed = true)** — every locked-surface form used is
fixture/authority-sanctioned (§2) and the pre-lock parse rejection is
reproduced by me at the current bytes and matches the re-gated on-disk record
byte-for-byte (§6). Per L-5 this round is final: this ACCEPT records the
artifact accepted-pending-route.

- Unit: CU-157-anastasia-yield-farming (corpus row CC-0157, "Anastasia yield
  farming", canonical use case "Yield farming / rewards", repo
  Anastasia-Labs/yieldfarming — manifest/contracts.jsonl and
  manifest/contract-source-map.jsonl both read)
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas`
  (127 lines, read in full; sha256 45f3c7b4… — matches the ask's pin, and
  HEAD == working tree == pin)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); not the author lane
- Review date: 2026-09-28 (campaign record date per ask); session 2026-09-29
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified:
  `git cat-file -t` → commit, subject `review(stage0): accept finite R4 exit
  correction`)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; ACCEPT | REVISE | REJECT; L-5: this second revise round is
  final — a REVISE here would escalate to the controller)
- Bias control (plan §9): translator/reviser self-reports not seen, not
  requested, not reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md
  are controller-assembled; every claim in them I could test was audited
  against reality and none was credited as proof.

---

## 0. Hashes (verified by me, this session)

```
$ shasum -a 256 <artifact> <pinned source> <locked fixture> <round-1 REVIEW.md>
45f3c7b452f30c21d59931aef026b8ae4bbed195fdb7a2302c8aeded1bce7394  …CU-157-….abas
e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08  …YieldFarming.hs
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
872ad0808b802698342eea67e8e1e6c5eab86127ac8aeb0083818378aee51b40  …/w4-r1/…/REVIEW.md
```

Artifact matches the ask's pin (round-1 bytes were 4586…; the change is the
revision itself). Source matches the ask's expected sha and the artifact
header :6. Fixture matches the style-guide pin (`sections/adabasic.md:9`).
Source of record read in full (190 lines). Repo LICENSE at the pin is MIT
("MIT License — Copyright (c) 2023 Anastasia Labs").

## 1. Round-1 corrections — verification on current bytes

Round-1 verdict was REVISE on one finding F-1 (record-precision: the artifact
claimed the source reads the farm datum "in every branch"; the source's
AddRewards branch never receives the datum), with three exact corrections, plus
one non-blocking observation O-1. Item-by-item on the current bytes:

| Round-1 item | Status on current bytes | Evidence |
|---|---|---|
| F-1 corr. 1 — header narrative :40-44 → corrected wording | **applied-exactly** | Artifact :41-47 now reads verbatim "Terminate reads datum.owner (:133) and Harvest decodes all three fields (:146), so for those branches the DIM below is the source's decode boundary: a missing or malformed datum rejects before any policy. AddRewards never receives the datum (:156-157, :180-181); the eager DIM is an acceptance-neutral tightening there because the arm fails closed regardless. Every policy leg is inexpressible." — every factual element re-verified against the source I read in full (:133 `pfield @"credential" # (pfield @"owner" # datum)`; :146 `pletFieldsC @'["owner","lpCS","lpTN"] oldDatum`; :156-158 `paddYieldFarmRewards` type has no datum argument; :180-181 call site passes none) |
| F-1 corr. 2 — DIM comment :87-88 → corrected wording | **applied-exactly** (em-dash spelled ASCII `--`, which the artifact's 0-non-ASCII hygiene — itself a round-1-verified virtue — requires; round-1's wording was indicative "e.g.") | Artifact :90-93: "Decode the farm datum once; Terminate and Harvest decode it in the source (:133, :146) and a missing or malformed datum rejects here -- for AddRewards (:180-181) this is a fail-closed tightening, not a source boundary." |
| F-1 corr. 3 — new LIMITATIONS.md adabasic bullet recording the eager-DIM deviation | **applied-exactly** (verbatim, em-dash included — markdown file, no ASCII constraint) | LIMITATIONS.md :53: "Eager DIM datum decode before dispatch: for AddRewards the source never reads the datum (:156-157, :180-181) — the artifact rejects malformed datums there where the source would not; acceptance-neutral under the fail-closed posture (net relation unchanged: accepts nothing)" |
| O-1 — LIMITATIONS note that the row's "Spending + minting" minting half has no on-chain referent | **not-applied** — round-1 marked it "Recommended, not required"; non-blocking, carried forward as observation O-1 below | LIMITATIONS adabasic section :47-58 contains no row-purpose note; my own `grep -rn -i mint` over every `.hs` at the pin returns zero hits, and `app/Main.hs:12` compiles only `pvalidateYieldFarmW` — the artifact's `purpose: spending` (:8) is accurate for the source of record |

Revision scope, git-verified: `git show 2059ebb15 -- <artifact>` filtered for
`^[+-]` lines that are not comment/blank/file-marker lines returns **nothing**
— the revision commit touched only apostrophe-comment and blank lines; the 18
enforced statements are byte-identical to what round 1 approved (TARGET moved
:82 → :85 only because the corrected header is three lines longer). Working
tree is clean for the unit directory and HEAD:artifact sha == working-tree
sha == ask pin.

## 2. Fidelity (blocking) — PASS

Source (read in full, 190 lines): Plutarch spending validator
`pvalidateYieldFarmW` (:183-189) parameterized by batcherCS/batcherTN,
dispatching a three-constructor indexed redeemer — Terminate=0 /
HarvestRewards{ownIndex}=1 / AddRewards{ownIndex,authIndex}=2 (:80-91,
:177-182) — over datum `YieldFarmingDatum {owner :: Address, lpCS, lpTN}`
(:49-53). Every policy-bearing element is either traced to an expressible
boundary or recorded as a gap in LIMITATIONS.md (adabasic :47-58), and every
source-line citation in the artifact's comment block was re-checked against
the file (all accurate this round — the F-1 narrative is corrected):

| Source element | Disposition | Record |
|---|---|---|
| Terminate signer leg: owner credential must be `PPubKeyCredential` with hash in signatories; script credential fails (:129-134; incomplete `pmatchC` :133) | GAP (no address→credential projection), arm fails closed; owed policy stated artifact :98-102 | LIMITATIONS :48 |
| Harvest: own input via `ptryOwnInput` outRef scan (:109-117, :142-144), output at ownIndex (:145), same address + byte-identical datum (:153), owner-signs (:149-152) | GAP (no input/output access, no iteration, no credential projection), arm fails closed; owed policy stated :105-109 | LIMITATIONS :49,:52 |
| AddRewards: correctIdx outRef equality (:164, :171), datum/address preserved + strict Value `<` + unique-token count ≤ 5 (:172, `pcountOfUniqueTokens` :37-47), batcher `pvalueOf == 1` at authTokenIndex (:173) | GAP (no indexed reads, no value predicates, no counting), arm fails closed; owed policy stated :112-118 | LIMITATIONS :49-51 |
| Redeemer payload fields ownIndex/authIndex | GAP — bare `SELECT CASE` variant selection only (ABA-20 row 2); CASE labels are the exact source constructor names | LIMITATIONS :54 |
| Validator parameters batcherCS/batcherTN (:183-184) | GAP — not relocated into the datum (ABA-24(3) set aside with justification: every consuming leg inexpressible; no CONST spelling exists, ABA-16/FAM-2), disclosed artifact :59-63 | LIMITATIONS :47 |
| Datum decode boundary → `DIM FarmState AS YieldFarmingDatum = Ctx.Datum` (:94) | Expressible shell; accurate for Terminate (:133) and Harvest (:146); the AddRewards deviation is now correctly recorded as an acceptance-neutral tightening | Artifact :41-47, :90-93; LIMITATIONS :53 |
| Dead helper `pheadSingleton` (:124-127) | Not translated — verified dead by me: `grep -rn pheadSingleton` over the pinned repo returns only :124-125 (definition), no call sites | LIMITATIONS :56 |
| `lpCS`/`lpTN` never dereferenced (bound :146, zero policy reads — verified: only occurrences in src/YieldFarming.hs are :51-52, :64-65, :146) | Kept in stand-in schema for shape fidelity, disclosed | Artifact :18-19, :79-82; LIMITATIONS :58 |
| Owner kept Address-typed (not flattened to PaymentKeyHash) | Judgment call disclosed with grounding I verified: `ucAddress :: PaymentPubKeyHash` at Prism `StateMachine.hs:51` (pinned corpus, IntersectMBO/plutus-apps/dbafa0ffdc1b) — CU-147's flattening applied to a genuinely PaymentPubKeyHash-typed field; this source's owner is `Address` and both signer legs fail on script credentials (:133, :150-152) | LIMITATIONS :58 |
| Wrapper `punsafeCoerce` + `pif … perror` (:184-189) | Boundary described accurately artifact :14-15 | — |

- Net acceptance relation stated and accurate: "this validator accepts
  nothing … must not be deployed in the source's place" (artifact :69-74,
  LIMITATIONS :55) — verified against the statement inventory: all three CASE
  arms plus `CASE ELSE` are `REJECT` (:103, :110, :119, :124).
- Purpose never swapped: artifact records `purpose: spending` (:8); the
  source of record is a spending validator only (PValidator :183; both
  purpose matches are `PSpending`, :142/:166; zero mint occurrences in the
  pinned repo; `app/Main.hs:12` compiles only `pvalidateYieldFarmW`). The
  manifest row's "Spending + minting" label is broader than the pinned repo —
  no minting policy exists to translate or drop, so the ask's dual-purpose
  recording rule (which governs dual-purpose *sources*) is not triggered;
  round-1 O-1 adjudication stands, carried as non-blocking observation below.

## 3. Surface legality (blocking) — PASS

Complete statement inventory (all non-comment, non-blank lines): 18 statements
— `CONTRACT FamilyAnastasiaYieldFarming` (:84) / `TARGET PlutusV3` (:85) /
`USES YieldFarmingDatumV1` (:86) / `VALIDATOR YieldFarm` (:88) / indented
`SPENDING CONTEXT Ctx` (:89) / `DIM FarmState AS YieldFarmingDatum =
Ctx.Datum` (:94) / `SELECT CASE REDEEMER` (:96) / `CASE Terminate|
HarvestRewards|AddRewards` (:97,:104,:111) + `CASE ELSE` (:120) / four
`REJECT "…"` (:103,:110,:119,:124) / `END SELECT` (:125) / `END VALIDATOR`
(:126) / `END CONTRACT` (:127). Each sanctioned:

- `TARGET PlutusV3`, `USES <module>`, `CONTRACT … END CONTRACT`, `VALIDATOR` +
  indented `SPENDING CONTEXT Ctx` + `END VALIDATOR`, `DIM … As … = Ctx.Datum`
  — locked fixture `test/family/locked_fc01/family_vesting_claim.abas:1-7,14-15`
  (ABA-01/03/04/07); each form grep-attested in the Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html` this session: `TARGET PlutusV3` ×4,
  `SPENDING CONTEXT Ctx` ×3, `USES VestingDatumV1` ×3, `DIM ClaimDatum AS
  VestingDatum = Ctx.Datum` ×2, `END VALIDATOR` ×1, `END CONTRACT` ×2.
- `SELECT CASE REDEEMER` / `CASE <label>` / `CASE ELSE` / `END SELECT` /
  `REJECT "…"` — LD-A4 supplemental example, grep-attested in the authority
  this session: `SELECT CASE REDEEMER` ×1, `CASE ELSE` ×2, `END SELECT` ×1,
  `REJECT "unsupported redeemer"` ×1, `REJECT "refund is unavailable"` ×1
  (the CASE-ELSE message is authority-verbatim); ABA-06/ABA-12. The
  module-name → type-name pattern (`YieldFarmingDatumV1` →
  `YieldFarmingDatum`) mirrors the fixture's `VestingDatumV1` →
  `VestingDatum`.
- `USES YieldFarmingDatumV1` stand-in module: no schema product resolves at
  this base; the campaign stand-in convention (`<Name>V1`) is uniform — I
  re-surveyed `USES` lines across the corpus-idiomatic tree this session:
  52 distinct `*V1` stand-ins (e.g. `VestingDatumV1` ×6, `EscrowDatumV1` ×3,
  `ConfigV1` ×3); disclosed in the artifact's schema note :76-82. Precedents:
  CU-017 (`EscrowDatumV1`), CU-110 (`PoolDatumV1`, W4-r1 ACCEPT — its header
  and ladder re-read this session).
- No pre-lock or invented forms: my sweep for `\bWITH\b|\bMATCH\b|\bWHEN\b|
  TRANSACTION_|CONST|FUNCTION|FOR EACH|WHILE|\bDO\b|GOTO|\bREM\b|\*>|//|%|
  IMPORT|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|Cardano\.` returns
  **zero hits outside comments**. The only context projection used in a
  statement is `Ctx.Datum` (:94); the single `Ctx.Signers` occurrence (:100)
  is inside a comment. Not a FC04 minting-shell case: spending-only artifact,
  no mint forms, no pragma.
- Byte hygiene re-verified after the revision: 0 tabs, 0 non-ASCII
  (`LC_ALL=C grep -c '[^ -~]'` → 0), 0 CRLF, 0 trailing whitespace, one
  statement per line, 4/8/12-space indent ladder (ABA-18). Only >78-column
  line is the sha256 pin (:6, 81 chars) — campaign-universal.
- The route's rejection is at the locked `TARGET PlutusV3` spelling (:85) —
  the fixture's own spelling (fixture :2); the pre-lock route demands a
  dotted target (ABAS-E2101). Per campaign law this is evidence, not a
  defect.

## 4. Idiomaticity (quality) — PASS, no findings

Structure, naming and layout read as the canonical house style, re-checked
against live precedents this session: `Family<Unit><Phrase>` contract
(`FamilyAnastasiaYieldFarming`, ABA-17), one PascalCase validator
(`YieldFarm`), `Ctx`, `FarmState`, the SELECT-4/CASE-8/REJECT-12 ladder is
byte-pattern-identical to the W4-r1 ACCEPTed CU-110 (:84,:85,:91 of that
artifact) and CU-017 (:48,:57,:63), one distinct lowercase `REJECT` message
per inexpressible leg plus the authority-verbatim `"unsupported redeemer"`
CASE ELSE, ABA-22 rung (b) posture with the authorization rationale stated
(:65-67). Provenance block keys, order and lowercase spelling match CU-110's
header exactly; lane id `w4-cu-0157-adabasic` follows the `wN-cu-NNNN-adabasic`
convention (18 w4 lane ids counted this session, matching the 18 W4 lanes).
No non-idiomatic-but-legal construct found.

## 5. Honesty (blocking) — PASS

Every testable claim re-audited against reality:

- sha pins true (§0); `purpose: spending` true; "this validator accepts
  nothing" true (all four paths REJECT); "must not be deployed in the
  source's place" true; "strictly stronger" true under fail-closure.
- Every source-line citation in the revised comment block re-checked against
  the file I read in full (:37-47, :49-53, :80-91, :109-117, :124-127,
  :129-134, :133, :136-154, :142, :145, :146, :149-152, :153, :156-158,
  :160-175, :164, :166, :171-173, :177-182, :183-189) — **all accurate,
  including the corrected F-1 narrative** (the previous over-claim is gone;
  the AddRewards no-datum fact at :156-158/:180-181 is now stated correctly
  in both places and in LIMITATIONS :53).
- LIMITATIONS adabasic claims all verified: parameters (:47), credential
  projection (:48), input/output/index/iteration (:49), out-ref (:50), value
  predicates (:51), raw-datum equality (:52), eager-DIM deviation (:53, new),
  payload (:54), net relation (:55), pheadSingleton dead code (:56 — grep
  re-verified), Address-typed owner rationale + CU-147 grounding (:58 —
  Prism `StateMachine.hs:51` re-verified), "parse route NOT run by this lane"
  (:58, honest not-run disclosure; the controller-owned VERIFICATION.md is
  the record, which I reproduced §6).
- VERIFICATION.md adabasic (:23-28) records exit 1, mechanical state
  `parse-rejected-route-prelock` with the annotation "re-gated post
  w4-r1-revise 2026-09-28", and diagnostic at **:85:1** — the current line
  number, i.e. the gate was honestly re-run on the revised bytes rather than
  left stale at round-1's :82:1. My reproduction matches it byte-for-byte
  (§6). No fabricated verification data anywhere.
- No over-stated fidelity, no missing limitation found this round.

## 6. Parse evidence (blocking) — PASS (A6 confirmed)

Command run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.abas:85:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Exit 1, diagnostic at 85:1 (`TARGET PlutusV3` — the locked spelling the
pre-lock route rejects, exactly as the style guide's verification protocol
predicts for locked-surface artifacts at this base). **Note on the ask's
stated `:82:1`:** that is the round-1 (pre-revision) line number; the
revision's corrected header is three lines longer, moving `TARGET` to :85.
The on-disk VERIFICATION.md was re-gated and correctly records :85:1 — my
reproduction matches the on-disk record byte-for-byte. Since every form is
sanctioned (§3) and the rejection is reproduced and logged, A6 is confirmed.

---

## Findings

None blocking.

### O-1 (observation, non-blocking, carried from round 1, unchanged) — corpus-row purpose label broader than the pinned repo

Manifest row CC-0157 reads "Script purpose: Spending + minting", but the
pinned repo contains no minting policy: my `grep -rn -i mint` over every
`.hs` file at `ec10ce6bbf1c` returns zero hits and `app/Main.hs:12` compiles
only `pvalidateYieldFarmW`. The artifact's `purpose: spending` is accurate
for the source of record; no purpose swap; the dual-purpose recording rule
governs dual-purpose *sources* and is not triggered. Round 1 recommended
(not required) a one-line LIMITATIONS note that the row's minting half has no
on-chain referent; it was not added — acceptable, since it was explicitly
optional, the enforced records are accurate without it, and the karda
sibling's records carry the reasoning. Remains a controller option, not a
defect.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` of the artifact, pinned source, locked fixture, round-1
   REVIEW.md (§0; artifact 45f3… = ask pin; source e088…; fixture 964b…;
   round-1 dossier 872a…).
2. `_build/install/default/bin/adabasic parse <artifact>` — exit 1,
   diagnostic `…abas:85:1: [ABAS-E2101] TARGET requires a dotted target name`
   (§6; matches the re-gated VERIFICATION.md byte-for-byte; ask's :82:1 is
   the pre-revision line number).
3. `git cat-file -t 2c2700dcc…` → commit; `git log --oneline -1` → subject
   verified. `git status --short <unit dir>` → clean; HEAD:artifact sha ==
   working-tree sha == ask pin.
4. Revision-scope proof: `git show 2059ebb15 -- <artifact>` with comment/
   blank/file-marker lines filtered out → zero remaining diff lines (only
   comments and blank lines changed; enforced statements byte-identical to
   round 1).
5. Phase 8 authority grep (`PHASE8-DESIGN-ACTIONS.html`) for each form used:
   counts listed in §3 (all ≥1).
6. Locked fixture read in full; style guide `sections/adabasic.md` read in
   full (rule ids ABA-01..ABA-24, LD-A3/LD-A4, FAM-2 cited accordingly).
7. Source of record read in full (190 lines); every artifact/LIMITATIONS
   citation printed and checked (§2, §5); `grep -rn pheadSingleton` →
   definition only; `grep -rn 'lpCS\|lpTN'` → declarations/record/binding
   only, zero dereferences; `grep -rn -i mint` → zero hits;
   `grep PSpending|PValidator` → :142/:166/:183; `app/Main.hs:12` compile
   line; repo LICENSE head (MIT).
8. Corpus manifest lookups (`manifest/contracts.jsonl`,
   `manifest/contract-source-map.jsonl`) for CC-0157 — row id, name, use
   case, purpose label, repo (§2, O-1).
9. Artifact sweeps: statement inventory (§3); pre-lock/invented-form grep →
   zero hits outside comments; tabs 0; non-ASCII 0; CRLF 0; trailing
   whitespace 0; >78-column lines → only the sha256 pin (:6, 81 chars);
   `Ctx.*` census → statements use `Ctx.Datum` only, `Ctx.Signers` in a
   comment.
10. Convention surveys: `USES` stand-ins across the corpus-idiomatic tree
    (52 distinct `*V1`); w4 lane ids (18); precedent re-reads: CU-110
    `.abas` header + SELECT/CASE/REJECT ladder (W4-r1 ACCEPT), CU-017 reject
    ladder; CU-147 grounding — Prism `StateMachine.hs:48-54` printed:
    `ucAddress :: PaymentPubKeyHash` (LIMITATIONS :58 citation accurate).

## What I did NOT check

- I did not run `dune build` / `make` or any route other than the prebuilt
  `_build/install/default/bin/adabasic parse` the ask names (forbidden; the
  binary existed and ran).
- I did not execute or type-check the artifact against a schema product: no
  `YieldFarmingDatumV1` schema resolves at this base (the stand-in
  convention is uniform across 52 campaign modules); per campaign law the
  locked surface is judged by sanction (§3), not by route acceptance.
- I did not verify the karda/cardalog/cabol/pascard siblings' content (other
  lanes' reviews); I read only the shared unit records (SOURCE.md,
  VERIFICATION.md) where they concern the adabasic gate.
- I did not credit any SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim as
  proof; each was independently re-derived as described above.
- SOURCE.md's campaign-level "90/90 provenance_ok" census figure is a
  controller claim about all lanes; I verified only this unit's pins.

## Verdict

**ACCEPT — round 2 of 2 (FINAL).** Round-1 F-1 applied exactly in all three
places; revision scope git-verified comment-only; all six rubric classes PASS
on fresh inspection; no new defect; A6 confirmed with the rejection
reproduced and logged. The artifact is recorded **accepted-pending-route**
(a6_confirmed = true and the base-commit route rejects the locked surface, as
evidence). O-1 remains an optional controller note, not a defect.

Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), 2026-09-28.

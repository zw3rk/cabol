# Senior review — CU-157-anastasia-yield-farming x pascard (W4 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; route parses the artifact clean, so this is a
plain ACCEPT, not accepted-pending-route)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-28. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.pascard`
- Source of record: `repositories/Anastasia-Labs/yieldfarming/ec10ce6bbf1c/src/YieldFarming.hs`
  (corpus root), read in full (190 lines).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of the source
traced to the artifact or to a LIMITATIONS entry. I verified each header line-citation
against the source myself:

- Redeemer ABI: source `makeIsDataIndexed` pins Terminate=0, HarvestRewards=1,
  AddRewards=2 (`YieldFarming.hs:86-91`); artifact enum
  `type YieldFarmAction = (Terminate, HarvestRewards, AddRewards);` (artifact:140)
  keeps source declaration order (:81-83) — first-declared-is-Constr-0 (PAS-18) lands
  every constructor on its source wire position; no shift, no drop. Payloads
  ownIndex/authIndex dropped — recorded (LIMITATIONS.md pascard section, line 30).
- Terminate (`:129-134`): source = owner pkh ∈ signatories (`pelem # ownerPkh #
  txInfo.signatories`, :134). Artifact:144 `require Context.Tx.SignedBy(Datum.owner);`
  — equal on the surface's datum domain. Faithful.
- HarvestRewards (`:136-154`): signedByOwner conjunct (:149-152) translated
  identically (artifact:148); correctOutput conjunct (:144-145, :153 — outputs[ownIndex]
  address+datum equality vs own input) inexpressible (no output-by-index, no
  cross-output equality — PAS-12/PAS-13/PAS-15(6)/(8)) and recorded as residual
  fail-open (LIMITATIONS line 31), with the bounded-by-Terminate-class argument stated
  and logically sound (owner-signed non-continuing spends are exactly the class the
  source's own Terminate branch admits for the same signer, :129-134 demands nothing
  about outputs).
- AddRewards (`:156-175`): all five conjuncts verified inexpressible and recorded
  (LIMITATIONS line 32): correctIdx (:164, :171), hasAuth (:173), datum/address
  equality + strict value growth + countOfUniqueTokens<=5 (:172, :37-47). Branch is
  load-bearing with no signer in the source (my grep: :161 binds no `signatories`),
  so fail-closed per PAS-19(b) via `require Context.Tx.SignedBy(nobody)` (artifact:152)
  with the 56-zero const — the CU-103/CU-106 mechanism, PAS-21(3).
- Datum: owner kept as PaymentKeyHash — the source's only on-chain use is the
  pubkey-credential hash (:133-134, :150-152; PScriptCredential → perror has no carrier
  in the surface's datum domain); recorded coarsening (LIMITATIONS line 33), CU-145
  precedent confirmed (`CU-145-...pascard:26` "an Address, the same nominal
  coarsening"). lpCS/lpTN: my own grep shows occurrences only at :51-52, :64-65, :146
  (bound, never dereferenced) and no CurrencySymbol/TokenName field type is declarable
  (PAS-15(10)) — drop recorded (LIMITATIONS line 34), nothing fabricated.
- Validator parameters batcherCS/batcherTN (:183-189): dropped per the CU-152 rule
  (verified in `CU-152-...pascard:17-23`: no parameterized validator on the surface;
  neither hex-literal fabrication nor PaymentKeyHash misrepresentation) — recorded
  (LIMITATIONS line 29).
- Dead/unused source code: pheadSingleton (:124-127, my grep: definition only, never
  called), validRange/referenceInputs (:161, bound never read), pcountOfUniqueTokens
  and ptryOwnInput whose every use sits in inexpressible legs — all recorded
  (LIMITATIONS lines 32, 36); no validity fence invented (PAS-10).
- Purpose: spending preserved (A9). Both purpose-reading branches match PSpending
  (:142, :166); the pinned commit contains no minting policy anywhere (repo-wide grep
  for `MintingPolicy|minting|mkPolicy|mintPolicy` returned nothing; src/ has only
  YieldFarming.hs and Utils.hs, and Utils.hs has no mint content), so the catalogue
  row's "Spending + minting" annotation is unrealized at this pin and the single
  `purpose spending` triggers no dual-purpose recording duty. Checked and cleared.
- Net acceptance relation stated per branch in the header (neither weaker nor
  stronger; Terminate equal, Harvest weaker-bounded, AddRewards strictly stronger with
  disclosed liveness loss) — satisfies PAS-19's net-relation sentence requirement.
- The one added literal (56-zero const) is a disclosed instantiation placeholder
  (PAS-21(3)), not represented as a source value.

### 2. Surface legality (blocking) — PASS

Every construct sanctioned; no invented syntax; no cross-language leakage; no
shell hybridization:

- Shell: PAS-17(2) params-before-purpose, no era clause — `program AnastasiaYieldFarming;`
  / `params Context` / `purpose spending` / `const` / `type … record` / `type A = (…)` /
  `begin … end.` (artifact:133-156). Const-before-type ordering precedented in
  accepted W-batch siblings (`CU-103-...pascard:133-135`, `CU-145-...pascard:146-150`);
  PAS-17(2) sanctions "optional `const` or `type` declarations" in this position.
  No `plutus v3`, `uses`, `var`, or `as` downcast is spliced in (no hybrid).
- Case dispatch: PAS-06 exact — bare constructor labels, `begin…end` per branch,
  non-final branches `end;` (artifact:146,150), final branch bare `end` (artifact:154),
  case closes bare `end` (artifact:155), program `end.` (artifact:156); matches
  `FC05-vault-claim-cancel/pascard/vault.pascard:15-26` shape exactly.
- Forms: `Context.Tx.SignedBy(Datum.owner)` (FC01-claim:8 / FC05:16 route form),
  typed hex `const …: PaymentKeyHash = "<56 lowercase hex>"` (PAS-08, FC02:3; length
  verified 56 by awk), datum record + action enum (PAS-04, FC01:3-6 / FC05:13),
  bare `accept` (PAS-07).
- Locked fixture (`test/family/locked_fc01/family_vesting_claim.pascard`) read to
  distinguish the two registers — the artifact uses only route-register forms, which
  is what its parsed-clean gate reflects. Phase 8 authority grepped: "PasCard stays
  Pascal-shaped. Types live in a Pascal type section." — consistent.
- The wave's known v3-pragma-plus-mint-forms failure mode does not apply (spending
  artifact, no era clause, no FC04 mint forms).

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the canonical FC05 vault example: same clause order, same dispatch shape,
same guard idiom. Naming per PAS-14: PascalCase program name derived from the unit
slug (`AnastasiaYieldFarming`), PascalCase types (`YieldFarmingDatum`,
`YieldFarmAction`), lowercase field `owner`, lowercase const `nobody`, lowercase
keywords, bare lowercase-hex hash literal. The two identical owner-signature branches
are required by PAS-06 (one branch per action, exhaustive) and preserve the ABI — not
a redundancy defect. No deviations from accepted same-batch conventions found.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited true:

- sha256 claims verified by my own runs (see checks).
- LIMITATIONS pascard section lines 29-37: each entry re-verified against the source
  (greps listed under class 1); the lane's uncertainty note candidly flags the
  Harvest PAS-19(a)-vs-(b) judgment call rather than hiding it.
- VERIFICATION.md pascard entry (exit 0 / parsed-clean / `name: AnastasiaYieldFarming`)
  reproduced exactly by my own parse run.
- SOURCE.md: purpose spending confirmed in the artifact header (artifact:126,135);
  source sha256 confirmed; no overstated fidelity anywhere — the header claims a
  mixed net relation, weaker on one branch and stronger on another, and says so.
- LIMITATIONS discloses "Parse gate not run by this lane" honestly; the controller's
  VERIFICATION.md carries the actual run.

### 5. License/provenance (blocking) — PASS

Header block (artifact:119-130) carries all A1 fields, each verified: unit-id
CU-157-anastasia-yield-farming, corpus-row CC-0157 (matches
`catalogue/tables/contract_catalogue.csv:158`), source-repo Anastasia-Labs/yieldfarming,
source-commit ec10ce6bbf1c20338c6b786555319aa51fb042e4, source-path src/YieldFarming.hs,
source-sha256 e088f24e… (verified), license MIT (matches catalogue row), purpose
spending, base-commit 2c2700dcc… (matches campaign pin), date 2026-09-28,
lane w4-cu-0157-pascard (consistent with w4-cu-NNNN-pascard siblings CU-103:126,
CU-110:93, CU-145), reviewer `queued` — correct for a round-1 artifact (no
reviewer-id suffix expected). Header form `(**) … *)` per PAS-02.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate for pascard: command, exit 0, mechanical
state parsed-clean, first diagnostic `name: AnastasiaYieldFarming`. I reproduced it:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.pascard
name: AnastasiaYieldFarming
params: [Context]
body: [case]
EXIT: 0
```

Since the artifact parses clean on the route register, A3 is judged by sanction
(style-guide registers + PAS rules, confirmed above), not by route acceptance.

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned
(PAS-01..PAS-21 route register, FC00-FC07 shapes, PAS-17(2) shell), and there is no
parse failure to reproduce — the route accepts the artifact (exit 0). Plain ACCEPT.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact → `d45f5c50e8140ff90c8686da0f5223a10616b9cf85bf361af2b2b6254a449163` (matches the ask).
2. `shasum -a 256` on the corpus source → `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08` (matches the expected pin).
3. Full read of `src/YieldFarming.hs` (190 lines); every header line-citation in the artifact checked against it.
4. `grep -n "pheadSingleton\|lpCS\|lpTN\|validRange\|referenceInputs\|signatories"` on the source — confirms dead-code and never-dereferenced claims (:51-52/:64-65/:146, :124-125, :161, and that AddRewards binds no signatories).
5. Parse gate (command above) — exit 0, first diagnostic reproduced.
6. Corpus catalogue row read: `catalogue/tables/contract_catalogue.csv:158` and `.jsonl:157`.
7. Repo-wide grep `MintingPolicy|minting|mkPolicy|mintPolicy` under the pinned repo — no matches (purpose question cleared).
8. Style-guide cross-check of every construct against `sections/pascard.md` PAS-01..PAS-21.
9. Precedent reads: `CU-019-...pascard:37-44` (shell 2 + 56-zero const), `CU-103-...pascard:130-160` (nobody fail-closed mechanism, const→type order), `CU-106-...pascard` (nobody), `CU-145-...pascard:138-175` + `:26` (Address coarsening, const-before-type, PAS-19(a) Cancel posture), `CU-112-...pascard:7-9` (resolve_datum_unsafe datum-binding reading), `CU-152-...pascard:17-23` (parameter-drop rule).
10. Canonical exemplars read: `FC05-vault-claim-cancel/pascard/vault.pascard` (full), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (full), `FC00` shell via style guide.
11. `awk` length check: the const's hex literal is 56 characters, lowercase.
12. `grep -io "pascard[^<]*"` on the Phase 8 authority HTML (PasCard shape items located; not read in full).

## What I did NOT check

- No execution of the artifact on any evaluator (plutus/CEK/pluc) — out of scope and
  the corpus is never executed; the parse gate is the only mechanical check named.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were not read — hard law; lane-id
  consistency was established from sibling artifacts instead.
- The translator self-report was neither requested nor reconstructed (bias control);
  SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, credited as
  proof only where I re-verified them myself.
- Non-pascard sibling artifacts (.cabol/.abas/.karda/.clog) were not fidelity-audited
  (each has its own review); they were read only as precedent/convention context.
- The corpus repo's git object state beyond the pinned file's sha256 (the file hash is
  the pin the rubric names).
- waves/W4-selection.md and the campaign plan file were not read; the rubric file was
  the scoring authority.
- Same-wave siblings (CU-145, CU-152) were treated as convention context only; every
  mechanism the artifact relies on is independently pinned by the style guide
  (PAS-17(2), PAS-18, PAS-19, PAS-21(3)) or by pilot artifacts (CU-019), so no verdict
  rests on an unreviewed same-wave precedent.

## Findings

None. Zero findings across all six classes.

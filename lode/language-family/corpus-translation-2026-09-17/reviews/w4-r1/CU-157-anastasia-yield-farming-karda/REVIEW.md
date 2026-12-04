# Senior review — CU-157-anastasia-yield-farming × karda (W4 round 1)

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit route rejects the locked surface)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-28; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-157-anastasia-yield-farming/CU-157-anastasia-yield-farming.karda` (sha256 `de3fe1fd2e232807c100d735b9f5138c22b24b47802ce2031ea6c3d339604925`, verified by me — matches the ask).
- **Source of record:** `repositories/Anastasia-Labs/yieldfarming/ec10ce6bbf1c/src/YieldFarming.hs` (sha256 `e088f24e9b0371e74405c21b303eb328b3789bc03225364014e77397c998db08`, verified by me — matches the ask; full file read, 190 lines).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

I read the whole Haskell source and audited every source-line citation in the
artifact header and the policy-body comments. All verified accurate:

- Datum `YieldFarmingDatum` owner/lpCS/lpTN at source :49-53, constructor 0 at
  :56; lpCS/lpTN bound at :146 and never read (only `datum.owner` :147 in
  Harvest; only `pfield @"owner"` :133 in Terminate) — the artifact's
  "carried but never consumed" claim is exact (`grep` of helper/field call
  sites confirms).
- Redeemer tags Terminate 0 / HarvestRewards 1 / AddRewards 2 with
  ownIndex/authIndex payloads at :80-91 — exact.
- Terminate leg (:129-134): pubkey-credential match :133 (script credential
  errors — incomplete `pmatchC` on `PPubKeyCredential`), signatory membership
  :134, no output/value constraint — exact.
- Harvest leg (:136-154): own-input recovery via PSpending purpose :142 +
  `ptryOwnInput` :109-117 (perror on absent :117); output at redeemer
  ownIndex :145; address + raw-datum preservation :153; owner signature with
  script-credential error :149-152 — exact.
- AddRewards leg (:156-175): correctIdx :164/:166/:171; output at ownIndex
  :169 preserving raw datum, strict whole-Value increase, address kept, ≤5
  distinct assets via `pcountOfUniqueTokens` :37-47 (per-currency token-map
  lengths summed) capped at :172; `hasAuth` = exactly 1 of batcherCS/batcherTN
  at input authTokenIndex :173 — exact.
- Wrapper `pvalidateYieldFarmW` :183-189 with `punsafeCoerce` :186-188 —
  exact; the decode-boundary deviation is recorded (LIMITATIONS karda, and
  header lines 59-62).
- Purpose is spending throughout (only PSpending matched :142/:166) — never
  swapped.
- `pheadSingleton` :124-127 defined and never called (grep-verified) — dead
  code, no policy, correctly not translated and recorded.

Posture: the whole policy is inexpressible on the locked surface (redeemer
dispatch KRD-15(4); input/output indexing, value ordering, per-asset counting,
raw output-datum equality, batcher-token lookup KRD-15(5)/(6)). The
fail-closed `0b` (KRD-17(b)) is sound: a redeemer-blind policy must hold for
every redeemer, and the one sanctionable-looking conjunct (owner signature)
would admit owner-signed AddRewards spends without batcher auth or the
value-growth obligations — spends the source refuses (the artifact's header
argument, lines 63-80; the Terminate/AddRewards conjunct sets are disjoint:
Terminate = {owner-sig}, AddRewards = {correctIdx, hasAuth, correctOutput}).
No silent simplification: the non-stated legs are argued in the header, stated
as obligations in the policy comments (artifact lines 132-150), and recorded
in LIMITATIONS.md. The required net acceptance relation sentence ("strictly
stronger — rejects every transaction; accepts nothing the source accepts and
nothing it rejects") is present in both header (lines 85-91) and LIMITATIONS
— and it is accurate.

### 2. Surface legality (blocking) — PASS

The code surface is exactly the locked fixture skeleton (`test/family/
locked_fc01/family_vesting_claim.karda:1-16`, whose sha256 I verified as
`ad279f33…d0b6153` matching the style guide):

- `imports:`PlutusV3`YieldFarmingDatumV1;` (artifact:124) = fixture:2 form.
- `yieldFarmLogic:{[tx;datum] … 0b };` (artifact:131-152) = fixture:3-7
  policy-lambda form; `0b` is a Boolean atom (KRD-04 result type; KRD-07).
- `compiledValidator:PlutusV3.spendingValidator[YieldFarmingDatumV1.
  YieldFarmingDatum; yieldFarmLogic];` (artifact:158-161) = fixture:10-13;
  qualified datum reference per KRD-14; the datum shape is NOT redeclared
  inline (KRD-14 DO).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (artifact:164) = fixture:16 (KRD-05).
- Grep sweep found no pre-lock or cross-language forms: no percent comments,
  no `plutus: v3` preamble, no `on Tag:` dispatch, no dot-path code, no
  if/then/else, no relational algebra (the only `datum.owner`/`tx.` hits are
  inside slash comments describing the Haskell source). All comment lines are
  slash comments at line start or after whitespace (KRD-02). No mint forms,
  so the FC04 minting-shell caveat does not apply. No fabricated literal
  (KRD-12), no invented syntax.

### 3. Idiomaticity (quality) — PASS

The artifact reads like the fixture and like accepted precedent: the
comment-documented `0b` posture matches the accepted pilot CU-019 karda
(lines 43-61, dated 2026-09-22, pilot wave named in the ask's precedent
list), and the parameter-relocation exposition matches the accepted W1
CU-154 / W2 CU-094 precedent style ("travel as constrType fields of the
decoded spending datum beside the source datum fields"). Naming per KRD-11
(`yieldFarmLogic`, `compiledValidator`). Non-finding observation, considered
and dismissed: the datum record's full five-field shape (owner, lpCS, lpTN +
relocated batcherCS, batcherTN) is composed from two header passages (lines
93-105 and 107-122) rather than restated as one list — the same two-passage
exposition as accepted CU-094 (W2), so it is campaign-idiomatic, not a
deviation.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (karda section) audited:

- Source sha256, repo pin, path, license MIT (LICENSE file in the corpus
  snapshot reads "MIT License Copyright (c) 2023 Anastasia Labs"), corpus row
  CC-0157 (manifest `contract-files.jsonl` maps CC-0157 to this repo/commit)
  — all verified.
- All 15 LIMITATIONS karda entries cross-checked against my source read;
  none overstated. The lane honestly recorded that it ran no route ("No
  syntax route run … accepted-pending-route (A6)"), and the controller's
  VERIFICATION.md carries the actual run — no fake verification data.
- The five sibling artifacts named in SOURCE.md exist in the unit directory
  (ls-verified).
- Relocation judgment (KRD-19(3) default + CU-154 "used parameters" over
  CU-142's unused-at-boundary exception) is disclosed with its reasoning and
  is correct here: `hasAuth` :173 consumes the batcher identity.

### 5. License/provenance (blocking) — PASS

Header block complete and correct (artifact:1-12): unit id, corpus row CC-0157,
repo, commit, path, source sha256, license MIT, purpose spending, base commit,
date 2026-09-28, lane `w4-cu-0157-karda` (unit-based lane id consistent with
the W1-W4 convention, KRD-19(2)), reviewer `queued` — correct for a first
review round (the queued-plus-reviewer-id form is only for artifacts already
through an earlier round).

### 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md (karda section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic `karda syntax line 1,
column 1-line 1, column 1: unexpected character`. I reproduced it myself:

- `_build/install/default/bin/karda check examples/corpus-idiomatic/
  cardano-2026-08-29/CU-157-anastasia-yield-farming/
  CU-157-anastasia-yield-farming.karda` (run from the repo root)
  → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` — identical to the record.
- Baseline control: the same command on the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` → exit 1 with the
  same diagnostic, confirming the rejection is the pre-lock route rejecting
  the locked surface (HARNESS.md baseline), not an unsanctioned construct.

**A6 determination: confirmed.** (a) every locked-surface form used is
authority-sanctioned (fixture + Phase 8 authority `module/imports:/constrType/
cast/spendingValidator/exportValidator` frozen extension list, authority lines
1267-1269; the `<Unit>DatumV1` module-reference convention is campaign-uniform
since the pilot — no datum module files exist in the repo for ANY accepted
artifact, they are controller-owned pending route work, as the LIMITATIONS
disclose); (b) the parse failure is reproduced and logged. The artifact may be
recorded accepted-pending-route.

## Checks run

1. `shasum -a 256` on corpus source and artifact — both match the ask's
   expected values.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` —
   matches the style-guide pin.
3. Full read of `src/YieldFarming.hs` (190 lines) and the artifact and its
   three companions.
4. `_build/install/default/bin/karda check <artifact>` from the repo root —
   exit 1, diagnostic reproduced (above).
5. `_build/install/default/bin/karda check <locked fixture>` — exit 1, same
   diagnostic (baseline evidence).
6. Grep sweep of the artifact for pre-lock/cross-language forms — clean.
7. Grep of source helper/field call sites (`pheadSingleton`,
   `pcountOfUniqueTokens`, `ptryOwnInput`, leg functions) — citations and
   dead-code claims verified.
8. Read: REVIEW-RUBRIC.md, sections/karda.md, Phase 8 authority
   (datum-module and extension sections), locked fixture, precedents CU-019
   (pilot), CU-154 (W1), CU-094 (W2), CU-110/CU-142 (W4 siblings, context
   only).
9. Corpus manifest `contract-files.jsonl` (CC-0157 → repo/pin) and snapshot
   LICENSE (MIT) verified.

## What I did NOT check

- The wave-level controller claim "90/90 provenance_ok" in SOURCE.md — not
  per-artifact testable from this cell.
- Materialization of the `YieldFarmingDatumV1` module (no datum-module files
  exist in the repo for any unit, accepted ones included; controller-owned
  pending the integration gate — the artifact's convention language matches
  every accepted artifact since the pilot, and the LIMITATIONS disclose the
  module is controller-owned).
- The four sibling-language artifacts of this unit (out of scope; this
  review is the karda cell only).
- No build or make was run (forbidden); the pre-built `_build/install/
  default/bin/karda` (symlink dated Sep 28 17:30) was used as instructed.

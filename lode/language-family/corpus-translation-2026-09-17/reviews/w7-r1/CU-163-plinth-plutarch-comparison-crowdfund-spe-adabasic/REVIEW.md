# REVIEW — W7 round 1 — CU-163-plinth-plutarch-comparison-crowdfund-spe x adabasic

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true — every locked-surface
form in the artifact is authority-sanctioned, and the pre-lock route's rejection was
reproduced by this reviewer and is logged in `VERIFICATION.md`).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.abas`
  sha256 `0e5a130c328da3887da0641df883367e85a211602805ebc6ee42f7307837767b`
  (re-hashed this session; matches the ask and `coverage.jsonl` `artifact_sha256`).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Crowdfund/Contracts/Crowdfund.hs`
  sha256 `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f`
  (re-hashed this session; matches the ask's expected value). Read in full, 373 lines.
- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); review date
  2026-09-30 mandate, executed 2026-10-02. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (campaign plan T-21).
  Reviewer is not the author lane; the translator self-report was not read.

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is the Plutarch side of the Plinth-vs-Plutarch crowdfund comparison:
a spending validator (`mkCrowdfundValidator`, `Crowdfund.hs:361-372`) that decodes
the spend datum (`:363-371`, `PDNothing`→error), then in `pcrowdfundValidator`
(`:322-355`) asserts the umbrella gate contractAmount (wallet-ledger sum,
`psumWallets :137-144`, applied `:334-335`) equals lovelace over the
address-filtered contract inputs (`pfindOwnInput :37-52`, filter `:54-81`,
lovelace folds `:83-116`, gate `:336-339`) and dispatches on the three-variant
redeemer (`:340-355`): Donate (`pcheckDonate :182-242`: start-before-deadline
window `:118-124`, donor signature `:126-135`, exactly one contract output
`:194-196`, inline-datum continuation keeping recipient/goal/deadline `:170-176`,
`:234-239`, wallets unchanged except the donor's grown entry `:214-223`, output
lovelace `== contractAmount + amount` `:230-233`), Withdraw (`pcheckWithdraw
:248-260`: recipient signature, NOT-start-before-deadline window `:257-258`,
`contractAmount >= goal` `:259-260`), Reclaim (`pcheckReclaim :266-316`:
first-signatory wallet entry `:280-283`, post-deadline `:285-286`, mapSize>1
continuation branch `:288-313` incl. `pfilterOutKey :149-168` and lovelace-minus
`:304-305`, else zero outputs `:316`).

I verified every one of those line references against the source text this
session. Every leg is either structurally present in the artifact — spending
purpose (`SPENDING CONTEXT Ctx`, artifact line 104), typed spend-datum decode
(line 109, mirroring `:364-371` including the absent-datum rejection), and the
three-arm redeemer dispatch under the source's own constructor names
`Donate`/`Withdraw`/`Reclaim` (verified against `CrowdfundState.hs:44-48`,
`Donate Integer PubKeyHash | Withdraw | Reclaim`) — or recorded in the artifact's
banner (lines 34-79) and in `LIMITATIONS.md` §adabasic with correct source lines.
No policy-bearing literal exists in the source (all parties/values read from
datum/redeemer/context), so none can be missing. Purpose is not swapped. The
whole-policy fail-closed posture (one `REJECT` per arm, lines 122/132/141/145)
is ABA-22 rung (b) with the net acceptance relation stated in LIMITATIONS
("artifact accepts nothing, strictly stronger than the source") — i.e. accepts a
strict subset (the empty set) of the source's acceptance set; the direction is
correct and matches the accepted CU-011 wording. The expressible-but-unwritten
legs (Donate window, Withdraw/Reclaim post-deadline window, Withdraw recipient
signature) are recorded in comments with the CU-011-accepted rationale that
`REQUIRE`s ahead of an unconditional `REJECT` are decorative — the identical
same-subject posture accepted at
`reviews/w2-r1/CU-011-…-adabasic/REVIEW.md` (verdict ACCEPT).

### 2. Surface legality (blocking) — PASS

The artifact's entire code surface is 18 lines (enumerated by stripping comments;
lines 99-148), each form sanctioned:

- `CONTRACT FamilyCrowdfund` / `TARGET PlutusV3` / `USES CrowdfundDatumV1` —
  ABA-01/ABA-03 DO spelling (`test/family/locked_fc01/family_vesting_claim.abas:1-3`,
  fixture sha re-verified this session: `964b9604…` matches the style-guide pin).
- `VALIDATOR Crowdfund` + indented `SPENDING CONTEXT Ctx`, 4-space body indent,
  `END VALIDATOR` — ABA-04.
- `DIM CrowdfundState AS CrowdfundDatum = Ctx.Datum` — ABA-07 (typed local,
  decoded once; type-name-without-suffix matches the fixture's
  `USES VestingDatumV1` + `DIM … AS VestingDatum` pattern).
- `SELECT CASE REDEEMER` / bare constructor `CASE` labels / `REJECT "…"` /
  `CASE ELSE` / `END SELECT` — ABA-12, sanctioned verbatim by the Phase 8
  authority LD-A4 supplemental example (extracted from
  `PHASE8-DESIGN-ACTIONS.html` this session: `SELECT CASE REDEEMER CASE Claim
  ACCEPT … CASE ELSE REJECT "unsupported redeemer" END SELECT`; "SELECT CASE
  keeps an explicit CASE ELSE when totality requires it").
- `REJECT` messages are quoted — ABA-06.
- Comments are apostrophe-form only — ABA-02/ABA-18. Hygiene greps this session:
  no `*>`, no tabs, no `REM`/`IF`/`FOR`/`WHILE`/`CONST`/`FUNCTION`/`AND`/`OR`/
  `GOTO` outside comments. No invented context fields (no `Ctx.` access at all
  beyond the sanctioned `Ctx.Datum` decode), no cross-language leakage, no
  pre-lock/locked mixing (ABA-19).

Route behavior is not the legality test (per the ask): the artifact's rejection
is the expected pre-lock rejection of the locked `TARGET PlutusV3` spelling — I
confirmed the route rejects the locked fixture itself identically (below, check
9). `USES CrowdfundDatumV1` as a campaign datum-module stand-in is disclosed in
LIMITATIONS and is the uniform campaign convention (CU-011 accepted with the
same module name; CU-041/CU-164 share `VestingDatumV1` per-artifact records).

Subject selection (W7 concern): the source is a single-purpose spending
validator on the row's stated path; no subject selection was needed and none is
claimed. License disclosure (W7 concern): LIMITATIONS §adabasic discloses that
`BSD-3-Clause` is recorded verbatim per the work order as a user-ruling
promotion, no LICENSE file exists at the pinned root (I reproduced the `ls`:
none), and the value rests on the campaign record — the disclosure is honest;
additionally I found `plinth-plutarch-paper-code.cabal:5 license: BSD-3-Clause`
in the pinned tree, which corroborates the recorded value.

### 3. Idiomaticity (quality) — PASS

Naming/layout per ABA-17/ABA-18 (`Family<Unit><Phrase>` contract, single
PascalCase validator name, `Ctx`, PascalCase local and fields
Recipient/Goal/Deadline/Wallets as translation of `cfRecipient/cfGoal/
cfDeadline/cfWallets`, UPPERCASE keywords, one statement per line, rationale
comment per arm). The artifact matches the accepted same-subject precedent
CU-011 nearly form-for-form (same contract/validator/DIM names, same four REJECT
messages, same per-arm policy-owed comments) and the ABA-22 DO precedent CU-017
— consistent campaign conventions, no deviation without justification. No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md §adabasic/VERIFICATION.md was
audited: source sha256 (verified), banner line references (all verified against
the source text), datum/redeemer field and constructor claims (verified against
`CrowdfundState.hs`, sha256 `ff1a644744d5…` — matches the LIMITATIONS
disclosure), the capability-gap rule citations (ABA-08/ABA-12/ABA-13/ABA-20 all
exist in `sections/adabasic.md` and say what the artifact claims), the
no-AND/OR claim (ABA-20 table row), the CASE ELSE unreachability claim (the
redeemer is a total three-variant match, `CrowdfundState.hs:44-48`), the W7
selection reference (`waves/W7-makeup-selection.md` exists and names CU-163),
and the controller parse record (reproduced below). LIMITATIONS exists and
states the net acceptance relation as ABA-22 requires. No overstated fidelity,
no missing limitation, no fabricated verification data. One wording nit, not a
defect: "strictly stronger … on every triple" is strict only on the
source-accepting region (equal elsewhere); the operative claim (accepts
nothing) is exactly true and the phrasing matches the accepted CU-011 wording.

### 5. License/provenance (blocking) — PASS

The artifact header (lines 1-12) carries all twelve A1 fields — unit-id, corpus-
row CC-0163, source-repo, pinned commit `e21532661107…`, source-path, source-
sha256 (verified), license BSD-3-Clause, purpose spending, base commit
`2c2700dcc…`, date 2026-09-30, lane `w7-cu-0163-adabasic`, reviewer `queued` —
and the lane id matches `coverage.jsonl`'s CU-163 adabasic row exactly
(ABA-24(2); same `w7-cu-NNNN-adabasic` convention as sibling CU-161).
`reviewer: queued` is correct for a first-round artifact (this is W7 r1;
coverage state `authored-pending-review`, review `queued (W7 r1)`). SOURCE.md
carries row id, repo, pin, path, sha256, license, base commit, date. The W7
license disclosure is judged per the ask and is present (class 2 above).

### 6. Parse evidence (blocking) — PASS

`VERIFICATION.md` §adabasic records command `dune exec adabasic -- parse
<artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic
`…/CU-163-…-spe.abas:100:1: [ABAS-E210` — identical (prefix-truncated) to the
`coverage.jsonl` record. I reproduced the gate myself this session (check 8
below): exit 1, full diagnostic
`…CU-163-plinth-plutarch-comparison-crowdfund-spe.abas:100:1: [ABAS-E2101]
TARGET requires a dotted target name` — the recorded diagnostic is a
width-truncated prefix of my reproduced line, same location, same error id. The
rejection is the pre-lock route demanding the dotted (`Cardano.PlutusV3`)
spelling at the artifact's locked `TARGET PlutusV3` (line 100); the route
rejects the locked fixture itself the same way (check 9), so this is A6
evidence, not a defect.

**A6 determination:** true — every locked-surface form used is
fixture/authority/style-guide-sanctioned (class 2), and the parse failure is
reproduced and logged (class 6).

## Findings

None blocking; none requiring revise. Two non-blocking observations for the
controller:

1. **[reconciliation, not a defect]** Unit-level posture divergence: this
   adabasic cell is reject-all while the same unit's pascard Donate arm is a
   documented fail-open bare accept (LIMITATIONS §pascard) and karda states the
   most-expressible Withdraw guards. Per the W7 review instruction this is a
   unit-level reconciliation item, not a per-cell defect; each cell's own
   disclosure is honest.
2. **[reconciliation, not a defect]** The datum-module stand-in name
   `CrowdfundDatumV1` is shared with accepted CU-011, whose record carries the
   wallets field alone, while this artifact's record has
   Recipient/Goal/Deadline/Wallets — the per-artifact-record convention
   (CU-041/CU-164 `VestingDatumV1` precedent), disclosed in LIMITATIONS §adabasic
   with the exact field set. Controller schema-product reconciliation should
   note the name collision.

## Checks run (all executed this session from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact>` → `0e5a130c328da3887da0641df883367e85a211602805ebc6ee42f7307837767b` (matches ask + coverage.jsonl).
2. `shasum -a 256 <corpus source Crowdfund.hs>` → `d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f` (matches ask).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
4. Read the corpus source in full (373 lines) and the artifact in full (148 lines).
5. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md; read `CrowdfundState.hs` in full and hashed it (`ff1a644744d585839b553ff381dcd71ae3777ace3ee4e5ab4291cdc9a705225b`, matches the ff1a6447… disclosure).
6. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.abas` → exit 1, `<path>:100:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduces VERIFICATION.md).
7. Read `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` in full (rules ABA-01..ABA-24); extracted LD-A4's SELECT CASE supplemental example from `PHASE8-DESIGN-ACTIONS.html` via python3 text strip.
8. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` (route rejects the locked fixture itself — A6 mechanism confirmed).
9. Hygiene greps on the artifact: `*>` (none), tab characters (none), `REM|IF|FOR|WHILE|CONST|FUNCTION|AND|OR|GOTO` outside comments (none); enumerated the 18 code lines.
10. Read CU-011 `.abas` in full (same-subject accepted precedent) and its `reviews/w2-r1/CU-011-…-adabasic/REVIEW.md` verdict (ACCEPT, accepted-pending-route, a6_confirmed true); read CU-017 header+ladder and CU-161 header (lane-convention check).
11. Read the `coverage.jsonl` CU-163 adabasic row (lane `w7-cu-0163-adabasic`, sha256, parse_exit 1, state `authored-pending-review`, review `queued (W7 r1)`).
12. `ls` of the pinned repo root (no LICENSE file — LIMITATIONS claim verified) and `grep -in license plinth-plutarch-paper-code.cabal` → line 5 `license: BSD-3-Clause`.
13. Verified `waves/W7-makeup-selection.md` exists and names CU-163.

## Not checked

- The other four languages' artifacts of this unit (cabol/pascard/karda/cardalog) — out of scope for this adabasic cell; only their LIMITATIONS sections were read for the reconciliation observation.
- The corpus catalogue/units.jsonl ledgers and `campaign.lock.json` — read-only per the ask and not needed beyond the coverage row; the campaign `review-log.jsonl` was not found in the campaign directory and was not consulted (CU-011 acceptance was verified via its w2-r1 review dossier instead).
- No independent re-derivation of the upstream git pin `e2153266…` (the corpus snapshot directory name and the ask's pin agree; the file hash matches the expected source sha256, which is the binding check).
- No corpus code was executed; no builds (`dune build`/`make`) were run; the adabasic binary used was the pre-existing `_build/install/default/bin/adabasic`.

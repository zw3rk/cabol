# W7 r1 senior review — CU-046-sundaeswap-yield-farming-v2-freezer x adabasic

VERDICT: ACCEPT (accepted-pending-route — a6_confirmed true, route rejects as documented)
Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max
Review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30;
campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round 1 (plan T-21).

Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.abas
Corpus source of record: repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab/contracts/freezer/validators/freezer.ak (CC-0046, DeFi / staking, Aiken, license unknown)

## Verdict header

All six rubric classes pass. One non-blocking accuracy finding (F-1) is recorded against
LIMITATIONS.md — it is not one of the class-4 REJECT triggers (no overstated fidelity, no
missing limitation, no fake verification data) and it does not touch the artifact's bytes,
its header provenance, or its verification record; the controller should correct the
sentence editorially in the controller-assembled companion. A6 is confirmed: every form the
artifact uses is authority-sanctioned and the parse failure is reproduced below.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → `356456110ff982e2b980ae63f0b7f1fca67cadc0c71e7820022330de70cd8276` — matches the ask.
2. `shasum -a 256` on the corpus source `freezer.ak` → `572b7c3745ec6985740aca9e10334f2c9a033a2fb9f2f55806737a2d955be56d` — matches the ask, the artifact header (`.abas:6`), and SOURCE.md:10.
3. Read `freezer.ak` in full (70 lines). Every line citation in the artifact and the adabasic LIMITATIONS section verified: StakeDatum `:9-12`; Delegation + NOTE `:14-19`; validator `:21-33`; `_r: Void` `:24`; the `multisig.satisfied(datum.owner, extra_signatories, validity_range)` call `:27-31`; TODO note `:36`; commented test body `:36-67`; Spend scaffold `transaction.ScriptContext(tx, transaction.Spend(out_ref))` `:66`.
4. Parse-gate reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.abas`
   → exit 1, diagnostic `…/CU-046-…-freezer.abas:72:1: [ABAS-E2101] TARGET requires a dotted target name`. Line 72 is `TARGET PlutusV3` — the locked spelling. Matches VERIFICATION.md (adabasic section: exit 1, mechanical state parse-rejected-route-prelock, recorded diagnostic prefix `…:72:1: [ABAS-E2101] TARGET r`).
5. Control run, same route on the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`. The rejection is the pre-lock route rejecting the locked-surface `TARGET` spelling (style guide ABA-03 parse-route note), not an artifact defect. Fixture hash re-verified: `964b9604…f649d9` matches sections/adabasic.md.
6. Corpus manifest `manifest/contracts.jsonl` row `CC-0046`: `Script purpose => "Spending"`, `Category => "DeFi / staking"`, `Contract / example => "SundaeSwap Yield Farming v2 freezer"` — confirms the purpose-grounding claim in SOURCE.md:33 and the artifact header `:8`.
7. Convention census over all 154 `.abas` artifacts: header key set and order of the artifact match the accepted precedents verbatim (CU-017 pilot r1-ACCEPT; CU-214 W5) — 12 lowercase keys `unit-id … reviewer`; lane prefix `w7-cu-0046-adabasic` matches the 27 W7 adabasic lanes (w1…w7 prefixes all present, `grep "' lane:"` census); `USES <Name>V1` campaign stand-in used by 90/90 artifacts that carry USES; reviewer field census: 125 bare `queued`, 29 `queued (a senior review is pending; you never self-accept)` — both read `queued`; no self-filled reviewer id anywhere.
8. Hygiene: no tab bytes, no CR bytes, trailing newline present (`od -c` on the last 20 bytes).
9. Snapshot inventory: `find repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab -type f` → 20+ files (Go `types/multisig.go`, `types/datum.go`, `contracts/freezer/plutus.json`, `aiken.lock`, builder TS, calculation, READMEs) — used to audit the LIMITATIONS claim in F-1.

## Six rubric classes

### 1. Fidelity — PASS

The source's entire policy is one leg: `multisig.satisfied(datum.owner, ctx.transaction.extra_signatories, ctx.transaction.validity_range)` (freezer.ak:27-31) — datum-carried script evaluation. The artifact renders the source's typed datum boundary as `DIM Stake AS StakeDatum = Ctx.Datum` (`.abas:80`, mirroring freezer.ak:22-23's typed datum parameter; LD-A3: malformed datum rejects at the DIM, as Aiken's decode fails before the body) and then fails closed: `REJECT "freezer unlock cannot be verified on this surface"` (`.abas:88`). This is ABA-22 rung (b) with the whole-policy-inexpressible permission (ABA-22 DO cites CU-017 `.abas:48,57,63,65` reject-all ladder; CU-017's body, read this session, is exactly this shape). The net acceptance relation is stated in both the header (`.abas:55-60`: "accepts nothing … strictly stronger … must not be deployed in the source's place") and LIMITATIONS (adabasic section, first bullet) as ABA-22 demands. The inexpressibility claims check against the ABA-20 table: no in-file type declarations / iteration / Data destructuring; only `Ctx.Signers` and `Ctx.ValidityStart` projections (ABA-08); no AND/OR/threshold; full validity interval is an ABA-20 recorded gap. The Void redeemer is recorded in the header (`.abas:22-23`: source spells no redeemer policy — true, the parameter is `_r`, unused); since the artifact accepts nothing, no redeemer-corner divergence exists. Non-policy material (unused `Delegation` type :14-19; commented-out test :36-67) is recorded, not silently dropped. No purpose swap: spending pinned by the manifest ("Spending", check 6) and the in-file Spend scaffold (:66). Nothing accepted without verification; no silent simplification found.

### 2. Surface legality — PASS

Forms used, each attested in the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` or the Phase 8 authority: `CONTRACT <Name>` (:1), `TARGET PlutusV3` (:2, ABA-03 locked spelling), `USES <Module>` (:3, one module per line), `VALIDATOR <Name>` + indented `SPENDING CONTEXT Ctx` (:5-6, ABA-04), `DIM <Local> AS <Type> = Ctx.Datum` (:7, ABA-07), quoted `REJECT "…"` (ABA-06; LD-A4 supplemental; CU-017/CU-214 accepted precedents), `END VALIDATOR`/`END CONTRACT` (:14-15, ABA-01), apostrophe comments (:9, ABA-02/18). The `USES StakeDatumV1` campaign datum-module stand-in is the campaign-wide convention (90/90 USES-bearing `.abas` artifacts; CU-017 `EscrowDatumV1`, CU-214 `RewardVotesParamsV1`) and is disclosed in the artifact's schema note (`.abas:62-69`). No `WITH` nesting, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no loops, no `CONST` literals, no cross-language leakage (no `*>`, `{…}`, `(*…*)` comments), no invented syntax anywhere in the file.

### 3. Idiomaticity — PASS

`CONTRACT FamilySundaeFreezer` fits `Family<Unit><Phrase>` PascalCase (ABA-17); one PascalCase action validator `Unlock` matching the source's `can_unlock`; PascalCase typed local `Stake`; body indented four spaces, one statement per line, rationale apostrophe comments before each statement — the fixture's layout (ABA-18) and the CU-017/CU-214 house pattern. No SELECT CASE is spelled, correctly: the source is a single entry with an unused Void redeemer (header `.abas:22-23` says exactly this; CU-144 unused-redeemer precedent per the pascard record). No non-idiomatic-but-legal constructs found.

### 4. Honesty — PASS, with F-1 recorded (non-blocking)

Every artifact-header claim was tested against the source and passed (fidelity claims accurate; all line citations correct, check 3; the "strictly stronger" net relation is true — the artifact accepts ∅). LIMITATIONS covers every gap: the inexpressible leg, the refused degenerate single-signature subset (CU-144 posture), the validity-range gap, the AND/OR gap, the opaque stand-in schema, Delegation as comment-only, the un-translated test, the license verbatim rule, the not-run parse route. The parse evidence is real and reproduces bit-for-bit on its recorded prefix (check 4). One inaccurate sentence exists in the adabasic LIMITATIONS uncertainties paragraph — F-1 below. It is under-claiming in direction, policy-neutral (the artifact asserts no constructor details either way, and its header says only that the module is "not part of the pinned file" — true), and is not an overstated fidelity claim, a missing limitation, or fabricated verification data, so it does not meet the class-4 REJECT bar.

### 5. License / provenance — PASS

Header carries all 12 fields (`unit-id`, `corpus-row`, `source-repo`, `source-commit`, `source-path`, `source-sha256`, `license`, `purpose`, `base-commit`, `date`, `lane`, `reviewer`), all verified: sha256 of source reproduced (check 2), repo/pin/path match the corpus copy, base commit matches the campaign pin, manifest row confirms CC-0046/Spending (check 6). License `unknown` recorded verbatim per the row (the manifest row has no license field at all), with the W7 user-promotion disclosed in SOURCE.md:6 and LIMITATIONS (adabasic section) — disclosure judged, per the ask. Reviewer field reads `queued` (this is round 1, so `queued` is the correct form per the ask; the parenthetical is one of the two campaign forms, check 7). SOURCE.md carries the same complete block.

### 6. Parse evidence — PASS

VERIFICATION.md (adabasic section) records the command (`dune exec adabasic -- parse <artifact>` via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, and the diagnostic; the header of the file records the date and the base pin and states the A5/A6 law correctly ("accepted-pending-route is conferred only by senior review"). I reproduced the run myself (check 4): exit 1, identical diagnostic at `:72:1` `[ABAS-E2101]`. The control run on the locked fixture (check 5) shows the same E2101 rejection at the fixture's own `TARGET` line, confirming the failure is the documented pre-lock route property.

## A6 determination

a6_confirmed = TRUE. (a) Every locked-surface form the artifact uses is sanctioned (class 2 above, with fixture line references). (b) The parse failure is reproduced (check 4) and logged in VERIFICATION.md.

## Findings

- **F-1 (non-blocking; LIMITATIONS.md adabasic uncertainties, line 52; recommend controller editorial fix, no artifact change):** "The corpus-local repo copy contains only freezer.ak" is false as stated. `find` on the pinned snapshot (check 9) shows 20+ files, including `types/multisig.go` (which the pascard/cardalog sections of this same LIMITATIONS.md cite as `types/multisig.go:12-19`) and `contracts/freezer/plutus.json` (cited by the cabol section). The sentence's operative half is accurate — the *Aiken* `sundae/multisig` module is not vendored anywhere in the snapshot (the sibling sections confirm `aiken.lock` pins aicone@main with no revision) — and the adabasic artifact asserts no tree-constructor details, so no policy claim depends on the false half; the error direction is under-claiming available evidence. It is not an overstated fidelity claim, a missing limitation, or fake verification data, so it does not trigger class-4 REJECT; recorded here so the record is corrected (the companion is controller-assembled, and the controller already performs such edits — cf. the pascard controller_fix note in VERIFICATION.md).
- **F-2 (observation; no action demanded from this cell):** unit-level posture split — adabasic (and karda) fail-closed reject-all vs pascard/cardalog Signature-leaf subset. Per the ask this is a controller reconciliation item, not a per-cell defect; both postures are individually disclosed, and the cardalog section of LIMITATIONS.md explicitly flags the split for the controller.
- **F-3 (note):** the reviewer field's parenthetical form `queued (a senior review is pending; you never self-accept)` is one of two campaign forms (29/154 artifacts; 125 bare). Both read `queued`; no reviewer id is self-filled; compliant with ABA-24(1) and the ask's round-1 rule.

## What I did NOT check

- I did not run the cabol/pascard/karda/cardalog routes on their sibling artifacts (out of scope for this cell; VERIFICATION.md's sibling entries taken as controller records, not proof).
- I did not verify the controller's "5/5 provenance_ok" process claim (SOURCE.md:15-16) beyond independently reproducing both hashes and the manifest row.
- I did not re-derive Aiken `Void`-redeemer decode semantics (immaterial: the artifact rejects every transaction, so no redeemer corner can diverge).
- I did not audit the campaign ledgers (coverage.jsonl / review-log.jsonl) for this row; ledger writes are outside reviewer scope.
- I did not evaluate whether the pascard/cardalog Signature-leaf coarsening is preferable — per the ask, judged only as a disclosed reconciliation item (F-2).

Reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max; 2026-09-30.

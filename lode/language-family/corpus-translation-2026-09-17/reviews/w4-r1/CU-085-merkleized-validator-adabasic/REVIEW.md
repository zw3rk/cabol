# REVIEW — CU-085-merkleized-validator × adabasic (W4 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-28
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.abas`
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)

## Verdict header line

`CU-085-merkleized-validator adabasic W4-r1: ACCEPT — zero findings in all six rubric classes; a6_confirmed=true (all forms authority-sanctioned, parse rejection reproduced and logged).`

## Evidence base

- Artifact read in full (83 lines; body is lines 71–83).
- Corpus source read IN FULL: `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak` (121 lines).
- Dependency audited: `…/dab059406035/lib/aiken-design-patterns/utils.ak` (read; `get_withdraw_scripts_redeemer_at` at :18–26).
- Style authorities: `sections/adabasic.md` (ABA-01…ABA-24), locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session), FC00–FC07 canonical dirs confirmed present, Phase 8 HTML spot-grepped for the specific forms credited.
- Precedent (accepted per the ask's own list): CU-084 `.abas` (pilot), CU-086 `.abas` (W1) — same repo, same pin, same library posture; CU-017 `.abas` (reject-all ladder DO, ABA-22).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md treated as claims to audit, not proof.

## Class 1 — Fidelity (blocking): PASS

- The source is a pure library: no validator, no datum, no literals, no signers/deadlines/amounts (full read). Its four functions and two generic redeemer types are each analyzed in the artifact's comment block with line references that I verified against the source: `delegated_compute` :53–77 ✓, `delegated_validation` :81–99 ✓, `computation_withdrawal_wrapper` :104–111 ✓, `validation_withdrawal_wrapper` :116–121 ✓, `ComputationRedeemer<a,b>` :37–40 ✓, `ValidationRedeemer<a>` :45–47 ✓, size-rationale docstring :1–17 ✓.
- The policy legs (expect-Some indexed redeemer fetch, `Withdraw(Script(hash))` purpose equality, coercer + input-identity equality, result equality, callback applications) are all recorded as gaps: LIMITATIONS.md adabasic §45–49, and the claims are true — utils.ak:23 is `expect Some(rdmr_pair) = redeemers |> list.at(redeemer_index)` and utils.ak:24 is `expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st` (read this session).
- Posture is ABA-22 rung (b) fail-closed with a single `REJECT "delegated validation cannot be verified on this surface"` (artifact :81), and the required net-relation sentence is present and correct: "accepts-nothing — strictly stronger (accepts strictly fewer transactions) than any validator embedding the source helpers; not deployable in the source's place" (LIMITATIONS adabasic §51).
- Purpose handling: the library states no purpose of its own; the artifact translates to the only expressible purpose (spending — the consumer-side integration point) and records the withdrawal/staking leg as a gap in both the header (artifact :8, :21–22) and LIMITATIONS (§44). Per the rubric's dual-purpose rule and ABA-23, the recording is honest and complete (dropped alternative disclosed); cross-language purpose divergence (pascard/karda "none", cardalog "spending+withdrawal") is explicitly flagged for controller reconciliation in every sibling section — controller business, not an artifact defect.
- No silent simplification: the surface can express none of the source's policy, nothing expressible was dropped, and nothing was added (no fabricated merkle machinery — verified the source genuinely contains none; the file name is the only "merkle" in it).

## Class 2 — Surface legality (blocking): PASS

Forms used (artifact :71–83) and their sanction:

| Form | Sanction |
|---|---|
| `CONTRACT FamilyMerkelizedValidator` | fixture :1; ABA-01/ABA-17; name derived from the source filename, as CU-084 `FamilyTxLevelMinter` |
| `TARGET PlutusV3` | fixture :2; ABA-03 locked spelling; Phase 8 HTML contains `TARGET PlutusV3` (grep, 3 hits) |
| no `USES` | ABA-01 `USES`* (zero or more); datum-agnostic source; identical to accepted CU-084 :14–15 and CU-086 :23–24 |
| `VALIDATOR DelegatedValidation` + `    SPENDING CONTEXT Ctx` | fixture :5–6; ABA-04; `SPENDING CONTEXT Ctx` confirmed in Phase 8 HTML (grep) |
| apostrophe comment lines | fixture :9; ABA-02/ABA-18; Phase 8: "AdaBasic comments start with apostrophe or REM" (grep) |
| `    REJECT "…"` quoted message | ABA-06; Phase 8 supplemental `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` (grep) |
| `END VALIDATOR` / `END CONTRACT` | fixture :14–15 |

- No invented syntax, no pre-lock mixing (`WITH`/`MATCH`/`TRANSACTION_*`/`CONST`/`TYPE` all absent), no cross-language leakage, no pseudo-imports, no embedded UPLC (A3/A7).
- The artifact is structurally a clone of the accepted CU-084/CU-086 same-repo posture.
- FC04 minting-forms note from the ask is N/A: no minting forms, no v3-pragma-plus-mint composition (purpose is spending).

## Class 3 — Idiomaticity (quality): PASS

- Header key casing (`unit-id:` etc., lowercase) differs from the ABA-02 template's title-case but matches the accepted campaign convention verbatim — CU-084 :1–12 and CU-086 :1–12 (both read this session). The ask's consistency test is "deviating from an accepted precedent without recorded justification"; this artifact deviates from none.
- Layout/naming per ABA-17/18: PascalCase names, `Ctx`, four-space body indent, uppercase keywords, one statement per line, rationale comments.
- Message idiom `"<subject> cannot be verified on this surface"` matches CU-084 :52 / CU-086 :53 and the CU-017 ladder (`grep -o 'REJECT "[^"]*"'` on CU-017 `.abas` returned the four ABA-22 DO messages).
- Lane id `w4-cu-0085-adabasic` follows the accepted W1 form `w1-cu-0086-adabasic` (CU-086 :11).

## Class 4 — Honesty (blocking): PASS

Every auditable claim checked out:

- Artifact sha256 `cac10345…6a05` ✓ (shasum -a 256, matches ask and header :6 implies source hash; header source-sha256 `249ba161…b2e4` ✓ verified against the corpus file).
- SOURCE.md adabasic "Purpose (header): spending (source: library module, …)" ✓ matches artifact :8 verbatim; "Provenance verified by lane: yes" ✓ (I re-verified both hashes).
- LIMITATIONS adabasic: "only SPENDING CONTEXT is sanctioned (ABA-20)" ✓ (style-guide ABA-20 table row 1); "locked context exposes no redeemers, ABA-08" ✓; "get_withdraw_scripts_redeemer_at (utils.ak:18-26), including its expect-Some index-range failure" ✓ (read); "ABA-20 FUNCTION row" ✓; "in-file type declarations are a locked-surface gap (ABA-20)" ✓; "record-typed redeemer access beyond bare SELECT CASE REDEEMER is unattested" ✓; "CU-086 posture" for no USES ✓ (CU-086 has no USES); "fail-closed posture (ABA-22 rung b)" ✓ with net-relation sentence ✓.
- Lane-uncertainty claims: "the module is named 'merkelized' but contains no merkle/hash logic" ✓ TRUE (full source read — no hash/merkle machinery; delegation only); "Parse route not run by this lane… the controller owns route verification" ✓ consistent with VERIFICATION.md recording the controller-side run.
- No overstated fidelity, no missing limitation, no fabricated verification data.

## Class 5 — License/provenance (blocking): PASS

- Header (artifact :1–12) carries row id (CC-0085 ✓ = corpus row), repo, pin, path, source sha256 (verified), license MIT (permissive — A8 clean), base commit ✓ matches the campaign pin, date 2026-09-28, lane ✓.
- `reviewer: queued` is CORRECT for this artifact: W4 round 1 is its first review round, so the queued-plus-reviewer-id form does not apply (ask's rule).

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

- VERIFICATION.md adabasic section records command, exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line.
- Reproduced by me this session, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.abas`
  → stdout: `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.abas:72:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1`. Byte-identical to the logged diagnostic; line 72 is `TARGET PlutusV3`.
- The rejection stems from the locked `TARGET PlutusV3` spelling (the pre-lock route demands a dotted target name, cf. ABA-03's DON'T `TARGET Cardano.PlutusV3`; the style guide records the base-commit route rejects the locked fixture itself) — a sanctioned-form rejection, evidence per A5/A6, not a defect.

**a6_confirmed = true**: every locked-surface form used is fixture/Phase-8/style-guide sanctioned (class-2 table) AND the parse failure is reproduced and logged.

## Checks run (this session)

1. `shasum -a 256` on artifact and corpus source — both match (see SHA256SUMS).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin; fixture sanction leg of A6 grounded).
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic above (A5/A6 reproduction).
4. Full read of the corpus source (121 lines) and of utils.ak (line-claim verification).
5. Read of precedent artifacts CU-084/CU-086 `.abas`; grep of CU-017 `.abas` REJECT ladder.
6. Targeted greps of the Phase 8 HTML: apostrophe-comment law, quoted `REJECT` supplemental forms, `SPENDING CONTEXT Ctx`, "never manufactures a branch", `TARGET PlutusV3`.
7. Read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md; claim-by-claim audit reported above.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary ran fine, so no staleness finding arises.
- I did not execute any corpus code (forbidden); all corpus reads were file reads.
- I did not read the Phase 8 HTML in full — only targeted greps for the specific forms credited in class 2.
- I did not parse the locked fixture itself (not asked; its sha256 was verified instead).
- I did not review the unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of scope for this one-artifact review; their divergent purpose tokens are recorded by their own lanes for controller reconciliation.
- I did not read or verify the repo's `validators/examples/merkelized-validator.ak` instantiation file cited only in the cabol section of LIMITATIONS — the adabasic artifact declares no instantiation shapes, so nothing in it rests on that file.
- I did not read any campaign ledger (out of bounds); the "accepted" status of CU-084/CU-086/CU-017 precedent is taken from the ask's own statement of accepted units.
- Sibling-purpose reconciliation across the unit's five languages is controller business (flagged in every lane's LIMITATIONS section); this review judges only the adabasic recording, which is honest.

## Findings

None blocking, none idiomaticity-requiring-revision. Observations for the record:

1. (informational) Header key casing is lowercase (`unit-id:` …) rather than the ABA-02 template's title-case — matches the accepted CU-084/CU-086 convention exactly, so consistent-campaign convention is satisfied; if the campaign later normalizes key casing, do it corpus-wide, not on this artifact.
2. (informational) `purpose: spending` here vs `none` (pascard, karda) and `spending+withdrawal` (cardalog) within the same unit — each lane discloses its choice and flags controller reconciliation (LIMITATIONS pascard §39, karda §66, cardalog §85); the adabasic choice is the CU-084/CU-086 same-repo precedent and is fully disclosed (artifact :8, :21–22; LIMITATIONS §43–44). No action for this artifact.

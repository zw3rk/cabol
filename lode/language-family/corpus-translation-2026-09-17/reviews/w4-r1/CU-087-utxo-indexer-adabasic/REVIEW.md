# REVIEW — CU-087-utxo-indexer × adabasic (W4 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-28
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.abas`
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)

## Verdict header line

`CU-087-utxo-indexer adabasic W4-r1: ACCEPT — zero findings in all six rubric classes; a6_confirmed=true (all forms authority-sanctioned, parse rejection reproduced and logged).`

## Evidence base

- Artifact read in full (85 lines; body is lines 26–85).
- Corpus source read IN FULL: `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak` (133 lines), sha256 verified this session.
- Style authorities: `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (ABA-01…ABA-24), locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session: `964b9604…49d9`, matches the guide's pin), Phase 8 HTML `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` spot-grepped for every form credited below.
- Precedent (accepted, per the ask's own list): CU-084 `.abas` (pilot) and CU-086 `.abas` (W1) — same repo, same pin, same library-not-validator posture, both ACCEPT with a6_confirmed true (`reviews/pilot-r1/CU-084-transaction-level-minting-adabasic/REVIEW.md:3`, `reviews/w1-r1/CU-086-parameter-validation-adabasic/REVIEW.md:3`); CU-017 `.abas` reject-all ladder DO (`reviews/pilot-r2/CU-017-…-adabasic/REVIEW.md:3`).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md treated as claims to audit, not proof.

## Class 1 — Fidelity (blocking): PASS

The source is a pure library module: two generic helper functions (`one_to_one_no_redeemer` :18–56, `one_to_one_with_redeemer` :68–132), no validator, no datum, no literals beyond the `-1,-1,0` fold seeds, no signers/deadlines. Every policy-bearing element of both helpers is analyzed in the artifact's comment block with line references, **all of which I verified against the source myself**:

| Artifact claim (abas:line) | Source ref | Verified |
|---|---|---|
| helper 1 range "(:18-56)" (abas:34) | :18 `pub fn one_to_one_no_redeemer(` … :56 `}` | ✓ |
| `Script(spending_script_hash)` credential (:25, :34) (abas:37-38) | :25, :34 | ✓ |
| empty-indices fail "More UTxOs…" (:36) (abas:39-40) | :36 | ✓ |
| `i == in1 && in1 > in0 && out1 > out0` guard (:38, :46) (abas:41-43) | :38, :46 | ✓ |
| `expect Some(out_utxo) = outputs |> list.at(out1)` (:39) (abas:44) | :39 | ✓ |
| validation_logic + "Validation failed" (:40-44) (abas:45-46) | :40–44 | ✓ |
| leftover-indices emptiness expect (:54) (abas:47-48) | :54 | ✓ |
| helper 2 range (:68-132) (abas:50) | :68, :132 | ✓ |
| Spend-only redeemer filter + stake-credential equality (:81-100) (abas:51-53) | :81–100 | ✓ |
| ascending guard (:112) (abas:54) | :112 | ✓ |
| input/output `list.at` expects (:113-114) (abas:54-55) | :113–114 | ✓ |
| payment-credential expect (:115-116) (abas:55-57) | :115–116 | ✓ |
| validation_logic over (in, redeemer, out) (:117) (abas:57-58) | :117 | ✓ |
| "Too many indices specified" (:109) (abas:58-59) | :109 | ✓ |
| leftover-redeemers emptiness expect (:130) (abas:59-60) | :130 | ✓ |
| header "(:9-11)" doc citation (abas:18) | :9–11 doc comment | ✓ |
| withdraw-0 coupling disclosure (abas:19-21) | :58–67 doc comment | ✓ |

- **Nothing expressible was dropped:** the walk needs iteration (ABA-13: no loop on the locked surface), list values/indexing/destructuring, pairs, generics, higher-order callbacks (ABA-20), inputs/outputs/address/credential/redeemer context projections (ABA-08: only `Ctx.Signers`/`Ctx.ValidityStart` sanctioned), ScriptHash values/Script construction and any hash-literal spelling (ABA-16/FAM-2 open decision), and purpose/`Data` inspection of redeemers beyond bare `SELECT CASE REDEEMER` (ABA-12/ABA-20). Rung (a) of the ABA-22 ladder is genuinely empty — same determination as the accepted CU-086 review (w1-r1 REVIEW.md:40).
- **Posture** is ABA-22 rung (b) fail-closed: single `REJECT "multi-UTxO indexing cannot be verified on this surface"` (abas:83), matching the source's own expect/fail abort semantics (all five abort sites :36,:43,:46,:109,:120,:124 analyzed; artifact abas:75-78 gives the rationale). CU-017/CU-084/CU-086 accept this exact shape.
- **Net acceptance relation** stated in both the artifact (abas:80-82: "accepts no spends at all — strictly stronger (accepts strictly fewer transactions) than any validator embedding either source helper") and LIMITATIONS.md adabasic §47, and it is true: the artifact's acceptance set is ∅, a strict subset of any consumer validator's (the helpers are satisfiable — well-formed ascending indices with a returning-true `validation_logic`). ABA-22's required net-relation sentence is present and correctly directed.
- **Purpose preserved, not swapped:** the source library declares no validator; the artifact translates to the spending integration point both helpers document (:9–11, :58–59) and discloses the withdraw-0 staking coupling of variant two as an internal gap (abas:19-21, LIMITATIONS §49). Per the rubric's dual-purpose rule I judged the recording: honest, in header + comments + LIMITATIONS. Same-repo precedents CU-084/CU-086 took the identical `purpose: spending` row-subject decision and were accepted; ABA-23 subject choice disclosed (LIMITATIONS §50). ABA-21 is inapplicable — the source contains no time-fence helper (verified by full read: no `valid_after`/`valid_before`/`contains`).
- **No silent simplification:** every inexpressible leg has a LIMITATIONS entry; no fabricated construct stands in (no invented index machinery, no fake ScriptHash — the one "USES" string in the file is inside the abas:22 comment explaining why no USES module is declared, not a statement; CU-084/CU-086 likewise declare none, both datum-agnostic libraries).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is fixture- or authority-sanctioned (judged by sanction per the ask; the route stops at the first diagnostic, line 27):

- `CONTRACT FamilyUtxoIndexer` (abas:26) — fixture :1; ABA-01/ABA-17.
- `TARGET PlutusV3` (abas:27) — fixture :2; ABA-03 locked spelling (not the pre-lock dotted `Cardano.PlutusV3`).
- `VALIDATOR OneToOne` + `    SPENDING CONTEXT Ctx` (abas:29-30) — fixture :5-6; ABA-04 (only SPENDING sanctioned, LD-A3).
- No `USES` statement — optional per ABA-01 (`USES*`); justified abas:22-24 and LIMITATIONS §48 (ABA-03's DON'T: never import a module no schema provides); CU-084/CU-086 precedent, verified by grep (0 USES statements in both).
- Apostrophe comments only (abas:1-24, 32-82) — fixture :9; LD-A3 "apostrophe or REM" (grepped in the Phase 8 HTML this session). No `*>`, `{…}`, `%`, `//` anywhere.
- `    REJECT "multi-UTxO indexing cannot be verified on this surface"` (abas:83) — statement form sanctioned by the LD-A4 supplemental examples, grepped from the Phase 8 HTML this session: `REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"`; quoted message per ABA-06; pre-lock corroboration `FC05-vault-claim-cancel/adabasic/port.abas:25` cited by the guide.
- `END VALIDATOR` / `END CONTRACT` (abas:84-85) — fixture :14-15.
- No invented syntax, no cross-language leakage, no pre-lock/locked mixing: no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no dotted TARGET, no `CONST`, no `SELECT CASE`, no loop forms (ABA-19 one-surface discipline). ABA-05 explicit termination: the single path ends in `REJECT`.

## Class 3 — Idiomaticity (quality): PASS

- Naming per ABA-17: `Family<Unit><Phrase>` → `FamilyUtxoIndexer`; one PascalCase validator name `OneToOne` (from the source's own `one_to_one_*` functions and "## One-to-One" section heading, source :7 — same naming practice as CU-086's `Wrapper` after the source's wrapper family, accepted); short `Ctx`.
- Layout per ABA-18: four-space indent, one statement per line, no tabs (grep for tab characters: none), apostrophe comments; provenance block → rationale block → CONTRACT mirrors accepted CU-086 exactly.
- The comment block carries the policy narrative with source line refs — the ABA-10 rationale-comment discipline at the scale this all-inexpressible source requires; the REJECT message follows the accepted same-repo family ("… cannot be verified on this surface", CU-084 :52 / CU-086 :53).
- Header keys lowercase (`unit-id:` … `reviewer:`) match every accepted artifact across waves (CU-005 `.abas:1-12` read; lane-id sweep below), not the ABA-02 example's capitalized keys — campaign-wide convention (the guide itself: keys are "campaign metadata convention, not language syntax"); no deviation from accepted precedent, so no finding (see N-1).

## Class 4 — Honesty (blocking): PASS

Every auditable claim in the companions was tested; none failed:

- Artifact sha256 `d9f6d457…36ef` and source sha256 `1ff97c8c…7420` re-verified by `shasum -a 256` this session — both match SOURCE.md §9 and the ask.
- SOURCE.md fields all match the artifact header and the corpus row (CC-0087, repo, pin, path, MIT, base commit, date, purpose string verbatim from abas:8).
- LIMITATIONS.md adabasic §40–51: each capability-gap claim maps to a rule I read in the guide — ABA-13 (no loops), ABA-08 (Ctx.Signers/ValidityStart only), ABA-20 (functions/PARAMETER/LET/generics/type declarations gaps), ABA-16 + FAM-2 ("open decisions outside the locked FC01" grepped in the Phase 8 HTML; "never hashes a label" grepped), ABA-12 (bare SELECT CASE REDEEMER only). All true of the locked surface as the guide records it.
- LIMITATIONS §53 "All cited source line numbers were checked against the read source file" — I re-checked all sixteen citation groups; all correct (table above).
- LIMITATIONS §53 flags the lane-id/ABA-24(2) tension itself rather than hiding it — honest.
- VERIFICATION.md adabasic §25–28: command, exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic — reproduced by me byte-for-byte (Class 6). Not fabricated.
- No overstated fidelity: the artifact claims "accepts no spends at all" (abas:80) — the only body statement is REJECT, so the claim matches the bytes; LIMITATIONS §51 says the same.

## Class 5 — License/provenance (blocking): PASS

Header (abas:1-12) carries all twelve A1 fields with correct values: unit id, corpus row CC-0087, repo, pin, path, source sha256 (verified), license MIT (matches corpus row; MIT is not GPL/AGPL — A8 clean), purpose with disclosure, base commit = campaign pin, date 2026-09-28, lane `w4-cu-0087-adabasic`, reviewer `queued` — correct for a first-round artifact (the ask: `queued` unless already through an earlier round). Lane id matches the uniform campaign convention `w<N>-cu-<NNNN>-adabasic` (sweep below), i.e. consistent with accepted precedent; the ABA-24(2) literal-form tension is already flagged in LIMITATIONS §53 for controller normalization (N-2, non-blocking).

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md records the mechanical gate: command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `…CU-087-utxo-indexer.abas:27:1: [ABAS-E2101] TARGET requires a dotted target name`.
- **Reproduced by me this session** (exact command from the ask, run from `/Users/angerman/Projects/zw3rk/cabol`):
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.abas`
  → stdout `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.abas:27:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1. Byte-identical to the logged diagnostic; the binary existed and ran (no stale/missing executable finding).
- Line 27 is `TARGET PlutusV3` — the locked fixture spelling (fixture :2, ABA-03); the pre-lock route demands a dotted name. The rejection therefore stems from a sanctioned locked-surface form: A6 condition (a) and (b) both hold. Per the rubric §5 this is evidence, not a defect; never weaken the artifact to satisfy the pre-lock route.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses (CONTRACT / TARGET PlutusV3 / VALIDATOR / SPENDING CONTEXT Ctx / apostrophe comments / quoted-message REJECT / END VALIDATOR / END CONTRACT) is sanctioned by the locked fixture or the Phase 8 authority (grepped this session). (b) The parse failure is reproduced and logged (VERIFICATION.md + my own run above).

## Non-blocking observations (no correction required)

- **N-1** Header keys are lowercase (`' unit-id:`, abas:1) where the ABA-02 DO example capitalizes (`' Unit-ID:`). Every accepted artifact in the campaign does the same (CU-005 `.abas:1-12` read in full this session; the 40-file lane-id sweep below shows the same line-11 form throughout), and ABA-02 declares the keys campaign metadata, not language syntax — so this is campaign-wide convention, not a W4 deviation; flagged for controller normalization only.
- **N-2** Lane id `w4-cu-0087-adabasic` (abas:11) vs ABA-24(2)'s literal `wave-<unit-slug>-adabasic`: the lane disclosed the tension itself (LIMITATIONS §53, citing the same CU-086 tension), and the campaign's uniform accepted practice is `w<N>-cu-<NNNN>-adabasic` (sweep: pilot-cu-0005, w1-cu-0021, w2-cu-0006, w3-cu-0013, w4-cu-0010/0055 … adabasic). Consistent with precedent; no artifact-level finding.
- **N-3** The single "USES" occurrence in the file is prose inside the abas:22 comment; no USES statement exists — no schema import fabricated (grep: CU-084/CU-086 also 0 statements).

## Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <corpus source>` → `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420` (matches ask + SOURCE.md).
2. `shasum -a 256 <artifact>` → `d9f6d45794b6bcfddb52efb77420446ab4e729e4949248e0d43e40428ab436ef` (matches ask).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches guide pin).
4. Full reads: corpus source (133 lines), artifact (85 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric, `sections/adabasic.md`, locked fixture.
5. Parse gate (Class 6 command above): exit 1, diagnostic reproduced byte-identical.
6. Phase 8 HTML greps: `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"`; `apostrophe or REM`; `open decisions outside the locked FC01`; `never hashes a label` — all present.
7. Precedent reads: CU-084 `.abas` (full tail + header), CU-086 `.abas` (full tail + header), CU-005 `.abas` header; verdict lines of `reviews/pilot-r1/CU-084-…-adabasic/REVIEW.md:3` (ACCEPT, a6 true), `reviews/w1-r1/CU-086-…-adabasic/REVIEW.md:3` (ACCEPT, a6 true), `reviews/pilot-r2/CU-017-…-adabasic/REVIEW.md:3` (ACCEPT).
8. Convention sweep: `grep -rn "' lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/CU-*.abas` (40 headers, all `w<N>-cu-<NNNN>-adabasic` / `pilot-cu-<NNNN>-adabasic`).
9. USES-statement check across CU-084/CU-086/CU-087 (grep counts; CU-087's single hit is the abas:22 comment).
10. Tab-character check on the artifact (none). Line-count check (85).

## What I did NOT check

- No execution of the artifact beyond the parse gate (no UPLC run, no route semantics — the ask names only the parse command; `_build/install/default/bin/adabasic` was used as-is and worked).
- The parser's behavior past line 27 (the route stops at the first diagnostic); forms after line 27 were judged by sanction, per the ask's A3 instruction.
- Sibling-language sections of SOURCE.md/LIMITATIONS.md (cabol/pascard/karda/cardalog) audited only where they bear on the adabasic subject choice; per-unit cross-language reconciliation is controller business (ABA-23).
- SOURCE.md's campaign-bookkeeping claim "90/90 provenance_ok" (§14-15) — campaign-ledger scope; this unit's own provenance was independently verified instead.
- The vendoring status of `aiken_scott_utils`/`cardano/address` etc. imports (LIMITATIONS karda §69 raises it) — irrelevant to the adabasic artifact, whose policy analysis I re-derived from the source file itself.

## Reviewer identity

GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — fourth-substitution review provider per the user's 2026-09-28 direction (CLAUDE.md), 2026-09-28, W4 round 1.

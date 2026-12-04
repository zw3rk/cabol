# Senior review — CU-064-cardano-ambassador-tool-validators × adabasic (W5 round 1)

## Verdict header line

`CU-064-cardano-ambassador-tool-validators adabasic W5-r1: ACCEPT — zero findings in all six rubric classes; a6_confirmed=true (all forms authority-sanctioned, parse rejection reproduced and logged).`

- **Verdict:** ACCEPT (recordable as `accepted-pending-route`: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-29
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (review conducted at repo HEAD 93b7111777314350ea9162aec1736f9f44490f52, `git rev-parse HEAD`; no branch switch, no writes outside this dossier)

Artifact reviewed in full (94 lines): `examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.abas`, sha256 `92f811e6cf814166d9307700c4e0ccebb0de3bf5d8a3c0cec9555dac7962343a` (re-verified by me with `shasum -a 256` — matches the ask).

Corpus source read in full (29 lines): `…/repositories/cardano-foundation/cardano-ambassador-tool/77297436704b/on-chain/validators/proposal/spend.ak`, sha256 `ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668` (re-verified by me with `shasum -a 256` — matches the ask and the artifact header line 6).

## What the artifact is

The source (`spend.ak`) is a parameterized Aiken spending validator `proposal(oracle_nft: PolicyId)` that guards spending a proposal UTxO behind a burn: reference inputs are scanned for the oracle NFT (utils.ak `get_oracle_nft_datum`), the spent input is resolved (`find_input`), its value must carry a token under the datum's `proposal_token` policy (`value_policy_info`), and the mint field must be solely that token at `-1` (`policy_only_minted_token`); the datum and redeemer are bound unused and every other purpose fails (`else(_) { fail }`).

The artifact is a fail-closed record: `CONTRACT FamilyAmbassadorProposal` / `TARGET PlutusV3` / `VALIDATOR Proposal` / `SPENDING CONTEXT Ctx` / one `REJECT "proposal burn cannot be verified on this surface"`, with a 69-line apostrophe provenance-and-policy banner. It accepts nothing.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is either traceable or recorded as a gap; no silent simplification; purpose preserved (`spending`, matching the source's only `spend` handler; the `else(_) { fail }` arm maps to the `SPENDING CONTEXT` boundary per ABA-20, recorded at artifact lines 44-46 and LIMITATIONS adabasic bullet on spend.ak:26-28).

- `oracle_nft` parameter (spend.ak:7) — recorded, not relocated (artifact lines 62-67). Correct per ABA-24(3): datum relocation would move trusted oracle-policy selection into transaction data (the source's datum is never even read), and no constant-literal spelling exists (ABA-16/FAM-2 open decision). No `CONST` fabrication.
- Unused `_datum: Option<ProposalDatum>` (spend.ak:9) and `_` redeemer (spend.ak:10) — verified unused in the source body (spend.ak:14-23 references neither). The no-USES/no-DIM choice (artifact lines 57-62) is faithful: a `DIM … = Ctx.Datum` rejects on missing/malformed datum (LD-A3 via ABA-07), a rejection the source does not make. LIMITATIONS adabasic cites ProposalDatum at types.ak:102-107 — verified: `pub type ProposalDatum {` at line 102 through `}` at 107.
- Oracle reference-input scan (spend.ak:14,16-18) — inexpressible: locked context exposes only `Ctx.Signers`/`Ctx.ValidityStart` (ABA-08), no iteration exists (ABA-13). LIMITATIONS records the utils.ak:17-23 scan as a gap; verified utils.ak:17-23 is the `list.find` block.
- `find_input` own-input resolution (spend.ak:19) — inexpressible, recorded (LIMITATIONS adabasic, "own-input resolution (:19)").
- `value_policy_info` token identification (spend.ak:21-22) — inexpressible: value/token predicates are an ABA-20 table gap. Recorded.
- Burn gate (spend.ak:23) — inexpressible: no mint-field access on the surface. The artifact's semantic reading ("mint field consisting solely of that one token at quantity -1") is honestly hedged as call-site-only because cocktail is not vendored (artifact lines 40-43); I verified `on-chain/aiken.lock` pins only `aiken-lang/stdlib v2.2.0` and `sidan-lab/vodka 0.1.13` — no cocktail — and I independently corroborated the reading with the repo's own spec `on-chain/spec/5_proposal/spend.md` ("User Action 1. Approve Sign-off Proposal — `Proposal` token in own input is burnt", lines 14-18 of that file).
- Source citation audit — every line reference in the banner checked against the source and lib files I read: spend.ak:7,9,10,14-23,16-18,19,21-22,23,26-28 ✓; utils.ak:13-32 (`get_oracle_nft_datum`), :21 (`quantity_of(...) == 1`), :25-30 (NoDatum/DatumHash fail, InlineDatum taken), :31 (`expect … : OracleDatum`) ✓; types.ak:19-38 (`pub type OracleDatum {` … fields, closing at :39) with `proposal_token` at :33 ✓.
- Net acceptance relation stated in both artifact (lines 76-82) and LIMITATIONS ("accepts nothing, strictly stronger than the source on every input") — direction verified correct: the source accepts the well-formed burn spend (spec's User Action 1), the artifact accepts nothing, so the artifact's acceptance set is a strict subset. ABA-22's net-relation requirement is met.

Posture: whole policy inexpressible → reject-all, ABA-22 rung (b) as recorded. This is the sanctioned posture ("When the whole policy is inexpressible, reject-all is a permitted posture — DO (CU-017)").

## Class 2 — Surface legality (blocking): PASS

Complete inventory of the artifact's code (non-comment) forms, each against authority:

- `CONTRACT FamilyAmbassadorProposal` — fixture `family_vesting_claim.abas:1` form; one contract, linear skeleton (ABA-01).
- `TARGET PlutusV3` — the locked spelling, fixture `:2` / ABA-03. This is the line the pre-lock route rejects (see Class 6) — expected evidence, not a defect (rubric §5).
- `VALIDATOR Proposal` + 4-space-indented `SPENDING CONTEXT Ctx` — fixture `:5-6` / ABA-04.
- `REJECT "proposal burn cannot be verified on this surface"` — ABA-06 DO form, sanctioned by LD-A4's supplemental `REJECT "refund is unavailable"`.
- `END VALIDATOR` / `END CONTRACT` — fixture `:14-15`.
- No `USES` — ABA-01 skeleton is `CONTRACT` → `TARGET` → `USES`* → validators (zero or more); accepted precedents CU-084/085/086/087 likewise declare none.
- Comments: apostrophe-form only (ABA-02/ABA-18). Verified no `*>`, `{}`, `%`, `//` forms.
- Hygiene: no tab characters (`grep -n $'\t'` exit 1), no trailing whitespace (`grep -nE ' +$'` exit 1), single trailing newline (`tail -c 20 | xxd` ends `…ACT.\n`).
- No invented syntax / cross-language leakage: grep over the file for `REQUIRE|SELECT|IF |FOR |WHILE|MATCH|WHEN|CONST|FUNCTION|PARAMETER|LET |USES|DIM` matches only lines 57 and 62 — both inside apostrophe comments (prose discussing the absence). No pre-lock/locked mixing (ABA-19): the file contains no `WITH`, no `TRANSACTION_*` builtins, no dotted target, no `Cardano.PlutusV3`.
- Line 6 (`' source-sha256: …`) is 81 columns — comment-only over-width; the style guide fixes no column limit, the recorded CU-041 precedent is real (I measured CU-041 `.abas` line 6 at 81 columns; CU-041 is an accepted pilot artifact), and LIMITATIONS adabasic discloses it. All other lines ≤ 80 (`awk` length scan).

## Class 3 — Idiomaticity (quality): PASS, no findings

- Naming: `Family<Unit><Phrase>` = `FamilyAmbassadorProposal` (ABA-17), validator role name `Proposal` mirrors the source validator `proposal` in PascalCase, context name `Ctx`, keywords uppercase.
- Message idiom: "… cannot be verified on this surface" — the exact family of accepted precedents CU-084 ("spend-mint coupling cannot be verified on this surface"), CU-085 ("delegated validation…"), CU-086 ("parameter binding…"), CU-087 ("multi-UTxO indexing…").
- Layout: four-space indent per level, one statement per line, rationale comment before the statement, blank line after the context line — matches the fixture and the FC exemplars' layout authority.
- ABA-10's one-`REQUIRE`-per-condition is inapplicable (no expressible condition); adding any `REQUIRE`/`SELECT CASE` would strengthen beyond the source, correctly avoided (LIMITATIONS adabasic states this).
- Lane id `w5-cu-064-adabasic`: the campaign's accepted artifacts use both zero-padded (`w1-cu-0086`, `w4-cu-0085`, `w5-cu-0060`) and unpadded (`w1-cu-061`, `w2-cu-047`, `w4-cu-0130`, `w4-cu-0225`) forms — I enumerated all 108 `.abas` lane lines — so the unpadded form follows an accepted precedent; no recorded-justification requirement is triggered.
- Header key spellings (`unit-id:` … `reviewer:`) match every accepted artifact from the pilot through W4 (checked CU-041, CU-060, CU-084..087 and the survey set), which governs over the style guide's idealized `Unit-ID:` template block (the guide itself calls the keys "campaign metadata convention… not language syntax").

## Class 4 — Honesty (blocking): PASS

Every companion claim I could test was tested; none failed. Per bias control I audited SOURCE.md and LIMITATIONS.md as controller-assembled claims and credited none of them as proof without independent verification.

- Source hash: `shasum -a 256` on the corpus source = `ca4d7a99…22668` — matches SOURCE.md, LIMITATIONS context, and artifact line 6.
- Artifact hash: `92f811e6…343a` — matches the ask.
- "cocktail not vendored; aiken.lock pins only stdlib v2.2.0 + vodka 0.1.13" — verified by reading `on-chain/aiken.lock` (requirements: aiken-lang/stdlib v2.2.0, sidan-lab/vodka 0.1.13; no cocktail anywhere; `on-chain/lib/` contains only types.ak and utils.ak).
- All source/lib line citations listed under Class 1 — verified accurate, none inflated.
- "Header line 6 is 81 columns — CU-041 header precedent" — verified by measurement.
- "Shape attested by … reviewed CU-084..087" — verified all four reviews: `reviews/pilot-r1/CU-084-…-adabasic/REVIEW.md:3` `**VERDICT: ACCEPT**` (a6 true), `reviews/w1-r1/CU-086-…-adabasic/REVIEW.md:3` `**VERDICT: ACCEPT**` (a6 true), `reviews/w4-r1/CU-085-…-adabasic/REVIEW.md` verdict line ACCEPT + a6_confirmed=true, `reviews/w4-r1/CU-087-…-adabasic/REVIEW.md` verdict ACCEPT. The "queued CU-060" phrasing is also accurate (CU-060's dossier sits unreviewed in this same w5-r1 round).
- No overstatement: the artifact's own banner states the validator "accepts nothing… strictly stronger than the source on every input" — an under-claim of fidelity, the safe direction. The cocktail reading is explicitly hedged as call-site-only (artifact lines 40-43, LIMITATIONS adabasic uncertainty 1).
- VERIFICATION.md's adabasic diagnostic reproduced byte-identically by me (Class 6) — the gate data is genuine, not fabricated.

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries: unit-id ✓, corpus-row CC-0064 ✓, source-repo cardano-foundation/cardano-ambassador-tool ✓, source-commit 77297436704b93ba53887a0284203a4b264e64ad ✓, source-path on-chain/validators/proposal/spend.ak ✓, source-sha256 (verified above) ✓, license MIT ✓ (corpus row says MIT; no GPL/AGPL hygiene issue, no A8 trigger), purpose spending ✓, base-commit 2c2700dcc… ✓, date 2026-09-29 ✓, lane w5-cu-064-adabasic ✓, reviewer `queued` ✓ — correct for round 1 per the ask ("queued-plus-reviewer-id only on artifacts already through an earlier review round"). SOURCE.md fields agree with the header and the row on every point I checked (row id, repo, pin, path, sha256, license, base commit, purpose).

## Class 6 — Parse evidence (blocking): PASS, and A6 determination

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `…CU-064-…abas:85:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by me, exactly as the ask directs:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.abas:85:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1, diagnostic identical to the recorded one; artifact line 85 is `TARGET PlutusV3` (verified by `sed -n '85p'`), so the location pins the locked `TARGET` spelling — exactly the pre-lock-route rejection of a locked-surface form that rubric §5 / A6 treat as evidence.

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is authority-sanctioned (fixture + ABA-01..06/08/13/17..22 + accepted CU-084..087 precedent — see Classes 2-3), and (b) the parse failure is reproduced by me and logged in VERIFICATION.md. Per the verdict law, the artifact may be recorded **accepted-pending-route**.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `92f811e6…343a` (matches ask).
2. `shasum -a 256` on the corpus source → `ca4d7a99…22668` (matches ask/header/SOURCE.md).
3. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` (matches the style guide's pinned fixture hash).
4. Full read of `spend.ak` (29 lines), `lib/utils.ak` (138 lines), `lib/types.ak` excerpt lines 15-40 and 100-110, `on-chain/aiken.lock`, `on-chain/spec/5_proposal/spend.md` lines 1-25.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at 85:1 (reproduces VERIFICATION.md).
6. Structure greps on the artifact: tabs (none), trailing whitespace (none), pre-lock statement forms (none outside comments), line-length scan (only line 6 > 80, 81 cols), trailing newline present.
7. Precedent reads: full headers + code bodies of CU-084/085/086/087 `.abas`; header of CU-041 `.abas` + its line-6 width; header/body of the W5 sibling CU-060 `.abas` (context only, its review is in flight and was not credited as precedent); verdict lines of `reviews/pilot-r1/CU-084-…-adabasic/REVIEW.md:3`, `reviews/w1-r1/CU-086-…-adabasic/REVIEW.md:3`, `reviews/w4-r1/CU-085-…-adabasic/REVIEW.md`, `reviews/w4-r1/CU-087-…-adabasic/REVIEW.md`.
8. Lane-id survey: enumerated `' lane:` across all 108 `.abas` artifacts under `examples/corpus-idiomatic/cardano-2026-08-29/`.
9. `git rev-parse HEAD` → `93b7111777314350ea9162aec1736f9f44490f52` (read-only; no branch switch, no adds/commits).

## What I did NOT check

- The ABA-24(2) "matching coverage.jsonl" lane-id cross-check: `coverage.jsonl` (and `units.jsonl`) do not exist anywhere under `lode/` (`find lode -name coverage.jsonl -o -name units.jsonl` returned nothing) — the campaign registry is not reachable from this tree. Lane-id conformity was assessed against the artifact tree's accepted precedent instead (mixed padded/unpadded practice, see Class 3).
- SOURCE.md's controller-process claim "70/70 provenance_ok" — not verifiable without the registry; it is process metadata, not an artifact fidelity claim.
- No `dune build`/`make` (forbidden by the ask); the parse used the prebuilt `_build/install/default/bin/adabasic`, which existed and ran.
- The sibling-language artifacts of this unit (`.cabol/.pascard/.karda/.clog`) and their LIMITATIONS sections — out of scope for this review; I read only the adabasic-relevant parts of the unit companions plus, for grounding, the shared provenance block of SOURCE.md and the adabasic section of LIMITATIONS.md.
- Cocktail's actual helper semantics — unknowable from the pinned snapshot (not vendored, verified); I confirmed the artifact's call-site reading is consistent with the repo's own spec and honestly hedged, which is all the rubric can demand.
- Execution semantics of the generated UPLC (no route exists for locked-surface artifacts; execution was never part of this gate).

# Senior review — CU-230-scalus-bilinear-accumulators x adabasic (W5 r1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.abas`
- **Corpus source of record:** `scalus3/scalus@ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala`

## Rubric class scores

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity | PASS | every source operator traced or gapped; nothing silently simplified; no expressible leg exists on this surface |
| 2 Surface legality | PASS | every executable form fixture- or authority-sanctioned; parse rejection is the documented pre-lock-vs-locked case |
| 3 Idiomaticity | PASS | follows ABA-17/18/22 and the accepted CU-017/CU-085 shapes; campaign header conventions matched |
| 4 Honesty | PASS | every testable claim audited true; three minor non-overstating imprecisions noted below |
| 5 License/provenance | PASS | complete header, hashes verified by me, Apache-2.0, `reviewer: queued` correct for round 1 |
| 6 Parse evidence | PASS | gate recorded and independently reproduced (exit 1, `[ABAS-E2101]` at `:31:1`) |

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: `CONTRACT Family…` / `TARGET PlutusV3` (ABA-03 DO; the
pre-lock DON'T is the dotted `Cardano.PlutusV3`), `VALIDATOR` + indented
`SPENDING CONTEXT Ctx` (ABA-04, fixture lines 5-6), apostrophe comments (LD-A3;
Phase 8 HTML contains "apostrophe or REM" — verified by grep), explicit
termination via `REJECT "…"` (ABA-05/ABA-06; LD-A4 supplemental form
`REJECT "refund is unavailable"` present in the Phase 8 HTML — verified by
grep), `END VALIDATOR`/`END CONTRACT` (fixture lines 14-15). `USES` is optional
under ABA-01 (`USES*`); zero `USES` for a datum-less library row is the accepted
CU-085 precedent (W4-r1 ACCEPT, verified). (b) The parse failure is reproduced
(see check 5) and logged in VERIFICATION.md.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `210cc23d4d2a180e189893495a12d9bc0fa3649fc6dfd36b3cdc4359a9684297` — matches the ask and the artifact header.
2. `shasum -a 256` on the corpus source → `ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8` — matches the ask, the header `source-sha256`, and SOURCE.md. Source read in full (79 lines).
3. `shasum -a 256` on sibling `Poly.scala` → `2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3` — matches the LIMITATIONS citations; file read in full and the artifact's three Poly.scala ranges verified (`:9-12` "Used by both [[G1Accumulator]] and [[G2Accumulator]]…", `:26-31` the `getFinalPoly` coefficient-wise `foldLeft`/`map2(_+_)`, `:62-71` `getG2Commitment` with `G2_scalarMul`/`G2_add`).
4. `shasum -a 256` on the locked fixture → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches adabasic.md.
5. **Parse gate reproduced:** `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.abas` → **exit 1**, diagnostic `…CU-230-scalus-bilinear-accumulators.abas:31:1: [ABAS-E2101] TARGET requires a dotted target name`. Line 31 is `TARGET PlutusV3` — the ABA-03 sanctioned spelling; the route demands the pre-lock dotted name. Exit, state, path, line:col and error code all match VERIFICATION.md's record.
6. **Surface-baseline control:** the same command on `test/family/locked_fc01/family_vesting_claim.abas` → **exit 1**, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the pre-lock route rejects the locked fixture itself at its own `TARGET PlutusV3`, exactly the documented caveat (adabasic.md:29-33). The artifact's rejection is therefore evidence of the locked surface, not a defect.
7. **Citation audit** of the artifact's in-file source references by `grep -n` over the Scala source: `:8-16` (docstring block) ✓, `:35-45` / `:41-44` (verifyMembership, `setup !! 0`, millerLoops, finalVerify) ✓, `:65-78` / `:72-77` (verifyNonMembership) ✓, `:22` and `:49-50` (pairing-equation docstrings) ✓, `:25` (τ⁰·G2) ✓, `:61` (extended-GCD (S,T) pair) ✓. One off-by-one: the banner cites `(:15-16)` for "more expensive on-chain (G2 commitment in verification)"; grep places that sentence at `:14` (continuation `:15`) — see finding N-1.
8. **Fidelity cross-check of the two pairing equations:** artifact lines 88-93 state acceptance as `finalVerify(millerLoop(acc, setup!!0), millerLoop(proof, commitment(subset)))` and `finalVerify(mulMlResult(millerLoop(acc, S), millerLoop(T, commitment(disjointSet))), millerLoop(g1, g2))` — character-faithful to source `:41-44` and `:72-77` with S/T bound per `:61`.
9. **Artifact hygiene:** pure ASCII (`LC_ALL=C grep '[^ -~\t]'` → none), no tabs, no trailing whitespace, final newline present, 98 lines.
10. **"No equality attested in code across the accepted artifacts" (artifact line 68-69) verified:** grep over all 114 campaign `.abas` REQUIRE lines finds only `>`, `>=`, `<`, and `IN` — no equality operator anywhere in code.
11. **Lane-id convention:** grep of `' lane:` headers across the campaign — waves use `w1..w5-cu-0NNN-adabasic` (pilot: `pilot-cu-NNNN`); the artifact's `w5-cu-0230-adabasic` matches the established convention (the karda LIMITATIONS discloses the same literal-template tension honestly).
12. **Precedent verification:** CU-017 (pilot, ABA-22 reject-all DO) and CU-085 (W4) read; `reviews/w4-r1/CU-085-merkleized-validator-adabasic/REVIEW.md` records **"Verdict: ACCEPT (accepted-pending-route… a6_confirmed = true…)"** — CU-230 follows that accepted library-row disposition (spending integration point, no USES, fail-closed, in-file net relation) faithfully. CU-063's no-relocation/no-USES rationale and the CU-228 same-repo twin (`FamilyMerkleTree`, `REJECT "merkle tree membership cannot be verified on this surface"`) confirmed as cited.
13. **Phase 8 authority greps:** `never manufactures a branch` (1 hit), `refund is unavailable` (1 hit), `apostrophe or REM` (1 hit) — the laws backing ABA-05/06 and comment form are present in `PHASE8-DESIGN-ACTIONS.html`.
14. **SOURCE.md audit:** all five per-language purpose claims match the actual sibling headers (cabol `* purpose: none (pure library; spending boundary disclosed)`; karda and cardalog verbatim; pascard prose-consistent); every adabasic field matches the artifact header.
15. **FC00–FC07 inventory:** 13 adabasic examples present under `examples/family/contracts/` (naming/layout authority).

## Findings

**Blocking findings: none.**

Non-blocking observations (recorded; none overstates fidelity, none requires a revise round):

- **N-1 (minor citation slip, class 4-adjacent but not an honesty break):** artifact line 20-21 cites `(:15-16)` for "the G1 variant is the more expensive on-chain precisely because verification commits on G2"; the sentence lives at source `:14` (wrapping to `:15`, `*/` at `:16`). The claim itself is true and traceable; every other line citation audited is exact. A one-word fix (`:14-15`) if the artifact is ever touched again.
- **N-2 (VERIFICATION.md truncation, class 6-adjacent):** the recorded adabasic diagnostic is cut mid-word ("TARGET requires a dott"); my reproduction yields the full "TARGET requires a dotted target name". Exit, state, path, `:31:1`, and `[ABAS-E2101]` are exact — the essential A5/A6 data is complete and true; only the message tail is clipped.
- **N-3 (stale lane note in LIMITATIONS, controller-assembly):** the adabasic LIMITATIONS line "Sibling-language CU-230 artifacts do not exist yet" was true at lane-write time but stale when the controller assembled the file at 13:19 (sibling `.cabol/.pascard/.karda/.clog` are timestamped 12:15-12:38). It is framed as an open reconciliation item, understates rather than overstates, and matches reality nowhere falsely in substance — cross-language reconciliation is explicitly left open for the controller.

## Per-class evidence summary

1. **Fidelity.** The source defines two straight-line Boolean verifiers built from `setup !! 0` (`:41,:72`), four `bls12_381_millerLoop`s (`:42,:43,:73,:74,:76`), `mulMlResult` (`:75`), two `finalVerify`s (`:44,:77`), tuple projections `proof._1/_2` (`:70,:73-74`), and `Poly.getG2Commitment` (coefficient fold + G2 scalar-mul/add, verified against Poly.scala). No literals, branches, or state transitions exist in the source. Every one of these operators is individually described with correct line citations in the artifact banner and recorded as an inexpressible gap in LIMITATIONS (BLS spellings, list values/head access/arithmetic/equality, functions/parameters/tuples — cross-checked against the ABA-20 gap table and my corpus-wide REQUIRE survey). Purpose choice (library → spending consumer boundary) is disclosed in header, banner, SOURCE.md and LIMITATIONS, with the dropped datum-relocation alternative recorded as a trust-model change (ABA-24). The in-file net acceptance relation (lines 87-95) restates both source acceptance conditions exactly and correctly declares the artifact strictly stronger / non-deployable in the source's place.
2. **Surface legality.** Executable surface is exactly: `CONTRACT FamilyG1Accumulator` / `TARGET PlutusV3` / `VALIDATOR VerifyAccumulator` / `    SPENDING CONTEXT Ctx` / apostrophe comments / `    REJECT "bilinear accumulator proofs cannot be verified on this surface"` / `END VALIDATOR` / `END CONTRACT` — every token fixture-verbatim or LD-A4-sanctioned. No `WITH`, `MATCH`, `FUNCTION`, `CONST`, `TRANSACTION_*`, no cross-language leakage, no pre-lock mixing (ABA-19). The route's rejection at `:31` is the pre-lock route rejecting the sanctioned `TARGET PlutusV3`, the same rejection the locked fixture itself suffers — reproduced and logged (checks 5-6).
3. **Idiomaticity.** Naming per ABA-17 (`Family`+PascalCase unit phrase, role/action validator, `Ctx`, uppercase keywords), layout per ABA-18 (4-space indents, one statement per line, apostrophe comments, short ASCII lines). Reject-all posture per ABA-22 rung (b) with per-function rationale comments and the net-relation sentence, matching the accepted CU-017 ladder and CU-085 library-row shell. Header key spellings and lane id match the accepted campaign convention (CU-017/CU-085 byte-compared).
4. **Honesty.** All auditable claims verified true (hashes, citations, gap list, equality-attestation claim, precedent citations, purpose lines). No overstated fidelity, no missing limitation for any source operator, no fabricated verification data. The three observations N-1..N-3 are imprecisions that under-state or clip, none rising to a class-4 finding.
5. **License/provenance.** Header complete: row id CC-0230, repo/pin/path/sha256 (hash re-verified by me), Apache-2.0 (permissive; no GPL/AGPL hygiene issue), base commit, date 2026-09-29, lane, `reviewer: queued` — correct, since no earlier CU-230-adabasic review round exists (only this dossier under `reviews/w5-r1/`).
6. **Parse evidence.** VERIFICATION.md records command, exit 1, `parse-rejected-route-prelock`, diagnostic at `:31:1` with `[ABAS-E2101]`; independently reproduced with the identical result (check 5).

## What I did NOT check

- `dune build` / `make` were not run (forbidden by the ask); the pre-built `_build/install/default/bin/adabasic` was used exactly as the ask names it.
- The controller's wave-level "70/70 provenance_ok" claim was not verified (wave metadata, not testable from this unit).
- The sibling-language artifacts (cabol/pascard/karda/cardalog) were not reviewed — separate cells; I read only their headers and LIMITATIONS sections to audit SOURCE.md's claims.
- Scalus' `List.!!` empty-setup failure semantics were not traced into `List.scala` — disclosed as unasserted in LIMITATIONS and immaterial to a reject-all body.
- No corpus code was executed; no files outside this dossier were written.

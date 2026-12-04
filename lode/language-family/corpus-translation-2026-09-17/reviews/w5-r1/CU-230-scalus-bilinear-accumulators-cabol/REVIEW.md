# REVIEW — CU-230-scalus-bilinear-accumulators × cabol (W5 round 1)

**Verdict: ACCEPT** (a6_confirmed = true; route rejects → recordable `accepted-pending-route`)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol`
- sha256 `43a92ff2add20f27f91f7dffb04bc6f97a82ffc8b4b4c42de1afdf98125b882c` — re-verified by me (matches ask).
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review
  provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-29;
  campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W5 r1 (plan T-21).
- Six rubric classes scored; zero blocking findings; three non-blocking observations (F1–F3).

## 1. Fidelity (blocking) — PASS

Source read in full: `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala` (80 lines), sha256 re-verified `ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8` (matches ask and artifact header).

Every policy-bearing element of the source traced:

- `verifyMembership` (source 35–45): `g2 = setup !! 0` → artifact `BLS12-381-G2-UNCOMPRESS (G2-POWER (1))` (:300); `lhs = millerLoop(acc, g2)` → :307 (argument order preserved); `rhs = millerLoop(proof, getG2Commitment(setup, subset))` → :309 over the inline commitment; `finalVerify(lhs, rhs)` → :311 with `IF NOT … REJECT` — not inverted.
- `verifyNonMembership` (source 65–78): `lhs1 = millerLoop(acc, proof._1(S on G2))` → :332; `lhs2 = millerLoop(proof._2(T on G1), commitment)` → :334; `lhs = mulMlResult(lhs1, lhs2)` → :336; `rhs = millerLoop(g1, g2)` → :338; `finalVerify` → :340. The (S on G2, T on G1) pair maps to PROOF-A (96-byte G2) / PROOF-B (48-byte G1) exactly as the source docstring (47–63) states; compressed widths 48/96 are the correct BLS12-381 sizes.
- `Poly.getG2Commitment` (Poly.scala 62–71, dependency read in full, hash verified): `getFinalPoly` (26–31) rendered by COMMIT-PROVEN-SET (:354–363) + POLY-FACTOR (:391–404). Hand-traced the double buffer against `List.Cons(0, acc)` / `acc.appended(0).map(_ * term)` / `map2(_+_)`: staged(1)=c₀·a, staged(j)=c₍j₋₁₎+cⱼ·a, top term reads the stale zero above the live degree exactly as the source's appended 0 does — mathematically identical for every factor count. Commitment loop (:369–380) = map2 scalarMul + add-fold over setup powers 1..n+1, identical when |setup| ≥ n+1.
- Empty subset: `getFinalPoly([]) = [1]` → artifact with PROVEN-COUNT 0 leaves WS-COEFF(1)=1, WS-K=1, commits setup₁ alone — identical.
- No source literal exists to drop (pure library, all inputs caller arguments); nothing fabricated.
- All deviations recorded (banner :111–155 + LIMITATIONS.md): capacity 31 (OCCURS 32 needs n+1 ≤ 32 — arithmetic checked), short count → prefix claim (within the source's own acceptance set), long count / negative count → fail-closed guards (:270–276), short setup → subscript fault vs source's map2 truncation (same reject verdict, and strictly stricter, never weaker), empty setup → subscript fault vs source's `List.at` throw (List.scala 467–478 verified; `!!` = `at` at List.scala:403), malformed encodings fault uncompress where the source is typed-unrepresentable, mode-0 unused GEN1-POINT/PROOF-B (matches the source signature, which takes no g1/T for membership).
- foldLeft(G2.zero) → fold-from-first-term: value-identical because both gates read `G2-POWER (1)` (:300, :321) before `PERFORM COMMIT-PROVEN-SET` (:304, :331) — the ordering LIMITATIONS.md asked the reviewer to confirm; confirmed.
- Purpose: source defines no validator; CBL-29 subject choice (both gates on a spending boundary, VERIFY-MODE selector) is disclosed in the banner (:51–59) and grounded in accepted precedents (CU-085 accepted, CU-087 accepted-pending-route — verified in coverage.jsonl). "Nothing is dropped" claim verified: the pinned file's whole surface is the two gates; the shared helper is rendered inline.

## 2. Surface legality (blocking) — PASS

- Locked LINKAGE block (:217–261) is LOCK-verbatim: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` = LOCK:10; FILLER USAGE DATA + `*>` comments = LOCK:12–29; SPENDING-INFO TAG 1 / SPENDING-REF TAG 0 / TX-ID PIC X(32) USAGE BYTE-STRING / TX-INDEX USAGE INTEGER = LOCK:34–37. No SCRIPT-PURPOSE with tagged linkage (CBL-04 correct).
- Typed TAG-0 redeemer children (:242–254): CU-085:189–192 accepted precedent (`02 REDEEMER USAGE DATA TAG 0.` + `03 … USAGE INTEGER`).
- PIC + USAGE + OCCURS DYNAMIC composition = LOCK:20–22; PIC X(n) USAGE BYTE-STRING = LOCK:36. New atoms in the composition (X(96)/X(48) widths, USAGE INTEGER OCCURS DYNAMIC) are compositions of LOCK-attested atoms, flagged in banner flag (3) and LIMITATIONS.
- FUNCTION BLS12-381-* spellings (7 distinct names used): compiler-attested in the FUNCTION table — I read `src/cps/transform_expr.ml` (the BLS block, comment "BLS12-381 — full set"): G1/G2-UNCOMPRESS, G2-SCALARMUL, G2-ADD, MILLERLOOP, MULMLRESULT, FINALVERIFY all present, spellings matching the artifact exactly. FUNCTION-as-expression (`MOVE FUNCTION SERIALISE-DATA…` CU-020:271, `FUNCTION MOD-INTEGER` CU-023:404) and `IF NOT FUNCTION` (CU-007:236, parser.mly #123 sugar, verified — "NOT FUNCTION … is picked up by the existing NOT condition_term branch") are accepted-corpus and grammar attested. GRAMMAR §6 omission of the names is within the style guide's "floor, not the ceiling" clause; the banner flags it honestly.
- MOVE into variable-subscript element: compiler-attested `update_at_dynamic_index` (transform.ml 2075–2100, read); banner flag (2) accurately states prior corpus attests dynamic subscripts only on reads (my grep: only W5 siblings CU-229/CU-228 subscript MOVE targets; CU-085:237 CALL USING and CU-138 IF-condition read subscripts).
- Array access and FUNCTION calls are first-class operands (parser.mly:2164–2176, read); MOVE source/target are operands (move_statement, parser.mly:1734–1738, read).
- PIC X(1) nominal carriers for G1/G2/MlResult values: the width check binds only VALUE literals (transform.ml 4155–4170, read — the match is on `Some pic, Some (OpLiteral bytes)`; these carriers carry no VALUE clause) and MOVE to a plain identifier binds the term directly (transform.ml OpIdentifier branch, read). Banner flag (4) accurate.
- No invented syntax, no host-language paths (CBL-12 clean), no COPY/import/embedded UPLC (CBL-24), no v3-pragma/mint-forms composition (spending artifact; no FC04 forms, no pragma — grepped).
- EVALUATE identifier + WHEN n + WHEN OTHER = CU-130:405–421 accepted precedent; PERFORM paragraph inside PERFORM VARYING = CU-138:263–266 accepted precedent; WS-level OCCURS tables with VALUE = CU-138:170–180.

## 3. Idiomaticity (quality) — PASS, no findings

CBL-01/02/05/06/07/12/13/14/16/20/21/22/23 all satisfied: four divisions + `END CONTRACT` (:13–159, :406); layout verified byte-level (0 tabs, no non-ASCII, Area A col 8, col-7 `*` comments — checked with grep/awk); word relationals only (`IS LESS THAN`/`IS GREATER THAN`); five distinct REJECT literals; every path ends `ACCEPT.` (:292); verb-noun paragraphs; WS- scratch prefix with no scratch in LINKAGE; numbered policy-step comments; loop bounds are declared fields (PROVEN-COUNT, WS-K, WS-DEG). Period discipline matches the accepted CU-130 shape (periods at ACCEPT / paragraph-final END-PERFORM only). Lane id `w5-cu-0230-cabol` matches coverage.jsonl and the W1–W4 accepted convention (`wN-cu-0NNN-cabol`); reviewer token `queued` is correct for a round-1 artifact.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited; none overstated, none fabricated:

- All four hashes cited in the banner recomputed by me and matched: source `ea97d820…`, Poly.scala `2714df48…`, List.scala `910cb1e4…`, prelude bls12_381/G2.scala `128d061d…`.
- Line citations spot-checked against the files: Poly.scala 26–31 / 62–71 ✓; List.scala 219–228 (map2 Nil-truncation) ✓, 467–478 (at throws) ✓; G2.scala:29 (`zero = uncompress(zeroCompressed)`) ✓; LOCK:20–22 ✓; CU-085:237 dynamic subscript ✓; CU-007:236 EQUALS-BYTES ✓.
- Compiler citations verified by reading the cited regions (FUNCTION table, CALL registry 3573–3587, update_at_dynamic_index 2075–2100, width check 4155–4170, parser.mly 2110–2127).
- "No prior-corpus attestation" claims confirmed by my own greps (BLS spellings: only W5 siblings CU-063/CU-229/CU-228 + this artifact; subscripted MOVE targets: only W5 siblings).
- Net acceptance relation stated per CBL-28 (banner :144–155; LIMITATIONS references it with content).

## 5. License/provenance (blocking) — PASS

Header (:1–12) carries every A1 field: unit-id, corpus-row CC-0230, repo, pin, path, source sha256 (matches), Apache-2.0 (permissive — no A8 issue), base commit, date 2026-09-29, lane, reviewer `queued` (correct: round 1, not previously reviewed). SOURCE.md carries the same fields for the cabol section.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic `error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol:217:36`. Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol
error: [CABOL-SYNTAX-ERROR] …cabol:217:36
… 217 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

The rejection is on the LOCK:10 locked form (`USAGE DATA TAG 0`) — the exact A6-documented expected pre-lock rejection (style guide: LOCK itself fails at 10:36 with `Unknown keyword '0'`). Evidence, not a defect.

## A6 determination

**a6_confirmed = true.** Every locked-surface form used is authority-sanctioned (LOCK-verbatim linkage; LOCK:20–22 and LOCK:36 composition atoms; parser.mly operand/function/condition rules; compiler FUNCTION/CALL tables for the BLS names; accepted-corpus precedents CU-007/085/130/138 and CU-020/023/024 for FUNCTION expressions, IF NOT FUNCTION, typed TAG-0 redeemer, EVALUATE dispatch, WS OCCURS tables, PERFORM-in-VARYING), and the parse failure is reproduced and logged (controller's VERIFICATION.md + my independent run). New compositions (flagged 1–4 in the banner) are compositions of sanctioned atoms, honestly flagged, none invented.

## Findings (all non-blocking observations)

- **F1 (observation):** banner flags (2)/(4) cite same-wave siblings CU-228/CU-229 as convention carriers; those cells are `authored-pending-review` (coverage.jsonl), not accepted precedent. The banner is honest about this ("none of these forms is exercised by LOCK, the canonical FC set, or a prior corpus artifact") and the forms stand on their own compiler/grammar attestation, so no correction is required; noted for the controller's cross-wave reconciliation.
- **F2 (observation):** the CBL-29 subject-choice disclosure lives in the artifact banner; the LIMITATIONS.md cabol section covers the gaps and the net relation but not the subject choice itself. CBL-29's substance (choice + rationale + "nothing dropped") is fully met in the banner; non-blocking.
- **F3 (observation, controller-owned):** SOURCE.md sibling-language purpose lines are truncated mid-sentence (lines 26, 44 — "purpose-a…"). The cabol section is complete and correct; cosmetic assembly defect outside this cell's section, recorded for the controller.

## Checks run (this session, by me)

1. `shasum -a 256` on artifact → `43a92ff2…` ✓ matches ask.
2. `shasum -a 256` on pinned G1Accumulator.scala → `ea97d820…` ✓; file read in full (80 lines).
3. `shasum -a 256` on Poly.scala / List.scala / prelude bls12_381/G2.scala → all three match the banner's citations; all read at the cited lines.
4. `_build/install/default/bin/cabol parse <artifact>` (cwd `/Users/angerman/Projects/zw3rk/cabol`) → exit 1, `error: [CABOL-SYNTAX-ERROR] …cabol:217:36` (`Unknown keyword '0'` at the locked TAG 0 line) — matches VERIFICATION.md byte-for-byte on the first diagnostic line.
5. Read cited compiler regions: transform_expr.ml BLS FUNCTION table; transform.ml CALL registry (3573–3587), update_at_dynamic_index (2075–2100), VALUE-literal width check (4155–4170); parser.mly #123 sugar (2110–2127), operand rule (2164–2176), move_statement (1734–1738).
6. Compared the LINKAGE block against LOCK (test/family/locked_fc01/family_vesting_claim.cabol:10–43) form by form.
7. Precedent checks in accepted corpus artifacts: CU-085:186–237, CU-138:142–180/263–266, CU-130:395–421, CU-007:230–243, CU-020:271, CU-023:404, CU-087 (relocation banner), CU-024 (FUNCTION expressions); grep sweeps for BLS usage, subscripted MOVE sources/targets, `FROM 2`, `UNTIL … OF` across all corpus `.cabol` files.
8. coverage.jsonl (read-only): lane id matches row; W1–W4 lane-id convention; this cell round-1 `authored-pending-review` with reviewer `queued`.
9. Layout checks: `grep -c $'\t'` → 0; `LC_ALL=C grep -n '[^ -~]'` → no hits; Area A / col-7 comment columns verified with awk.
10. Hand-verified the polynomial fold: POLY-FACTOR reproduces getFinalPoly's shifted/term-multiplied map2 sum for every iteration, including the stale-zero top term and the empty-subset case.

## What I did NOT check

- Did not run `dune build` / `make` / any test suite (forbidden by the ask); the parse binary at `_build/install/default/bin/cabol` ran fine, so no staleness finding arose.
- Did not execute or compile the artifact beyond `parse` — the pre-lock route rejects at the first locked form (:217), so post-217 parseability cannot be mechanically established; judged by grammar/compiler attestation instead (inherent A6 posture, shared with 29+ accepted-pending-route cells).
- Did not review the sibling pascard/adabasic/karda/cardalog artifacts (out of scope for this cabol review) and did not verify their SOURCE.md sections beyond the F3 truncation observation.
- Did not read or reconstruct the translator self-report (bias control, plan §9); SOURCE.md/LIMITATIONS.md claims were audited against reality, credited only where independently verified.
- Did not verify whether the pascard/cardalog posture divergence (bare-accept vs reject-all) is reconciled — controller's cross-language concern, disclosed by the siblings themselves.

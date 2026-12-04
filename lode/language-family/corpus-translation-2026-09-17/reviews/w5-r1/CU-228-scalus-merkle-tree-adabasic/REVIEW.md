# REVIEW — CU-228-scalus-merkle-tree × adabasic (W5 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); never the author lane
- **Date:** 2026-09-29
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.abas` (93 lines; sha256 verified below)
- **Corpus source of record:** scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6, `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala` — read IN FULL this session (56 lines); sha256 verified below
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)
- **Bias control:** translator self-report neither requested nor reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as claims to audit, not proof. Every claim I could test was tested (below).

## Verdict header line

`CU-228-scalus-merkle-tree adabasic W5-r1: ACCEPT — zero findings in all six rubric classes; a6_confirmed=true (every locked-surface form authority-sanctioned; parse rejection reproduced by this reviewer and logged in VERIFICATION.md).`

## Class 1 — Fidelity (blocking): PASS

The source is a pure `@Compile` library object (no validator, no datum, no script purpose) with two functions: `verifyMembership` (:30–36) and private tail-recursive `merkleUp` (:42–55). Every policy-bearing element is traced in the artifact banner with line citations I verified one-by-one against my full read:

| Source element (line) | Artifact/LIMITATIONS record | Verified |
|---|---|---|
| `blake2b_256(element)` leaf hash (:31) | banner :25–26; LIMITATIONS adabasic bullet 1 (`:35`) | ✓ |
| `lengthOfByteString` + `require(modInteger(proofLen, 33) == BigInt(0), "…malformed proof length")` (:32–33) | banner :26–28; LIMITATIONS bullet 4 | ✓ |
| `merkleUp(proof, leafHash, 0, proofLen)` walk (:34, :42–55) | banner :31–38; LIMITATIONS bullet 3 | ✓ |
| direction byte (:50), 32-byte sibling (:51) | banner :32–33 | ✓ |
| parent = `blake2b_256(hash‖sibling)` iff direction==0, else `blake2b_256(sibling‖hash)` (:52–54) | banner :33–35 — order and condition stated exactly as the source branches | ✓ |
| `offset == endOffset` termination (:48), `offset + 33` advance (:55) | banner :35–36, :49 | ✓ |
| `require(computedRoot == root, "…not a member")` (:35) | banner :28–30; LIMITATIONS bullet 5 | ✓ |
| depth-from-proof-length (:13–14), cost D+1 hashes (:16), interleaved D×33 format (:13, :28) | banner :36–38, :49–50 — matches docstring verbatim | ✓ |

- **Depth-0 corner independently re-derived:** source :33–34 + :48 — `0 mod 33 == 0` passes the gate; `merkleUp(proof, leaf, 0, 0)` returns `leafHash` immediately; so root must equal `blake2b_256(element)`. The banner's statement (:75–77) is correct; LIMITATIONS :46 honestly labels it "derived from source :33-34,:48 by reading, not from an executed run."
- **No silent simplification:** the locked surface can express none of the policy — hash (ABA-20 crypto-predicates pre-lock), bytestring primitives (ABA-08 context exposes only `Ctx.Signers`/`Ctx.ValidityStart`; FAM-2/ABA-16 no literal spelling), recursion/functions (ABA-20), loops (ABA-13), modulus, and equality (my grep: 0 `==` in accepted `.abas` code lines; all 15 single-`=` REQUIRE hits are `>=`). Nothing expressible was dropped; nothing was fabricated (no invented merkle machinery).
- **Purpose:** source states no script purpose. The artifact renders the consumer-side spending integration point and discloses the choice in header :8, banner :19–22, and LIMITATIONS :46 (sibling divergence flagged for controller reconciliation) — the exact disposition ACCEPTed for CU-085 adabasic in W4-r1 (`reviews/w4-r1/CU-085-merkleized-validator-adabasic/REVIEW.md`, read this session), including the same adabasic-spending vs karda-none divergence pattern. Per the rubric's dual-purpose rule and ABA-23, the recording is judged honest and complete.
- **Posture:** ABA-22 rung (b) fail-closed / reject-all (the CU-017 DO posture, r1-accepted). The mandatory net-relation sentence is present and correct: accept-nothing is strictly stronger than any validator embedding the source helpers (their acceptance set is nonempty — e.g. the depth-0 case), with the "must not be deployed in the source's place" caveat (artifact :77–80; LIMITATIONS :42).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact body (:82–93) is sanctioned:

| Form (artifact line) | Sanction |
|---|---|
| `CONTRACT FamilyMerkleTree` (:82) | fixture :1; ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| `TARGET PlutusV3` (:83) | fixture :2; ABA-03 locked spelling; Phase 8 HTML grep: 4 hits |
| no `USES` | ABA-01 `USES`* (zero or more); datum-agnostic library; identical shape to accepted CU-085 :71–83 |
| `VALIDATOR VerifyMembership` (:85) + `    SPENDING CONTEXT Ctx` (:86) | fixture :5–6; ABA-04; Phase 8 HTML grep: 3 hits |
| indented apostrophe comments in body (:88–90) | fixture :9; ABA-02/ABA-18; Phase 8: "apostrophe or REM" |
| `    REJECT "…"` quoted message (:91) | ABA-06; Phase 8 supplemental `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` |
| `END VALIDATOR` / `END CONTRACT` flush-left (:92–93) | fixture :14–15 |

- Unsancioned-token grep over the artifact (`WITH|MATCH|CONST|TYPE |FUNCTION|FOR |WHILE|DO|IMPORT|GOTO|TRANSACTION_|REM|\*>|//| Cardano\.PlutusV3|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING`): **zero hits** — no invented syntax, no pre-lock mixing, no cross-language leakage, no pseudo-imports, no embedded UPLC (A3/A7).
- Route behavior is not the legality test: the parse exit 1 (`[ABAS-E2101] TARGET requires a dotted target name`) is the pre-lock route demanding the dotted `Cardano.PlutusV3` spelling that ABA-03 explicitly retires — the exact rejection the style guide predicts for the locked fixture itself at this base. Evidence, not a defect.
- FC04 minting-shell note from the ask: N/A — no minting forms; purpose is spending.

## Class 3 — Idiomaticity (quality): PASS

- Header keys lowercase (`unit-id:` …): unanimous campaign convention — 114/114 accepted `.abas` use `unit-id:`, 0 use the ABA-02 template's title-case. No deviation from accepted precedent.
- Lane id `w5-cu-0228-adabasic` follows ABA-24(2) and the accepted W4 form `w4-cu-0085-adabasic` (CU-085 :11).
- REJECT message idiom `"<subject> cannot be verified on this surface"` matches accepted CU-085 :81 exactly in pattern and the CU-017 ladder wording.
- The artifact is structurally a clone of the ACCEPTed CU-085 same-posture artifact (skeleton, banner structure, purpose-token style, net-relation sentence) — it deviates from no accepted precedent, so no justification was owed.
- Naming/layout per ABA-17/18: PascalCase names, short `Ctx`, four-space body indent, uppercase keywords, one statement per line.

## Class 4 — Honesty (blocking): PASS

Every auditable claim tested:

- Artifact sha256 → `3eb72510bdb4a5a7aa18021c8deb89c254b0289c972c0e03f96d641aeb3a1411` (matches ask). Source sha256 → `8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5` (matches ask and header :6).
- VERIFICATION.md adabasic entry (exit 1, `parse-rejected-route-prelock`, diagnostic `…abas:83:1: [ABAS-E2101] TARGET requires a dotted target name`) — **reproduced exactly by this reviewer** (same command form, same path:line:col, same code, same message, exit 1).
- "Equality operator unattested in code across accepted adabasic artifacts" — confirmed by my own grep (0 `==`; the 15 single-`=` REQUIRE lines are all `>=`).
- "Crypto predicates are pre-lock (ABA-20)", "no loop (ABA-13)", "no FUNCTION form (ABA-20)", "no constant-literal spelling (FAM-2/ABA-16)", "context attests comparison and membership only" — each matches the style guide's ABA-20 table / ABA-08 / ABA-13 / ABA-16.
- CU-085 disposition precedent exists and was ACCEPTed W4-r1 with a6_confirmed=true (review dossier read); CU-063 (cited alongside CU-085 for the parameter posture) was ACCEPTed earlier in this same W5-r1 round (`reviews/w5-r1/CU-063-zklogin-aiken-adabasic/REVIEW.md`, read this session).
- Base commit exists: `git cat-file -t 2c2700dcc…` → `commit`; subject `review(stage0): accept finite R4 exit correction`.
- The lane's non-runs are honestly labeled (parse not run by the lane, depth-0 corner derived by reading, equality claim resting on a session grep) — each independently re-verified here.
- LIMITATIONS.md exists with a substantive adabasic section; no missing limitation found. The source's two require message strings (:33, :35) are quoted in the banner (:27, :30) and both failure conditions are individually recorded as gaps; on this surface `REJECT` does carry a message channel and the campaign idiom (CU-017/CU-085) supplies the single disclosed message — nothing is hidden (non-blocking observation only; the pascard/cardalog sibling sections spell the message-drop out more explicitly, a wording difference in the companion doc, not an artifact defect).

## Class 5 — License/provenance (blocking): PASS

- Header (:1–12) and SOURCE.md carry every required field: row id `CC-0228`, repo `scalus3/scalus`, pin `ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, path, source sha256 (verified), license `Apache-2.0`, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists in git), date `2026-09-29`, lane `w5-cu-0228-adabasic`.
- Apache-2.0 matches the ask's corpus row and `waves/W5-selection.md:69`; permissive license — no GPL/AGPL hygiene issue (A8).
- `reviewer: queued` is correct: this is round 1 — no earlier review round on this artifact (the queued-plus-reviewer-id form is for artifacts already through an earlier round).

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md records the mechanical gate: command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit `1`, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line.
- Reproduced by this reviewer with the ask's named command from `/Users/angerman/Projects/zw3rk/cabol`: `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.abas` → stderr `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.abas:83:1: [ABAS-E2101] TARGET requires a dotted target name`, exit `1`. Byte-identical diagnostic to the logged one. The binary was used as found; no build was run.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (fixture / ABA rules / Phase 8 HTML — class-2 table). (b) The parse failure is reproduced by this reviewer and logged in VERIFICATION.md. Per the verdict law, the artifact is recordable **accepted-pending-route** (the route rejects the locked surface at base).

## Checks run (exact commands)

1. `shasum -a 256` on artifact and corpus source (hashes above; both match).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
3. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.abas` (from repo root) → exit 1, diagnostic above.
4. Full read: artifact (93 lines), corpus source (56 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md`, locked fixture.
5. `git cat-file -t` / `git log --format="%H %s" -1` on base commit (read-only).
6. Greps on Phase 8 HTML: `TARGET PlutusV3` ×4, `SPENDING CONTEXT Ctx` ×3, both supplemental `REJECT "…"` forms, "apostrophe or REM".
7. Unsancioned-token grep on the artifact → zero hits.
8. Header-convention grep across all 114 accepted `.abas`: `unit-id:` ×114, `' Unit-ID:` ×0.
9. Equality grep across accepted `.abas` code lines: `==` ×0; 15 single-`=` REQUIRE lines, all `>=`.
10. Precedent reads: CU-085 `.abas` + its w4-r1 ACCEPT review; CU-017 `.abas` reject ladder; w5-r1/CU-063-adabasic ACCEPT review; `waves/W5-selection.md:29,48,51,69`; FC00–FC07 canonical dirs confirmed present.

## What I did NOT check

- The four sibling-language artifacts' bodies (`.cabol`/`.pascard`/`.karda`/`.clog`) — out of scope for this adabasic cell; only their SOURCE.md purpose lines were read. Their parse routes were not run.
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not found at the probed path (`corpus-translation-2026-09-17/` holds only HARNESS.md, REVIEW-RUBRIC.md, reviews/, sections/, STYLE-GUIDE.md, waves/, WORK-ORDER-TEMPLATE.md); row metadata was corroborated from the ask itself and `waves/W5-selection.md`. Never touched for write.
- No `dune build` / `make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary was used as found and worked.
- The CU-086-record claim about crypto predicates was verified against the style guide's ABA-20 table (the authority), not by re-reading the CU-086 artifact; the karda section's "143 blake/sha/keccak comment mentions" grep was not re-run (sibling language).
- Runtime behavior of the artifact (no evaluator run; the campaign's evidence standard is the parse gate, which was reproduced).

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); W5 review round 1 (campaign plan T-21); date 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.

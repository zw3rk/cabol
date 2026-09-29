# Senior review — CU-228-scalus-merkle-tree x cabol (W5 round 1)

- **Verdict: REVISE** (one finding, exact correction below; no other findings in any
  of the six rubric classes)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned;
  the pre-lock route's parse rejection is reproduced and logged below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-29. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes, ACCEPT | REVISE | REJECT). Bias control honored: no translator
  self-report was requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated
  as claims under audit, not proof.

## 0. Identity of the reviewed artifact

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol`
- sha256 verified by me: `a630d94b35f80201b65469baf72a4a8f3295c03f51c7e79a99a1732c6ccf1a6b`
  (matches the ask's pin).
- Corpus source of record read IN FULL (57 lines):
  `repositories/scalus3/scalus/ea3f939bdc3b/…/crypto/tree/MerkleTree.scala`, sha256
  verified by me: `8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5`
  (matches the expected pin).

## 1. Class 1 — Fidelity (blocking): PASS

Line-by-line walk of the source policy against the artifact:

| Source (MerkleTree.scala) | Artifact | Verdict |
|---|---|---|
| :30 `verifyMembership(root, element, proof)` — 3 params | root → `WS-ROOT-HASH` (deployment placeholder, disclosed banner 48-60, LIMITATIONS bullet 2); element+proof → redeemer `Constr 0 [element, proof]` binds (disclosed banner 61-76, LIMITATIONS bullet 3) | relocation disclosed, not silent |
| :31 `leafHash = blake2b_256(element)` | :225-226 `MOVE FUNCTION BLAKE2B-256(WS-ELEMENT) TO WS-NODE` | exact |
| :32 `proofLen = lengthOfByteString(proof)` | :227-228 `LENGTH-BYTES(WS-PROOF)` → `WS-PROOF-LEN` | exact |
| :33 `require(modInteger(proofLen, 33) == 0, "MerkleTree: malformed proof length")` | :229-234 `MOD-INTEGER(WS-PROOF-LEN, 33)`; `IF … IS NOT EQUAL TO 0 REJECT BECAUSE "MERKLE TREE: MALFORMED PROOF LENGTH"` | exact, message preserved (COBOL uppercase) |
| :34 `merkleUp(proof, leafHash, 0, proofLen)` | :235-237 `WS-LEVELS = QUOTIENT-INTEGER(WS-PROOF-LEN, 33)`; `PERFORM MERKLE-UP`; first-level offset `WS-STEP * 33 - 33` = 0 (:258) | exact (depth derived from proof length, as the source docstring :13-14 states) |
| :35 `require(computedRoot == root, "MerkleTree: not a member")` | :238-240 `IF WS-NODE IS NOT EQUAL TO WS-ROOT-HASH REJECT BECAUSE "MERKLE TREE: NOT A MEMBER"` | exact |
| :48 `if offset == endOffset then hash` (empty-proof base case) | levels = 0 → loop body never runs → `WS-NODE` stays the leaf hash, then compared to root | exact; banner :34-37 and :130-131 state this corner explicitly |
| :50 `direction = indexByteString(proof, offset)` | :259-260 `INDEX-BYTES(WS-PROOF, WS-OFFSET)` (arg order bytes,index = CU-060:275-278 attestation) | exact |
| :51 `sibling = sliceByteString(offset + 1, 32, proof)` | :261-263 `SLICE-BYTES(WS-OFF-1, 32, WS-PROOF)`, `WS-OFF-1 = WS-OFFSET + 1` (arg order start,len,bytes = CU-060:293 attestation) | exact |
| :52-54 `direction == 0 → blake2b_256(hash ++ sibling)` else `blake2b_256(sibling ++ hash)` | :264-272 `IF WS-DIRECTION IS EQUAL TO 0 → APPEND-BYTES(WS-NODE, WS-SIBLING)` else `APPEND-BYTES(WS-SIBLING, WS-NODE)`, then `BLAKE2B-256(WS-COMBINED)` | exact, operand order per arm preserved |
| :55 recursion `offset + 33` | next iteration (`WS-STEP + 1` → offset + 33) | exact; recursion→bounded PERFORM disclosed (CBL-25, LIMITATIONS bullet 4) |

Every policy-bearing literal (33, 32, 0-direction, both message strings, the root
equality) and every branch is traceable. No silent simplification. Carrier-width
carriers are exact where computable (`WS-SIBLING/WS-NODE` X(32), `WS-COMBINED`
X(64)) and nominal-with-disclosure where runtime-variable (`WS-ELEMENT`/`WS-PROOF`
X(1), the CU-087 `WS-SER PIC X(2)` convention, verified at CU-087:169). The
`WHEN OTHER` reject arm (:241-243) is the disclosed carrier instantiation, not a
source drop. Purpose handling is honest: pure library → strongest on-chain gate on
a disclosed spending boundary, matching the same-repo CU-085/CU-087 disposition
(verified: both carry `purpose: none (pure library; spending … disclosed)`).

## 2. Class 2 — Surface legality (blocking): PASS, one citation defect (finding F-1)

Every construct is sanctioned:

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / nested positional `FILLER USAGE DATA`
  / `REDEEMER USAGE DATA` / `SPENDING-INFO USAGE DATA TAG 1` with
  `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` — LOCK:10-37
  (CBL-09, Phase 8 LD-C3 "One inline, tagged LINKAGE record with ordered
  positional fields", HTML line 142). No `SCRIPT-PURPOSE.` with the tagged
  linkage, per CBL-04's correction record; purpose stated in the header banner.
- `EVALUATE MATCHING … WHEN CONSTR 0 (WS-ELEMENT, WS-PROOF) … WHEN OTHER
  REJECT … END-EVALUATE.` then `ACCEPT.` — FC05:68-88 shape (CBL-15), CU-024:274
  bind precedent (`WHEN CONSTR 0 (E1-PREIMAGE)`, declared PIC X at CU-024:183).
- `PERFORM VARYING … UNTIL WS-STEP IS GREATER THAN WS-LEVELS … END-PERFORM.` —
  GRAMMAR §5 :134-135 (`UNTIL <condition>`), variable bound exercised by accepted
  CU-087:229 and CU-145:452 (both verified by me).
- `FUNCTION BLAKE2B-256 / LENGTH-BYTES / SLICE-BYTES / APPEND-BYTES /
  MOD-INTEGER / QUOTIENT-INTEGER` — GRAMMAR §6 catalogue :204-211 (verified by
  reading the catalogue) + accepted-artifact attestations (all re-verified
  line-exact: CU-213:499, CU-024:312, CU-060:293, CU-024:450, CU-153:873).
- `FUNCTION INDEX-BYTES` — NOT in the grammar catalogue; sanctioned instead by
  the implementation (`src/cps/transform_expr.ml:1175-1176` recognizes
  `INDEX-BYTES`/`INDEX_BYTESTRING`) and by accepted precedent (CU-060:253,275;
  CU-087:233,265; CU-213:514,538,709,804). Style guide line 34-37: "GRAMMAR is a
  floor, not the ceiling". The form is legal; the banner's authority citation for
  it is wrong — see F-1.
- `VALUE SPACES` on `PIC X(32)` — CBL-30(3) DO shape, verified at CU-084:50.
- Word relationals only (`IS NOT EQUAL TO`, `IS GREATER THAN`); fixed columns
  (Area A/B, col-7 `*` comments, `*>` tails); four divisions in order closed by
  `END CONTRACT`; `WS-` scratch prefix; distinct REJECT reason literals;
  `ACCEPT.` last — CBL-01/02/07/13/20/21/23 all conform. No cross-language
  leakage, no imports, no embedded UPLC (CBL-24).

## 3. Class 3 — Idiomaticity (quality): PASS

Reads like the canonical set: numbered policy steps as banner comments (FC04
pattern), named verb paragraphs (`VERIFY-MEMBERSHIP`, `MERKLE-UP` — the latter
traces to the source's own `merkleUp`, satisfying CBL-20's traces-to-source
intent), EXACT-width PICs where the value is computable, campaign lane id
`w5-cu-0228-cabol` matching the W5 convention (verified against sibling
`w5-cu-0229-cabol` and W4 `w4-cu-0085-cabol`/`w4-cu-0087-cabol`). The three
uncertain forms are flagged in-banner per the CU-086/CU-087 spelling-note
convention rather than silently asserted — idiomatic for this campaign.

## 4. Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and LIMITATIONS.md (cabol sections) audited:

- SOURCE.md provenance fields: all verified correct (repo/pin/path/sha256/license/
  base/date/row id; purpose token matches artifact :8 exactly).
- LIMITATIONS bullet 1 ("parse not run by this lane … controller owns the route
  check") — consistent with VERIFICATION.md being the controller-run gate record.
- Bullets 2-5 (root placeholder, redeemer instantiation, recursion→PERFORM,
  nominal carriers): each verified against the artifact text and the authorities
  (CU-084:50; CU-024:183/274; CU-086 LIMITATIONS:31 "no variable-length PIC";
  CU-087:169).
- Net-relation sentence ("neither weaker nor stronger against the source
  instantiated with the same root, fail-closed as shipped") — independently
  confirmed by my fidelity walk; the fail-closed phrasing is precise ("accepts
  nothing short of a computationally infeasible blake2b_256 collision with 32
  space bytes"), not an overclaim.
- Lane-uncertainty attestations: CU-087:229 ✓, CU-145:452 ✓, blaster fixture :36 ✓
  (`FUNCTION BLAKE2B-256(` is exactly line 36 of
  `test/contracts/blaster_append_bytestring_function_theorem_test.cabol`),
  CU-060:295 variable-length SLICE ✓, literal indices at CU-087:233 and
  CU-060:275-278 (100/101) ✓. BLAKE2B-256 "grammar-catalogued" ✓ (grammar :204).
- Banner compiler claims verified in source: `unwrap_for_bind` unwraps PIC-X binds
  via `PUnBData` (`src/cps/transform.ml:3958-3985`, covering the cited 3964-3982);
  the VALUE-width check binds only VALUE literals and itself suggests
  `VALUE SPACES` to defer initialization (`src/cps/transform.ml:4155-4170`).
  The "#151" issue reference itself could not be verified (no issue-tracker
  access) — the described mechanism is nonetheless confirmed in code.

No overstated fidelity, no missing limitation, no fake verification data. The one
inaccuracy found lives in the artifact banner, not in the honesty records —
recorded as F-1 below and judged a citation defect, not a class-4 violation
(the claim "every source operation has a sanctioned spelling" remains true via
implementation + precedent, and the banner's own CU-087:233 attestation for
INDEX-BYTES is real).

## 5. Class 5 — License/provenance (blocking): PASS

Header block (artifact :1-12) carries: unit id, corpus row CC-0228, repo, pin,
path, source sha256 (verified), license Apache-2.0 (matches the corpus row; no
GPL/AGPL hygiene issue), base commit, date 2026-09-29, lane `w5-cu-0228-cabol`,
reviewer `queued` — correct for a round-1 artifact per the ask (queued-plus-id is
only for artifacts already through an earlier round). SOURCE.md mirrors all
fields; both agree.

## 6. Class 6 — Parse evidence (blocking): PASS

Reproduced by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol
→ exit 1
  error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/\
CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol:177:36
  … Error: Unknown keyword '0'  (on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`)
```

First diagnostic line is byte-identical to VERIFICATION.md's record; exit and
mechanical state (`parse-rejected-route-prelock`) match. The failing line is the
locked `USAGE DATA TAG 0` form — the identical failure signature LOCK itself
documents (style guide §A6: LOCK rejects at 10:36 with `Unknown keyword '0'`).
This is the sanctioned A6 posture: evidence, not a defect.

**A6 determination:** every locked-surface form used is authority-sanctioned
(LOCK / FC05 / GRAMMAR / implementation / accepted precedent, itemized in §2),
and the parse failure is reproduced and logged → **a6_confirmed = true**. On a
successful revise of F-1 the artifact is eligible for accepted-pending-route.

## 7. Finding F-1 (the sole finding) — mis-cited authority for INDEX-BYTES

- **Evidence:** artifact banner :83 lists `indexByteString = FUNCTION INDEX-BYTES`
  under the parenthetical at :85 "(GRAMMAR section 6 catalogue; …)". The grammar
  function catalogue contains no INDEX-BYTES: `grep -rn 'INDEX-BYTES' docs/` →
  zero hits; the catalogue (`docs/CABOL - Formal Grammar Specification.md`
  :204-213) lists SHA2-256/SHA3-256/BLAKE2B-256, signatures, UTF8,
  APPEND/LENGTH/SLICE-BYTES, EQUALS-BYTES, BYTES-TO-HEX/HEX-TO-BYTES,
  MOD/QUOTIENT/REMAINDER-INTEGER, the Data/List/Map/SERIALISE families — no
  index builtin. (The grammar file is unmodified in the working tree:
  `git status --short docs/` → clean.)
- **Why it matters and not more:** the FORM is sanctioned — implementation
  keyword at `src/cps/transform_expr.ml:1175-1176` and accepted precedent
  CU-060:253/275, CU-087:233/265, CU-213:514/538/709/804 — and the banner's own
  "index CU-087:233" attestation is real, so this is a wrong authority citation,
  not invented syntax and not a dishonest record. The accepted precedent CU-213
  phrases it correctly ("the needed primitives (INDEX-BYTES, …) are all
  sanctioned", banner :166, without a grammar-catalogue claim).
- **Class:** surface-legality documentation defect (citation precision), blocking
  only because the rubric's ACCEPT bar is zero findings.
- **Exact correction for the revise lane (comment-only edit; touch nothing else —
  the PROCEDURE DIVISION is exact and must not be re-derived):** re-spell the
  banner parenthetical at :85 to attribute five spellings to GRAMMAR §6
  (grammar :204-211) and INDEX-BYTES to its actual sanctions, e.g.
  `(GRAMMAR section 6 catalogue for BLAKE2B-256/LENGTH-BYTES/SLICE-BYTES/
  APPEND-BYTES/MOD-INTEGER/QUOTIENT-INTEGER; INDEX-BYTES is implementation-
  catalogued (transform_expr) and precedent-attested — append CU-213:499, length
  CU-024:312, mod CU-024:450, slice CU-060:293, index CU-087:233, quotient
  CU-153:873)`. The LIMITATIONS.md flagged-forms note is already accurate and
  needs no change.

## 8. Checks run (all by me, this session, from the repo root)

1. `shasum -a 256` artifact + corpus source → both match pins (§0).
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   177:36 `Unknown keyword '0'` (§6).
3. Grammar catalogue read + `grep -rn 'INDEX-BYTES' docs/` → absent (F-1).
4. `grep -rn 'INDEX-BYTES' src/ --include='*.ml'` → transform_expr.ml:1175-1176.
5. Line-exact attestation checks: CU-213:499, CU-024:312/450 (and :183/:274),
   CU-060:275-278/293-295, CU-087:229/233 (and :169), CU-145:452, CU-153:873,
   CU-084:50, blaster fixture :36 — all verified.
6. `shasum -a 256` on LOCK and the Phase 8 HTML → match style-guide pins
   (`e04afa5e…`, `454ed2ab…`); LD-C3 located (HTML :142/:496).
7. `src/cps/transform.ml` read at 3958-3985 and 4155-4170 (banner claims
   confirmed).
8. LOCK and FC05 read in full; sibling/prior artifact conventions checked
   (purpose tokens, lane ids, EVALUATE MATCHING shape).
9. `git status --short docs/ test/family/locked_fc01/ <unit dir>/` → clean.

## 9. What I did NOT check

- The pascard/adabasic/karda/cardalog sections of SOURCE.md, LIMITATIONS.md and
  VERIFICATION.md — out of scope for this cabol cell review.
- SOURCE.md's wave-wide "70/70 provenance_ok" figure and the T-19 selection file
  — campaign-ledger territory forbidden to me; this unit's own provenance was
  independently hash-verified instead.
- The "#151" issue-tracker reference (no tracker access); the compiler mechanism
  it names was verified in code regardless.
- Runtime behavior (no execution of corpus code; no dune build/make — none run,
  none needed; the parse binary present in `_build/install/default/bin/` ran fine
  and was not stale for this check).
- Arity handling of `WHEN CONSTR 0` binds against extra redeemer fields (the
  banner's "extra fields pass the decode" claim about the compiler's match
  arm) — not needed for the verdict: the artifact discloses the behavior with a
  correct no-source-carrier rationale.

## 10. Verdict

**REVISE** — one finding (F-1), exact correction given in §7. All six rubric
classes otherwise pass; a6_confirmed = true. The revise is a comment-only edit;
on re-review with F-1 corrected and nothing else changed, this artifact qualifies
for ACCEPT / accepted-pending-route recording.

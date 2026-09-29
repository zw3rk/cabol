# Senior review — CU-228-scalus-merkle-tree x cabol (W5 round 2 — FINAL)

- **Verdict: ACCEPT** (recorded **accepted-pending-route** per plan A6: a6_confirmed
  = true and the pre-lock route rejects the locked surface; see §6)
- **a6_confirmed: true** (every locked-surface form the artifact uses is
  authority-sanctioned — itemized in §2 — and the parse failure is reproduced
  and logged below)
- **Corrections verified:** round-1 finding F-1 (sole finding) — **applied-exactly**
  (evidence in §1)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W5 review round 2 (campaign plan T-21/L-5 — second and final revise round).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes, ACCEPT | REVISE | REJECT). Bias control honored: no translator
  self-report requested or reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  treated as controller-assembled claims under audit, none credited as proof.
- Scored afresh under all six classes; the round-1 verdict did not carry.

## 0. Identity of the reviewed artifact

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol`
- sha256 verified by me: `3a68e5461371e55e75de7c280ba1c211706d9b109d09bb76cdf057122fb8cba0`
  (matches the ask's pin; differs from the round-1 pin `a630d94b…` exactly as
  expected — the revise was applied and committed).
- Unit directory clean in git (`git status --short` on the unit dir → empty);
  working tree = commit `b78835356` (the W5 revise commit).
- Corpus source of record read IN FULL (57 lines):
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala`,
  sha256 verified by me: `8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5`
  (matches the expected pin).

## 1. Round-1 corrections — verification

Round 1 had exactly one finding (F-1, mis-cited authority for INDEX-BYTES) with
one exact correction. Result: **applied-exactly.**

- Evidence: `git diff c0069de32 b78835356 -- <artifact>` shows the ONLY artifact
  change is the banner parenthetical (old :85-87 → new :85-92) re-spelled to the
  round-1 §7 suggested text verbatim — "(GRAMMAR section 6 catalogue
  for BLAKE2B-256/LENGTH-BYTES/SLICE-BYTES/ APPEND-BYTES/MOD-INTEGER/QUOTIENT-INTEGER;
  INDEX-BYTES is implementation-catalogued (transform_expr) and precedent-attested —
  append CU-213:499, length CU-024:312, mod CU-024:450, slice CU-060:293,
  index CU-087:233, quotient CU-153:873)". Comment-only; the PROCEDURE DIVISION is
  untouched (round 1: "touch nothing else").
- Every claim in the corrected text is TRUE (independently audited, §2 and §4):
  all six names are grammar-catalogued; INDEX-BYTES has zero hits in `docs/` and
  is an implementation keyword at `src/cps/transform_expr.ml:1175-1176`
  (`"INDEX-BYTES" -> binary_fn PIndexByteString`); all six attestation lines are
  real and line-exact (output in §8, check 6).
- LIMITATIONS.md cabol section unchanged, as the round-1 correction required
  ("already accurate and needs no change") — the same diff touches only pascard
  prose elsewhere in that file.
- VERIFICATION.md was honestly re-gated post-revise: diagnostic updated
  `177:36 → 181:36` (the 4-line banner growth moved the locked linkage line),
  annotated "(re-gated post w5-r1-revise 2026-09-30)". I reproduced the new
  diagnostic myself (§6). This is correct record-keeping, not a deviation.

## 2. Class 1 — Fidelity (blocking): PASS

My own line-by-line walk of the source policy (fresh, not round-1's):

| Source (MerkleTree.scala) | Artifact | Verdict |
|---|---|---|
| :30 `verifyMembership(root, element, proof)` | root → `WS-ROOT-HASH PIC X(32) VALUE SPACES` (:152-153; deployment placeholder per CBL-30(3), disclosed :48-60 and LIMITATIONS bullet 2); element+proof → redeemer `Constr 0 [element, proof]` binds (:227-228; disclosed :61-76, LIMITATIONS bullet 3) | relocations disclosed, not silent |
| :31 `leafHash = blake2b_256(element)` | :229-230 `MOVE FUNCTION BLAKE2B-256(WS-ELEMENT) TO WS-NODE` | exact |
| :32 `proofLen = lengthOfByteString(proof)` | :231-232 `LENGTH-BYTES(WS-PROOF)` → `WS-PROOF-LEN` | exact |
| :33 `require(modInteger(proofLen, 33) == 0, "MerkleTree: malformed proof length")` | :233-238 `COMPUTE WS-PROOF-MOD = FUNCTION MOD-INTEGER(WS-PROOF-LEN, 33)`; `IF … IS NOT EQUAL TO 0 REJECT BECAUSE "MERKLE TREE: MALFORMED PROOF LENGTH"` | exact; message preserved (COBOL uppercase) |
| :34 `merkleUp(proof, leafHash, 0, proofLen)` | :239-241 `WS-LEVELS = QUOTIENT-INTEGER(WS-PROOF-LEN, 33)`; `PERFORM MERKLE-UP`; first offset `WS-STEP * 33 - 33` = 0 (:262) | exact — depth derived from proof length as the source docstring :13-14 states |
| :35 `require(computedRoot == root, "MerkleTree: not a member")` | :242-244 `IF WS-NODE IS NOT EQUAL TO WS-ROOT-HASH REJECT BECAUSE "MERKLE TREE: NOT A MEMBER"` | exact |
| :48 base case `offset == endOffset → hash` | levels = 0 → loop body never runs → `WS-NODE` stays the leaf hash, then compared to root | exact; corner disclosed :34-37 and :134-135 |
| :50 `direction = indexByteString(proof, offset)` | :263-264 `INDEX-BYTES(WS-PROOF, WS-OFFSET)` | exact — **arg order grounded in the pinned corpus**: `Builtins.scala:238` `def indexByteString(bs: ByteString, i: BigInt)` (bytes first), matching the impl's `binary_fn` and precedent CU-087:233 / CU-060:275-278 |
| :51 `sibling = sliceByteString(offset + 1, 32, proof)` | :265-267 `WS-OFF-1 = WS-OFFSET + 1`; `SLICE-BYTES(WS-OFF-1, 32, WS-PROOF)` | exact — **arg order grounded in the pinned corpus**: `Builtins.scala:227` `def sliceByteString(from: BigInt, len: BigInt, bs: ByteString)` (start + LENGTH, so the source takes 32 bytes from offset+1), matching precedent CU-060:293 `SLICE-BYTES(68, 32, …)` |
| :52-54 `direction == 0 → blake2b_256(hash ++ sibling)` else `blake2b_256(sibling ++ hash)` | :268-274 `IF WS-DIRECTION IS EQUAL TO 0 → APPEND-BYTES(WS-NODE, WS-SIBLING)` else `APPEND-BYTES(WS-SIBLING, WS-NODE)`, then `BLAKE2B-256(WS-COMBINED)` (:275-276) | exact; operand order per arm preserved |
| :55 recursion `offset + 33` | loop increment `WS-STEP + 1` → offset + 33 | exact; recursion→bounded PERFORM disclosed (CBL-25, LIMITATIONS bullet 4) |

Both builtins' semantics were verified against the pinned scalus `Builtins.scala`
itself this round — a stronger ground than round 1's cross-artifact attestations.
Every policy-bearing literal (33, 32, direction 0, both message strings, the root
equality) and every branch is traceable. No silent simplification. Carrier widths
exact where computable (`WS-SIBLING`/`WS-NODE` X(32), `WS-COMBINED` X(64)),
nominal-with-disclosure where runtime-variable (`WS-ELEMENT`/`WS-PROOF` X(1), the
CU-087 `WS-SER PIC X(2)` convention, verified at CU-087:169). The `WHEN OTHER`
reject arm (:245-247) is the disclosed carrier instantiation, not a source drop.
Subject choice (CBL-29: pure library → strongest on-chain gate on a disclosed
spending boundary, matching the same-repo CU-085/CU-087 disposition) is disclosed
in banner :39-46; sibling-language purpose divergence is recorded for controller
reconciliation per CBL-29.

## 3. Class 2 — Surface legality (blocking): PASS (zero findings)

Every construct sanctioned; the round-1 citation defect is gone and the corrected
citation is accurate:

- Locked tagged LINKAGE (:181-210) matches `test/family/locked_fc01/family_vesting_claim.cabol`
  slot-for-slot: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (LOCK:10), `02 TX-INFO USAGE
  DATA TAG 0.` (LOCK:11), the 16 TxInfo positional slots in order (:183-198 = LOCK:12-29;
  unused slots `FILLER USAGE DATA. *> comment` per CBL-09's skip rule — LOCK types the
  two slots it uses, this contract uses none of them), `02 REDEEMER USAGE DATA.`
  (LOCK:31), `02 SPENDING-INFO USAGE DATA TAG 1` / `03 SPENDING-REF USAGE DATA TAG 0` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING` / `04 TX-INDEX USAGE INTEGER` (:206-209 =
  LOCK:34-37), `03 FILLER … *> Maybe Datum (unused)` (:210) per CBL-09. Phase 8
  LD-C3 (HTML :142 "One inline, tagged LINKAGE record with ordered positional
  fields") — position integrity intact, nothing renumbered or dropped.
- No `SCRIPT-PURPOSE.` with the tagged linkage, per CBL-04's correction record;
  purpose stated in the header banner (:8). Correct.
- `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (WS-ELEMENT, WS-PROOF) … WHEN OTHER
  REJECT … END-EVALUATE.` then `ACCEPT.` (:227-250) — FC05:68-88 shape (CBL-15),
  two-target bind exactly like FC05's `WHEN CONSTR 0 (TL-OWNER-PK, TL-UNLOCK-TIME)`;
  matching on REDEEMER is the accepted CU-024:273-274 shape (`EVALUATE MATCHING
  REDEEMER / WHEN CONSTR 0 (E1-PREIMAGE)`); bind targets declared PIC X (:160-161,
  CU-024:183 precedent).
- `PERFORM VARYING WS-STEP FROM 1 BY 1 UNTIL WS-STEP IS GREATER THAN WS-LEVELS …
  END-PERFORM.` (:260-277) — GRAMMAR §5 `UNTIL <condition>` (grammar :135, read by
  me); the word-relational variable bound is the exact accepted CU-087:229 shape
  (`UNTIL WS-PAIR-STEP IS GREATER THAN WS-IN-COUNT`), CU-145:452 `PERFORM VARYING
  … FROM 1 BY 1` likewise.
- `FUNCTION BLAKE2B-256 / LENGTH-BYTES / SLICE-BYTES / APPEND-BYTES / MOD-INTEGER /
  QUOTIENT-INTEGER` — all six in the GRAMMAR §6 catalogue (read by me, `docs/CABOL -
  Formal Grammar Specification.md` function-name production). `FUNCTION INDEX-BYTES`
  — implementation keyword (`src/cps/transform_expr.ml:1175-1176`), zero hits in
  `docs/`; style guide line 34-37 "GRAMMAR is a floor, not the ceiling"; accepted
  precedent CU-087:233, CU-060:275-278. The revised banner's authority split now
  states exactly this — the round-1 defect is cured and true.
- `COMPUTE x = FUNCTION …` (:233-234, :239-240, :263-264) — GRAMMAR:143
  `<compute-statement> ::= COMPUTE <identifier> = <arithmetic-expression>` with
  `<function-call>` a `<factor>`; direct accepted precedent CU-024:448-450
  (`COMPUTE WS-PARITY = FUNCTION MOD-INTEGER(WS-TOTAL, 2)`, followed by the same
  `IF … IS NOT EQUAL TO 0 REJECT` idiom) and CU-153:871-873 (COMPUTE with FUNCTION
  continuation). `MOVE FUNCTION … TO …` (:229-231, :266-275) — CU-024:312.
- `VALUE SPACES` on `PIC X(32)` (:153) — CBL-30(3) DO spelling, CU-084:50 verified.
- `PIC S9(18) USAGE COMP-5` integers (CBL-22), `WS-` scratch prefix (CBL-21), fixed
  columns (Area A col 8 paragraphs :213/:259, Area B col 12+ sentences, col-7 `*`
  comments, `*>` tails :183-198/:210 — CBL-02/23), four divisions in order closed
  by `END CONTRACT CU-228-SCALUS-MERKLE-TREE.` (:279 — CBL-01), distinct REJECT
  reason literals ×3 (CBL-07), `ACCEPT.` last (:250). Word relationals only
  (CBL-13); bytestring equality via `IS NOT EQUAL TO` is FC05:78's own idiom.
  No invented syntax, no imports, no embedded UPLC, no cross-language leakage
  (CBL-24/A7). No minting-shell forms in play, so the minting-pragma caveat is moot.

## 4. Class 3 — Idiomaticity (quality): PASS (zero findings)

Reads like the canonical set: numbered policy steps as banner comments (:215-225,
FC04 pattern), long-form datum/shape banner (FC05:6-32 pattern), verb-noun
paragraphs `VERIFY-MEMBERSHIP` / `MERKLE-UP` — the latter tracing to the source's
own `merkleUp` (CBL-20's traces-to-source intent); EXACT-width PICs where the
value is computable; the mod-gate mirrors CU-024's accepted idiom nearly verbatim;
lane id `w5-cu-0228-cabol` matches the W5 unit-based convention (CBL-30(2);
sibling `w5-cu-0229-cabol` verified present in CU-229's artifact). The three
uncertain forms are flagged in-banner per the CU-086/CU-087 spelling-note
convention rather than silently asserted.

## 5. Class 4 — Honesty (blocking): PASS (zero findings)

Every testable claim in the artifact banner, SOURCE.md and LIMITATIONS.md (cabol
sections) audited against reality:

- Provenance fields: all correct and mutually consistent (artifact :1-12 =
  SOURCE.md; source sha256 and base commit verified by me; purpose token
  `none (pure library; spending boundary disclosed)` matches :8 exactly).
- The corrected banner parenthetical (:85-92): every claim true — six grammar
  names catalogue-present (read), INDEX-BYTES docs-absent + implementation-present
  (grepped/read), all six attestations line-exact (§8 check 6 output).
- Compiler claims verified in code: `unwrap_for_bind` maps PIC-X binds to
  `PUnBData` (`src/cps/transform.ml:3961-3983`, covering the cited 3964-3982);
  the VALUE-width check matches only VALUE literals (`Some pic, Some (OpLiteral
  bytes)`, `transform.ml:4151-4174`, covering the cited 4159-4170) and its own
  error text prescribes "use VALUE SPACES … to defer initialization" and states
  "UPLC will store %d bytes regardless of the PIC width" — exactly what the banner
  and LIMITATIONS claim for the nominal carriers and the SPACES placeholder.
  The "#151" issue-tracker reference remains unverifiable here (no tracker
  access); the mechanism it names is code-confirmed, so the claim does not
  overstate.
- LIMITATIONS cabol bullets 1-5 and the lane-uncertainties note: each re-verified
  against the artifact text and the authorities (CU-084:50; CU-024:183/273-274;
  CU-087:169/229/233; CU-145:452; CU-060:275-278/293/295; blaster fixture :36 —
  all real, see §8). The net-relation sentence ("neither weaker nor stronger
  against the source instantiated with the same root, fail closed as shipped")
  is confirmed by my own fidelity walk in §2, including the empty-proof corner.
- No overstated fidelity, no missing limitation, no fake verification data.
  Non-blocking observation (outside the cabol scored material): SOURCE.md
  :23-28 contains a duplicated `## pascard` heading — a controller formatting
  artifact of the later purpose-line restoration (commit `bc883e4b9` territory),
  in the pascard section, not the cabol section; recorded here for the
  controller, not scored against this artifact.

## 6. Class 5 — License/provenance (blocking) and Class 6 — Parse evidence (blocking): PASS

**Class 5.** Header (:1-12) carries every A1 field: unit id, corpus row CC-0228,
repo `scalus3/scalus`, pin `ea3f939bdc3b…`, source path, source sha256 (verified),
license Apache-2.0 (matches the corpus row; no GPL/AGPL hygiene issue), base
commit `2c2700dcc…`, date 2026-09-29 (translation date; the post-revise re-gate
date is correctly carried by VERIFICATION.md, not the artifact), lane
`w5-cu-0228-cabol`, reviewer `queued (a senior review is pending; you never
self-accept)` — queued-plus-prose, correct for an unaccepted artifact per this
round's law. SOURCE.md mirrors all fields; both agree.

**Class 6.** Reproduced by me, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol
→ EXIT=1
  error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/\
CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.cabol:181:36
  … Error: Unknown keyword '0'  (on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`)
```

First diagnostic line is byte-identical to VERIFICATION.md's record; exit and
mechanical state (`parse-rejected-route-prelock`, re-gated post-revise) match.
Note: the ask quoted the round-1 diagnostic `177:36`; the current VERIFICATION.md
records `181:36` — the 4-line banner growth of the revise moved the locked line,
the file was honestly re-gated, and `181:36` is what I reproduce on the current
bytes. The failing line is the locked `USAGE DATA TAG 0` form with the identical
`Unknown keyword '0'` signature the style guide §A6 documents for LOCK itself
(10:36). Sanctioned A6 posture: evidence, not a defect.

**A6 determination:** every locked-surface form used is authority-sanctioned
(LOCK / FC05 / FC03-via-CBL-16 / GRAMMAR / implementation keyword / accepted
precedent — itemized in §2-§3), and the parse failure is reproduced and logged →
**a6_confirmed = true**; with the route rejecting, the artifact records as
**accepted-pending-route**.

## 7. Checks run (all by me, this session, from the repo root)

1. `shasum -a 256` artifact + corpus source → both match pins (§0).
2. `git status --short` on the unit dir → clean; `git log` → authored `c0069de32`,
   revised `b78835356`.
3. `git diff c0069de32 b78835356 -- <artifact + companions>` → revision is the
   F-1 correction verbatim, comment-only (§1).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic
   181:36 `Unknown keyword '0'` (§6).
5. GRAMMAR function catalogue read (six names present); `grep -rn 'INDEX-BYTES'
   docs/` → zero hits; `src/cps/transform_expr.ml:1170-1180` read (INDEX-BYTES →
   `binary_fn PIndexByteString`); GRAMMAR:135 `UNTIL <condition>` and :143
   `<compute-statement>` read.
6. Attestation lines sed'd and read: CU-213:499 (APPEND-BYTES), CU-024:312
   (LENGTH-BYTES), CU-024:448-450 (COMPUTE + MOD-INTEGER + reject idiom),
   CU-060:293 (SLICE-BYTES 68,32,…), CU-087:233 (INDEX-BYTES WS-SER, 0),
   CU-153:871-873 (QUOTIENT-INTEGER in COMPUTE), CU-087:229 (variable UNTIL
   bound), CU-145:452, CU-084:50 (VALUE SPACES), CU-087:169 (WS-SER PIC X(2)),
   CU-060:275-278/295 (literal index; variable-length slice), CU-024:183/273-274
   (PIC X bind + EVALUATE MATCHING REDEEMER), blaster fixture :36 (BLAKE2B-256).
7. Scalus Builtins read at `…/scalus-core/shared/src/main/scala/scalus/uplc/builtin/Builtins.scala`
   :227 (`sliceByteString(from, len, bs)`) and :238 (`indexByteString(bs, i)`) —
   arg-order fidelity grounded in the pinned source.
8. LOCK read in full and compared slot-for-slot; FC05:60-92 read (EVALUATE
   MATCHING shape); Phase 8 HTML LD-C3 located (:142).
9. `src/cps/transform.ml` read at 3958-3986 and 4150-4175 (banner compiler
   claims confirmed).
10. Authority integrity: `git status --short` on `docs/`,
    `test/family/locked_fc01/`, the Phase 8 HTML and the style guide → clean;
    `shasum -a 256` LOCK `e04afa5e…` and HTML `454ed2ab…` → match style-guide
    pins; style guide hashed `27ff76ce…`.

## 8. What I did NOT check

- The pascard/adabasic/karda/cardalog sections of SOURCE.md, LIMITATIONS.md and
  VERIFICATION.md — out of scope for this cabol cell (the duplicated `## pascard`
  heading noted in §5 is recorded for the controller, not scored).
- SOURCE.md's wave-wide "70/70 provenance_ok" figure and the T-19 selection file
  — campaign-ledger territory forbidden to me; this unit's provenance was
  independently hash-verified instead.
- The "#151" issue-tracker reference (no tracker access); the compiler mechanism
  it names was verified in code regardless.
- Runtime behavior (no execution of corpus code; no dune build/make — none run,
  none needed; the installed parse binary ran fine and was not stale).
- Arity handling of `WHEN CONSTR 0` binds against extra redeemer fields — not
  needed for the verdict: the behavior is disclosed with a correct no-source-
  carrier rationale (the source states no carrier shape to diverge from).

## 9. Verdict

**ACCEPT — recorded accepted-pending-route (A6).** Round-1 F-1 applied exactly;
all six rubric classes pass with zero findings on a fresh full re-score; the
revision introduced no new defects (its only new claims — six grammar names,
implementation cataloguing, six attestations — are all true). Final at this
round per L-5.
